import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Client-side scaffold for the one-time Google Play voice-practice unlock.
///
/// The purchase token is never trusted locally until the configured HTTPS
/// verifier confirms it. This class deliberately contains no server secrets.
class PurchaseService extends ChangeNotifier {
  PurchaseService._internal() {
    // Subscribe synchronously, before the first frame, so Play events from a
    // prior session are not missed while app startup work is running.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        _purchaseSubscription = _store.purchaseStream.listen(
          _onPurchaseUpdates,
          onError: (Object error) {
            _setMessage('Google Play purchase updates could not be loaded.',
                isError: true);
          },
        );
      } catch (_) {
        _storeError = 'Google Play billing is unavailable on this device.';
      }
    }
  }

  static final PurchaseService _instance = PurchaseService._internal();
  factory PurchaseService() => _instance;

  static const String productId = 'voice_practice_unlock';
  static const String packageName = 'com.quranlock.app';
  static const bool _debugVoiceUnlock = bool.fromEnvironment(
    'QURAN_LOCK_DEBUG_VOICE_UNLOCK',
    defaultValue: false,
  );
  static const String _verifyBaseUrl =
      String.fromEnvironment('QURAN_LOCK_PURCHASE_VERIFY_URL');
  static const String _tokenKey = 'verified_voice_purchase_token';
  static const Duration _requestTimeout = Duration(seconds: 12);

  static const AndroidOptions _androidStorageOptions = AndroidOptions();
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: _androidStorageOptions,
  );

  final InAppPurchase _store = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  Future<void>? _initializeFuture;
  final Set<String> _verificationInFlight = <String>{};

  ProductDetails? _product;
  bool _storeAvailable = false;
  bool _loadingStore = true;
  bool _purchasing = false;
  bool _restoring = false;
  bool _entitled = false;
  bool _restoreSawMatchingPurchase = false;
  String? _storeError;
  String? _message;
  bool _messageIsError = false;

  bool get hasVoiceAccess => (kDebugMode && _debugVoiceUnlock) || _entitled;
  bool get isEntitled => _entitled;
  bool get isLoadingStore => _loadingStore;
  bool get isPurchasing => _purchasing;
  bool get isRestoring => _restoring;
  bool get isStoreAvailable => _storeAvailable;
  String? get localizedPrice => _product?.price;
  String? get message => _message;
  bool get messageIsError => _messageIsError;
  String? get storeError => _storeError;
  bool get endpointConfigured => _verificationUri != null;
  bool get canPurchase =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      _storeAvailable &&
      _product != null &&
      endpointConfigured &&
      !_purchasing &&
      !_restoring;
  bool get canRestore =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      _storeAvailable &&
      endpointConfigured &&
      !_purchasing &&
      !_restoring;

  Future<void> initialize() => _initializeFuture ??= _initialize();

  Future<void> refresh() async {
    final currentInitialization = _initializeFuture;
    if (currentInitialization != null) await currentInitialization;
    _initializeFuture = null;
    _storeAvailable = false;
    _loadingStore = true;
    _product = null;
    _storeError = null;
    _message = null;
    _messageIsError = false;
    _entitled = false;
    notifyListeners();
    await initialize();
  }

  Future<void> _initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _loadingStore = false;
      _storeError =
          'Voice purchases are available through Google Play on Android.';
      notifyListeners();
      return;
    }

    // Start storage read while checking Play availability. The stream listener
    // is already active from construction.
    final tokenFuture = _readCachedToken();
    try {
      _storeAvailable = await _store.isAvailable();
      if (_storeAvailable) {
        final response = await _store.queryProductDetails({productId});
        if (response.error != null) {
          _storeError = 'Could not load the Google Play product.';
        } else {
          for (final product in response.productDetails) {
            if (product.id == productId) {
              _product = product;
              break;
            }
          }
          if (_product == null) {
            _storeError =
                'The voice-practice product is not available in Google Play.';
          }
        }
      } else {
        _storeError =
            'Google Play billing is unavailable. Check the Play Store and try again.';
      }
    } catch (_) {
      _storeError = 'Could not connect to Google Play billing.';
    }

    final cachedToken = await tokenFuture;
    if (cachedToken != null && cachedToken.isNotEmpty) {
      final result = await _verifyPurchaseToken(cachedToken);
      switch (result) {
        case _VerificationResult.valid:
          _entitled = true;
          _setMessage('Voice practice is unlocked on this device.');
        case _VerificationResult.invalid:
          _entitled = false;
          await _deleteCachedToken();
          _setMessage('The saved voice-practice purchase is no longer valid.',
              isError: true);
        case _VerificationResult.unavailable:
          // An unconfigured or non-HTTPS endpoint is a definitive fail-closed
          // condition, not a temporary outage eligible for offline access.
          _entitled = false;
          _setMessage('Online purchase verification is not configured.',
              isError: true);
        case _VerificationResult.transientFailure:
          // Preserve only a token previously accepted by the verifier. This
          // allows a verified buyer to use voice practice during an outage.
          _entitled = true;
          _setMessage(
            'Could not recheck your purchase right now. Your last verified access is available offline.',
          );
      }
    }

    _loadingStore = false;
    notifyListeners();
  }

  Future<void> buyVoiceUnlock() async {
    if (!canPurchase) {
      _setMessage(_purchaseUnavailableMessage(), isError: true);
      return;
    }

    _setMessage(null);
    _purchasing = true;
    notifyListeners();
    try {
      final started = await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: _product!),
      );
      if (!started) {
        _purchasing = false;
        _setMessage('Google Play did not start the purchase. Please try again.',
            isError: true);
      }
    } catch (_) {
      _purchasing = false;
      _setMessage('The purchase could not be started. Please try again.',
          isError: true);
    }
    notifyListeners();
  }

  Future<void> restorePurchases() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _setMessage('Restore is available through Google Play on Android.',
          isError: true);
      return;
    }
    if (!_storeAvailable) {
      _setMessage(
          'Google Play billing is unavailable. Try again when connected.',
          isError: true);
      return;
    }
    if (!endpointConfigured) {
      _setMessage(
          'Secure purchase verification is not configured in this build.',
          isError: true);
      return;
    }

    _restoring = true;
    _restoreSawMatchingPurchase = false;
    _setMessage('Checking Google Play for a previous purchase.');
    notifyListeners();
    try {
      await _store.restorePurchases();
      // Restore results arrive through purchaseStream. Keep the progress state
      // briefly to allow the platform event queue to deliver its updates.
      await Future<void>.delayed(const Duration(seconds: 5));
      if (_restoring) {
        _restoring = false;
        if (!_restoreSawMatchingPurchase) {
          _setMessage('No previous voice-practice purchase was found.');
        }
        notifyListeners();
      }
    } catch (_) {
      _restoring = false;
      _setMessage('Purchases could not be restored. Please try again.',
          isError: true);
      notifyListeners();
    }
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> updates) async {
    for (final purchase in updates) {
      if (purchase.productID != productId) continue;
      if (_restoring) _restoreSawMatchingPurchase = true;

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _purchasing = true;
          _setMessage('Your purchase is pending approval in Google Play.');
          notifyListeners();
          break;
        case PurchaseStatus.canceled:
          _purchasing = false;
          _restoring = false;
          _setMessage('Purchase canceled. No payment was completed.');
          notifyListeners();
          break;
        case PurchaseStatus.error:
          _purchasing = false;
          _restoring = false;
          final detail = purchase.error?.message;
          _setMessage(
            detail == null || detail.isEmpty
                ? 'Google Play could not complete this purchase.'
                : 'Google Play could not complete this purchase: $detail',
            isError: true,
          );
          notifyListeners();
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _verifyUpdateBeforeCompleting(purchase);
          break;
      }
    }
  }

  Future<void> _verifyUpdateBeforeCompleting(PurchaseDetails purchase) async {
    _purchasing = false;
    _restoring = false;
    final token = purchase.verificationData.serverVerificationData;
    if (token.isEmpty) {
      _setMessage('Google Play did not provide a purchase token to verify.',
          isError: true);
      notifyListeners();
      return;
    }

    if (!_verificationInFlight.add(token)) return;
    try {
      final result = await _verifyPurchaseToken(token);
      switch (result) {
        case _VerificationResult.valid:
          var offlineCacheReady = true;
          try {
            await _secureStorage.write(
              key: _tokenKey,
              value: token,
              aOptions: _androidStorageOptions,
            );
          } catch (_) {
            // The server has verified this session's purchase; access can be
            // granted now, but offline access will not persist without storage.
            offlineCacheReady = false;
          }
          _entitled = true;
          _setMessage(
            offlineCacheReady
                ? 'Purchase verified. Voice practice is unlocked.'
                : 'Purchase verified. Secure offline caching is unavailable on this device.',
            isError: !offlineCacheReady,
          );
          await _completeVerifiedTransaction(purchase);
        case _VerificationResult.invalid:
          final cachedToken = await _readCachedToken();
          if (cachedToken == token) {
            _entitled = false;
            await _deleteCachedToken();
            _setMessage(
              'Google Play reports that the saved purchase is no longer valid.',
              isError: true,
            );
          } else {
            _setMessage(
              'Google Play could not verify this purchase. Existing access was not changed.',
              isError: true,
            );
          }
          await _completeVerifiedTransaction(purchase);
        case _VerificationResult.unavailable:
          _setMessage(
            'Online verification is unavailable. This purchase has not been unlocked.',
            isError: true,
          );
        // Do not complete: Play can redeliver after verification is configured.
        case _VerificationResult.transientFailure:
          _setMessage(
            'Purchase verification could not reach the service. Voice practice remains locked until it can be verified.',
            isError: true,
          );
        // Do not complete: Play can redeliver after a temporary outage.
      }
    } finally {
      _verificationInFlight.remove(token);
      notifyListeners();
    }
  }

  Future<void> _completeVerifiedTransaction(PurchaseDetails purchase) async {
    if (!purchase.pendingCompletePurchase) return;
    try {
      await _store.completePurchase(purchase);
    } catch (_) {
      _setMessage(
        'Purchase verified, but Google Play could not finish the transaction. It will be checked again.',
        isError: true,
      );
    }
  }

  Future<_VerificationResult> _verifyPurchaseToken(String token) async {
    final uri = _verificationUri;
    if (uri == null) return _VerificationResult.unavailable;

    HttpClient? client;
    try {
      client = HttpClient()
        ..connectionTimeout = _requestTimeout
        ..idleTimeout = _requestTimeout
        ..autoUncompress = true;
      final request = await client.postUrl(uri).timeout(_requestTimeout);
      request.followRedirects = false;
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.add(utf8.encode(jsonEncode(<String, String>{
        'productId': productId,
        'purchaseToken': token,
      })));

      final response = await request.close().timeout(_requestTimeout);
      final responseBytes =
          await response.fold<List<int>>(<int>[], (buffer, chunk) {
        if (buffer.length + chunk.length > 8192) {
          throw const FormatException(
              'Purchase verifier response is too large');
        }
        buffer.addAll(chunk);
        return buffer;
      }).timeout(_requestTimeout);
      if (response.statusCode == HttpStatus.tooManyRequests ||
          response.statusCode == HttpStatus.requestTimeout ||
          response.statusCode >= HttpStatus.internalServerError) {
        return _VerificationResult.transientFailure;
      }
      if (response.statusCode != HttpStatus.ok) {
        return _VerificationResult.unavailable;
      }

      final body = utf8.decode(responseBytes);
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic> || decoded['verified'] is! bool) {
        return _VerificationResult.unavailable;
      }
      if (decoded['verified'] == false) {
        return _VerificationResult.invalid;
      }
      if (decoded['productId'] != productId) {
        return _VerificationResult.unavailable;
      }
      return _VerificationResult.valid;
    } on SocketException {
      return _VerificationResult.transientFailure;
    } on TimeoutException {
      return _VerificationResult.transientFailure;
    } on HttpException {
      return _VerificationResult.transientFailure;
    } on FormatException {
      return _VerificationResult.unavailable;
    } catch (_) {
      return _VerificationResult.transientFailure;
    } finally {
      client?.close(force: true);
    }
  }

  Uri? get _verificationUri {
    final configured = _verifyBaseUrl.trim();
    if (configured.isEmpty) return null;
    final base = Uri.tryParse(configured);
    if (base == null ||
        base.scheme.toLowerCase() != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty) {
      return null;
    }
    return base.resolve('/v1/verify-purchase');
  }

  Future<String?> _readCachedToken() async {
    try {
      return await _secureStorage.read(
        key: _tokenKey,
        aOptions: _androidStorageOptions,
      );
    } catch (_) {
      _storeError = 'Secure purchase storage could not be read on this device.';
      return null;
    }
  }

  Future<void> _deleteCachedToken() async {
    try {
      await _secureStorage.delete(
        key: _tokenKey,
        aOptions: _androidStorageOptions,
      );
    } catch (_) {
      _setMessage(
          'Could not clear the saved purchase token from secure storage.',
          isError: true);
    }
  }

  String _purchaseUnavailableMessage() {
    if (!endpointConfigured) {
      return 'Voice purchase verification is not configured. Voice practice is unavailable in this release.';
    }
    if (!_storeAvailable) {
      return _storeError ?? 'Google Play billing is unavailable.';
    }
    if (_product == null) {
      return _storeError ??
          'The voice-practice product is not available in Google Play.';
    }
    return 'The purchase is currently unavailable. Please try again later.';
  }

  void _setMessage(String? value, {bool isError = false}) {
    _message = value;
    _messageIsError = isError;
  }

  @override
  void dispose() {
    unawaited(_purchaseSubscription?.cancel());
    super.dispose();
  }
}

enum _VerificationResult { valid, invalid, transientFailure, unavailable }
