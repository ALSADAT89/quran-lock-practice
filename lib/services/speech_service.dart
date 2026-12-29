import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

enum SpeechState {
  idle,
  downloadingModel,
  requestingPermission,
  listening,
  processing,
  done,
  error,
  permissionDenied,
}

/// On-device Qur'an-recitation transcription for practice feedback.
///
/// The model is downloaded once, explicitly, and then runs without a network
/// connection. Audio is recorded to a temporary WAV file, processed locally,
/// and deleted whether transcription succeeds or fails.
class SpeechService extends ChangeNotifier {
  static final SpeechService _instance = SpeechService._internal();
  factory SpeechService() => _instance;
  SpeechService._internal();

  static const int modelBytes = 36081762;
  static const String modelSha256 =
      '88f9df290d57b8890275d79187b77515aeeb12626a42bc76cbd0f8bfcaff00f0';
  static const String modelUrl =
      'https://huggingface.co/Abdou/quran-asr-small/resolve/'
      '89fa27a5f643fe6c565725f7869a7312337d9e3c/model.int8.onnx';
  static const Duration maxRecordingDuration = Duration(seconds: 45);

  final AudioRecorder _recorder = AudioRecorder();
  SpeechState _state = SpeechState.idle;
  String _recognizedText = '';
  String _errorMessage = '';
  double _downloadProgress = 0;
  bool _modelInstalled = false;
  bool _microphonePermanentlyDenied = false;
  Timer? _recordingTimer;
  String? _modelPath;
  String? _tokensPath;
  String? _recordingPath;
  bool _pathsReady = false;

  SpeechState get state => _state;
  String get recognizedText => _recognizedText;
  String get errorMessage => _errorMessage;
  double get downloadProgress => _downloadProgress;
  bool get isModelInstalled => _modelInstalled;
  bool get microphonePermanentlyDenied => _microphonePermanentlyDenied;
  bool get isListening => _state == SpeechState.listening;
  bool get isBusy =>
      _state == SpeechState.downloadingModel ||
      _state == SpeechState.requestingPermission ||
      _state == SpeechState.listening ||
      _state == SpeechState.processing;

  Future<void> refreshModelAvailability() async {
    try {
      await _ensurePaths();
      final file = File(_modelPath!);
      _modelInstalled =
          await file.exists() && await file.length() == modelBytes;
      if (!_modelInstalled && await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      _modelInstalled = false;
    }
    notifyListeners();
  }

  Future<void> cleanupStaleRecordings() async {
    try {
      final tempDirectory = await getTemporaryDirectory();
      await for (final entity in tempDirectory.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = entity.path.split(Platform.pathSeparator).last;
        if (name.startsWith('quran_recitation_') && name.endsWith('.wav')) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Temporary files are also managed by the operating system.
    }
  }

  Future<void> downloadModel() async {
    if (_state == SpeechState.downloadingModel) return;
    _state = SpeechState.downloadingModel;
    _downloadProgress = 0;
    _errorMessage = '';
    notifyListeners();

    HttpClient? client;
    IOSink? output;
    File? partialFile;
    try {
      await _ensurePaths();
      await _materializeTokens();
      final modelFile = File(_modelPath!);
      if (await modelFile.exists() && await modelFile.length() == modelBytes) {
        _modelInstalled = true;
        _state = SpeechState.idle;
        notifyListeners();
        return;
      }

      partialFile = File('${_modelPath!}.part');
      if (await partialFile.exists()) await partialFile.delete();
      client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
      final request = await client.getUrl(Uri.parse(modelUrl));
      request.headers.set(HttpHeaders.userAgentHeader, 'QuranLock/1.0');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'Model download returned HTTP ${response.statusCode}.',
        );
      }
      if (response.contentLength != modelBytes) {
        await response.drain<void>();
        throw const FormatException(
          'The model download has an unexpected size.',
        );
      }

      output = partialFile.openWrite(mode: FileMode.writeOnly);
      final digestSink = _DigestCaptureSink();
      final hasher = sha256.startChunkedConversion(digestSink);
      var received = 0;
      var lastPercent = -1;
      await for (final chunk in response) {
        output.add(chunk);
        hasher.add(chunk);
        received += chunk.length;
        final percent = (received * 100 / modelBytes).floor();
        if (percent != lastPercent) {
          lastPercent = percent;
          _downloadProgress = received / modelBytes;
          notifyListeners();
        }
      }
      await output.flush();
      await output.close();
      output = null;
      hasher.close();

      final actualHash = digestSink.digest?.toString();
      if (received != modelBytes || actualHash != modelSha256) {
        throw const FormatException(
          'The downloaded model failed its integrity check. Please try again.',
        );
      }
      await partialFile.rename(_modelPath!);
      _modelInstalled = true;
      _downloadProgress = 1;
      _state = SpeechState.idle;
      notifyListeners();
    } catch (error) {
      try {
        await output?.close();
      } catch (_) {}
      try {
        if (partialFile != null && await partialFile.exists()) {
          await partialFile.delete();
        }
      } catch (_) {}
      _modelInstalled = false;
      _errorMessage = _downloadErrorFor(error);
      _state = SpeechState.error;
      notifyListeners();
    } finally {
      client?.close(force: true);
    }
  }

  Future<void> startListening() async {
    if (_state == SpeechState.listening || isBusy) return;
    await _ensurePaths();
    if (!_modelInstalled) {
      _errorMessage = 'Set up the on-device voice model before recording.';
      _state = SpeechState.error;
      notifyListeners();
      return;
    }

    _state = SpeechState.requestingPermission;
    _microphonePermanentlyDenied = false;
    _errorMessage = '';
    notifyListeners();

    PermissionStatus permission;
    try {
      permission = await Permission.microphone.request();
    } catch (_) {
      _errorMessage =
          'Microphone permission could not be requested on this device.';
      _state = SpeechState.error;
      notifyListeners();
      return;
    }
    if (!permission.isGranted) {
      _microphonePermanentlyDenied = permission.isPermanentlyDenied;
      _errorMessage = permission.isPermanentlyDenied
          ? 'Microphone access is blocked. Enable it in Android Settings to recite by voice.'
          : 'Microphone permission is needed to record a practice recitation.';
      _state = SpeechState.permissionDenied;
      notifyListeners();
      return;
    }

    try {
      final tempDirectory = await getTemporaryDirectory();
      _recordingPath =
          '${tempDirectory.path}/quran_recitation_${DateTime.now().microsecondsSinceEpoch}.wav';
      _recognizedText = '';
      _errorMessage = '';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
        path: _recordingPath!,
      );
      _state = SpeechState.listening;
      notifyListeners();
      _recordingTimer?.cancel();
      _recordingTimer = Timer(maxRecordingDuration, () {
        if (isListening) unawaited(_stopAfterMaximumDuration());
      });
    } catch (_) {
      _errorMessage =
          'Could not start recording. Check microphone access and try again.';
      _state = SpeechState.error;
      notifyListeners();
      await _deleteRecording();
    }
  }

  Future<void> openMicrophoneSettings() async {
    await openAppSettings();
  }

  Future<void> _stopAfterMaximumDuration() async {
    await stopListening();
  }

  Future<String?> stopListening() async {
    if (!isListening) return null;
    _recordingTimer?.cancel();
    _recordingTimer = null;
    _state = SpeechState.processing;
    notifyListeners();

    String? path;
    try {
      path = await _recorder.stop();
      final recordingPath = path ?? _recordingPath;
      if (recordingPath == null) {
        throw const FormatException('The recording could not be saved.');
      }
      final audioBytes = await File(recordingPath).readAsBytes();
      final samples = _decodePcm16Wave(audioBytes);
      if (samples.length < 8000) {
        throw const FormatException(
          'Please recite a little more before releasing the button.',
        );
      }

      final modelPath = _modelPath!;
      final tokensPath = _tokensPath!;
      final text = await Isolate.run(
        () => _transcribeSamples(samples, modelPath, tokensPath),
      );
      _recognizedText =
          text.replaceAll('▁', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
      _state = SpeechState.done;
      if (_recognizedText.isEmpty) {
        _errorMessage =
            'No clear words were recognized. Try again or use written checking.';
      } else {
        _errorMessage = '';
      }
      notifyListeners();
      return _recognizedText;
    } catch (error) {
      _errorMessage = _transcriptionErrorFor(error);
      _state = SpeechState.error;
      notifyListeners();
      return null;
    } finally {
      await _deleteRecording(path);
      _recordingPath = null;
    }
  }

  Future<void> cancel() async {
    _recordingTimer?.cancel();
    _recordingTimer = null;
    try {
      if (isListening) await _recorder.cancel();
    } catch (_) {}
    await _deleteRecording();
    _state = SpeechState.idle;
    _errorMessage = '';
    _recognizedText = '';
    notifyListeners();
  }

  Future<void> removeModel() async {
    await _ensurePaths();
    final file = File(_modelPath!);
    if (await file.exists()) await file.delete();
    final tokensFile = File(_tokensPath!);
    if (await tokensFile.exists()) await tokensFile.delete();
    _modelInstalled = false;
    _recognizedText = '';
    _errorMessage = '';
    _state = SpeechState.idle;
    notifyListeners();
  }

  Future<void> _ensurePaths() async {
    if (_pathsReady) return;
    final support = await getApplicationSupportDirectory();
    final modelDirectory = Directory('${support.path}/models/quran-asr-small');
    await modelDirectory.create(recursive: true);
    _modelPath = '${modelDirectory.path}/model.int8.onnx';
    _tokensPath = '${modelDirectory.path}/tokens.txt';
    _pathsReady = true;
  }

  Future<void> _materializeTokens() async {
    final file = File(_tokensPath!);
    final bytes = await rootBundle.load(
      'assets/asr/quran-asr-small/tokens.txt',
    );
    final tokenBytes = bytes.buffer.asUint8List(
      bytes.offsetInBytes,
      bytes.lengthInBytes,
    );
    await file.writeAsBytes(tokenBytes, flush: true);
  }

  Future<void> _deleteRecording([String? explicitPath]) async {
    final path = explicitPath ?? _recordingPath;
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  String _downloadErrorFor(Object error) {
    if (error is SocketException || error is HttpException) {
      return 'Could not download the 36 MB voice model. Check your connection and try again.';
    }
    if (error is FileSystemException) {
      return 'There is not enough accessible storage for the voice model.';
    }
    return error is FormatException
        ? error.message
        : 'Voice model setup failed. Please try again.';
  }

  String _transcriptionErrorFor(Object error) {
    if (error is FileSystemException) {
      return 'Could not read the temporary recording. Please try again.';
    }
    if (error is FormatException) return error.message;
    return 'On-device transcription failed. Try again or use written checking.';
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    unawaited(_recorder.dispose());
    super.dispose();
  }
}

class _DigestCaptureSink implements Sink<Digest> {
  Digest? digest;

  @override
  void add(Digest value) => digest = value;

  @override
  void close() {}
}

Float32List _decodePcm16Wave(Uint8List bytes) {
  if (bytes.length < 44 ||
      String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF' ||
      String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') {
    throw const FormatException(
      'The microphone did not produce a valid WAV recording.',
    );
  }

  final data = ByteData.sublistView(bytes);
  var offset = 12;
  int? audioFormat;
  int? channels;
  int? sampleRate;
  int? bitsPerSample;
  int? audioOffset;
  int? audioLength;

  while (offset + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final length = data.getUint32(offset + 4, Endian.little);
    final contentOffset = offset + 8;
    if (contentOffset + length > bytes.length) {
      throw const FormatException('The recording file is incomplete.');
    }
    if (id == 'fmt ' && length >= 16) {
      audioFormat = data.getUint16(contentOffset, Endian.little);
      channels = data.getUint16(contentOffset + 2, Endian.little);
      sampleRate = data.getUint32(contentOffset + 4, Endian.little);
      bitsPerSample = data.getUint16(contentOffset + 14, Endian.little);
    } else if (id == 'data') {
      audioOffset = contentOffset;
      audioLength = length;
    }
    offset = contentOffset + length + (length.isOdd ? 1 : 0);
  }

  if (audioFormat != 1 ||
      channels != 1 ||
      bitsPerSample != 16 ||
      sampleRate == null ||
      audioOffset == null ||
      audioLength == null) {
    throw const FormatException('Expected a 16 kHz mono PCM WAV recording.');
  }
  if (sampleRate != 16000) {
    throw const FormatException(
      'The microphone recording was not captured at 16 kHz.',
    );
  }

  final sampleCount = audioLength ~/ 2;
  final samples = Float32List(sampleCount);
  for (var i = 0; i < sampleCount; i++) {
    samples[i] = data.getInt16(audioOffset + i * 2, Endian.little) / 32768.0;
  }
  return samples;
}

String _transcribeSamples(
  Float32List samples,
  String modelPath,
  String tokensPath,
) {
  sherpa.initBindings();
  final recognizer = sherpa.OfflineRecognizer(
    sherpa.OfflineRecognizerConfig(
      model: sherpa.OfflineModelConfig(
        zipformerCtc: sherpa.OfflineZipformerCtcModelConfig(model: modelPath),
        tokens: tokensPath,
        numThreads: 2,
        debug: false,
        provider: 'cpu',
      ),
      decodingMethod: 'greedy_search',
    ),
  );
  final stream = recognizer.createStream();
  try {
    stream.acceptWaveform(samples: samples, sampleRate: 16000);
    recognizer.decode(stream);
    return recognizer.getResult(stream).text;
  } finally {
    stream.free();
    recognizer.free();
  }
}
