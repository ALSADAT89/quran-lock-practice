import 'dart:async';

// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/verse.dart';
import '../services/quran_service.dart';
import '../services/purchase_service.dart';
import '../services/recitation_matcher.dart';
import '../services/settings_service.dart';
import '../services/speech_service.dart';
import '../utils/app_theme.dart';
import '../widgets/arabic_text.dart';
import '../widgets/mic_button.dart';
import '../widgets/source_privacy_sheet.dart';
import '../widgets/stars_background.dart';
import '../widgets/geometric_pattern.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen>
    with TickerProviderStateMixin {
  final QuranService _quranService = QuranService();
  final PurchaseService _purchaseService = PurchaseService();
  final RecitationMatcher _matcher = RecitationMatcher();
  final SpeechService _speechService = SpeechService();

  Verse? _currentVerse;
  MicState _micState = MicState.idle;
  String _feedbackText = '';
  bool _showTranslation = false;
  bool _isMatched = false;
  bool _voiceModelReady = false;
  bool _pressHeld = false;
  String _recognizedTranscript = '';

  late AnimationController _verseAnimController;

  @override
  void initState() {
    super.initState();
    _verseAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _purchaseService.addListener(_onPurchaseChanged);
    unawaited(_purchaseService.initialize());
    _speechService.addListener(_onSpeechChanged);
    unawaited(_speechService.refreshModelAvailability());
    _loadVerse();
  }

  void _onSpeechChanged() {
    if (!mounted) return;
    setState(() {
      _voiceModelReady = _speechService.isModelInstalled;
      switch (_speechService.state) {
        case SpeechState.listening:
          _micState = MicState.listening;
          break;
        case SpeechState.processing:
        case SpeechState.downloadingModel:
        case SpeechState.requestingPermission:
          _micState = MicState.processing;
          break;
        case SpeechState.error:
        case SpeechState.permissionDenied:
          _micState = MicState.failure;
          break;
        case SpeechState.idle:
        case SpeechState.done:
          if (!_isMatched) _micState = MicState.idle;
          break;
      }
    });
  }

  void _onPurchaseChanged() {
    if (!mounted) return;
    if (!_purchaseService.hasVoiceAccess && _speechService.isListening) {
      unawaited(_speechService.cancel());
    }
    setState(() {});
  }

  Future<void> _loadVerse() async {
    if (_speechService.isListening) await _speechService.cancel();
    if (!_quranService.isLoaded) {
      await _quranService.initialize();
    }
    if (!mounted) return;
    setState(() {
      _currentVerse = _quranService.getRandomVerse(excluding: _currentVerse);
      _feedbackText = '';
      _showTranslation = false;
      _micState = MicState.idle;
      _isMatched = false;
      _recognizedTranscript = '';
    });
    _verseAnimController.forward(from: 0);
    await SettingsService.instance.recordVerseDisplayed();
  }

  Future<void> _showRecitationEntry() async {
    final verse = _currentVerse;
    if (verse == null || _isMatched || _speechService.isBusy) return;
    setState(() {
      _recognizedTranscript = '';
      _feedbackText = '';
    });

    final controller = TextEditingController();
    final enteredText = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.navyDeep,
        title: Text(
          'Check your recitation',
          style: GoogleFonts.crimsonPro(
            color: AppTheme.textPrimary,
            fontSize: 22,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          textDirection: TextDirection.rtl,
          style: GoogleFonts.lato(color: AppTheme.textPrimary, fontSize: 18),
          decoration: const InputDecoration(
            hintText: 'Type the Arabic you remember',
            helperText:
                'Checked on this phone against the complete ayah. Matching is approximate.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Check'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || enteredText == null) return;

    await _checkAnswer(enteredText, verse);
  }

  Future<void> _checkAnswer(String enteredText, Verse verse) async {
    final result = _matcher.checkMatch(enteredText, verse.arabic);
    await SettingsService.instance.recordRecitationAttempt(
      matched: result.isMatch,
    );
    if (!mounted) return;

    if (result.isMatch) {
      _handleMatch();
    } else {
      setState(() {
        _micState = MicState.failure;
        _feedbackText =
            '${result.feedback} Word-match score: ${(result.accuracy * 100).round()}%.';
      });
    }
  }

  Future<void> _setupVoiceModel() async {
    if (!_purchaseService.hasVoiceAccess) return;
    await _speechService.downloadModel();
  }

  Future<void> _onMicPressDown() async {
    if (!_purchaseService.hasVoiceAccess ||
        !_voiceModelReady ||
        _speechService.isBusy ||
        _isMatched) {
      return;
    }
    _pressHeld = true;
    setState(() {
      _recognizedTranscript = '';
      _feedbackText = '';
      _micState = MicState.idle;
    });
    await _speechService.startListening();
    if (!mounted) return;
    if (!_pressHeld && _speechService.isListening) {
      await _finishVoiceAttempt();
    }
  }

  void _onMicPressUp() {
    _pressHeld = false;
    if (_speechService.isListening) unawaited(_finishVoiceAttempt());
  }

  Future<void> _finishVoiceAttempt() async {
    final verse = _currentVerse;
    if (!_purchaseService.hasVoiceAccess ||
        verse == null ||
        !_speechService.isListening) {
      return;
    }
    final transcript = await _speechService.stopListening();
    if (!mounted) return;
    if (transcript == null || transcript.isEmpty) {
      setState(() {
        _micState = MicState.failure;
        _feedbackText = _speechService.errorMessage.isEmpty
            ? 'No clear words recognized. Try again or use written checking.'
            : _speechService.errorMessage;
      });
      return;
    }
    setState(() => _recognizedTranscript = transcript);
    await _checkAnswer(transcript, verse);
  }

  void _handleMatch() {
    if (_isMatched) return;
    setState(() {
      _micState = MicState.success;
      _feedbackText =
          'Good word match. Please review Tajweed and pronunciation yourself.';
      _isMatched = true;
    });
  }

  @override
  void dispose() {
    _purchaseService.removeListener(_onPurchaseChanged);
    _speechService.removeListener(_onSpeechChanged);
    if (_speechService.isListening) unawaited(_speechService.cancel());
    _verseAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.deepNight,
      body: StarsBackground(
        child: Stack(
          children: [
            // Islamic geometric pattern overlay
            const Positioned.fill(child: GeometricPattern(opacity: 0.05)),

            // Main gradient
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xCC0A0E1A),
                      Color(0x880D1B2A),
                      Color(0xCC0A0E1A),
                    ],
                  ),
                ),
              ),
            ),

            // Content
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          _buildVerseCard(),
                          _buildControls(),
                          _buildFooter(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final now = DateTime.now();
    final hour = now.hour;
    final minute = now.minute.toString().padLeft(2, '0');

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Back to home',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppTheme.textPrimary,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Sources and privacy',
                onPressed: () => showSourcePrivacySheet(context),
                icon: const Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.textSecondary,
                ),
              ),
              Text(
                'VERSE PRACTICE',
                style: GoogleFonts.lato(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          // Time
          Text(
            '$hour:$minute',
            style: GoogleFonts.crimsonPro(
              fontSize: 72,
              fontWeight: FontWeight.w300,
              color: AppTheme.textPrimary,
              height: 1,
              letterSpacing: -2,
            ),
          ).animate().fadeIn(delay: 200.ms).slideY(begin: -0.3, end: 0),

          const SizedBox(height: 4),

          // Date
          Text(
            _formatDate(now),
            style: GoogleFonts.lato(
              fontSize: 14,
              color: AppTheme.textMuted,
              letterSpacing: 2,
            ),
          ).animate().fadeIn(delay: 350.ms),

          const SizedBox(height: 24),

          // Bismillah header
          ShaderMask(
            shaderCallback: (bounds) =>
                AppTheme.goldGradient.createShader(bounds),
            child: Text(
              '﷽',
              style: TextStyle(
                fontSize: 42,
                color: Colors.white,
                height: 1.4,
              ),
              textDirection: TextDirection.rtl,
            ),
          )
              .animate()
              .fadeIn(delay: 500.ms)
              .scale(begin: const Offset(0.8, 0.8)),
        ],
      ),
    );
  }

  Widget _buildVerseCard() {
    if (_currentVerse == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.goldAccent),
      );
    }

    return AnimatedBuilder(
      animation: _verseAnimController,
      builder: (context, child) {
        return Opacity(
          opacity: _verseAnimController.value,
          child: Transform.translate(
            offset: Offset(0, (1 - _verseAnimController.value) * 20),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppTheme.goldAccent.withValues(alpha: 0.2),
              width: 1,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.navyDeep.withValues(alpha: 0.8),
                AppTheme.midnightBlue.withValues(alpha: 0.9),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.goldAccent.withValues(alpha: 0.08),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Surah info
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [_buildVerseTag()],
                ),
                const SizedBox(height: 24),

                // Arabic verse — main focus
                ArabicVerseText(
                  arabic: _currentVerse!.arabic,
                  fontSize: _arabicFontSize(_currentVerse!.arabic),
                ),

                const SizedBox(height: 20),
                const GoldDivider(),
                const SizedBox(height: 20),

                // English meaning and source footnotes
                if (_showTranslation) ...[
                  Text(
                    _currentVerse!.translation,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.crimsonPro(
                      fontSize: 17,
                      color: AppTheme.textSecondary,
                      height: 1.7,
                    ),
                  ).animate().fadeIn(),
                  const SizedBox(height: 8),
                  Text(
                    'Source: ${_quranService.translationSource} · '
                    '${_quranService.translationTitle} · '
                    'v${_quranService.translationVersion}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lato(
                      fontSize: 10,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  if (_currentVerse!.footnotes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Footnotes: ${_currentVerse!.footnotes}',
                      textAlign: TextAlign.start,
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                        height: 1.5,
                      ),
                    ).animate().fadeIn(),
                  ],
                  const SizedBox(height: 12),
                ],
                _buildHintButton(
                  label: 'English meaning and notes',
                  isActive: _showTranslation,
                  onTap: () =>
                      setState(() => _showTranslation = !_showTranslation),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerseTag() {
    final surahLabel = _quranService.getSurahLabel(_currentVerse!.surah);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.4)),
        color: AppTheme.goldAccent.withValues(alpha: 0.08),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('◆', style: TextStyle(color: AppTheme.goldAccent, fontSize: 8)),
          const SizedBox(width: 8),
          Text(
            '$surahLabel  •  Ayah ${_currentVerse!.ayah}',
            style: GoogleFonts.lato(
              fontSize: 12,
              color: AppTheme.goldAccent,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(width: 8),
          Text('◆', style: TextStyle(color: AppTheme.goldAccent, fontSize: 8)),
        ],
      ),
    );
  }

  Widget _buildHintButton({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(
        isActive ? Icons.visibility_off_rounded : Icons.translate_rounded,
        size: 18,
      ),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: isActive ? AppTheme.goldAccent : AppTheme.textMuted,
        textStyle: GoogleFonts.lato(fontSize: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          if (!_purchaseService.hasVoiceAccess)
            _buildVoiceLockedPanel()
          else if (_voiceModelReady)
            _buildVoicePanel()
          else
            _buildModelSetupPanel(),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _feedbackText.isNotEmpty
                ? Padding(
                    key: ValueKey(_feedbackText),
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Text(
                      _feedbackText,
                      style: GoogleFonts.lato(
                        fontSize: 13,
                        color: _micState == MicState.success
                            ? AppTheme.successGreen
                            : _micState == MicState.failure
                                ? Colors.redAccent.shade100
                                : AppTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                : const SizedBox(key: ValueKey('empty'), height: 4),
          ),
          if (_recognizedTranscript.isNotEmpty) _buildTranscriptPanel(),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _speechService.isBusy || _isMatched
                  ? null
                  : _showRecitationEntry,
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Check written recitation'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.goldAccent,
                foregroundColor: AppTheme.deepNight,
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: GoogleFonts.lato(fontWeight: FontWeight.w700),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          TextButton.icon(
            onPressed: _speechService.isBusy ? null : _loadVerse,
            icon: const Icon(Icons.skip_next_rounded, size: 18),
            label: Text(
              _isMatched ? 'Practice another verse' : 'Show another verse',
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textSecondary,
            ),
          ),
          if (_isMatched)
            TextButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Done'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.emeraldAccent,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVoiceLockedPanel() {
    final purchase = _purchaseService;
    final price = purchase.localizedPrice;
    final status = purchase.message ??
        (purchase.isLoadingStore
            ? 'Checking Google Play availability…'
            : !purchase.endpointConfigured
                ? 'Secure purchase verification is not configured in this build.'
                : purchase.storeError);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.navyDeep.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.mic_rounded,
                color: AppTheme.goldAccent,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Optional voice practice',
                  style: GoogleFonts.lato(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Voice practice uses a one-time purchase. The 30 selected ayahs, '
            'English translation and footnotes, and typed practice remain free '
            'and work offline. After purchase, download the optional ~36 MB '
            'model; speech is processed on this phone.',
            style: GoogleFonts.lato(
              fontSize: 12,
              color: AppTheme.textMuted,
              height: 1.45,
            ),
          ),
          if (price != null) ...[
            const SizedBox(height: 9),
            Text(
              'One-time price: $price',
              style: GoogleFonts.lato(
                fontSize: 13,
                color: AppTheme.goldLight,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (status != null) ...[
            const SizedBox(height: 8),
            Text(
              status,
              textAlign: TextAlign.start,
              style: GoogleFonts.lato(
                fontSize: 11,
                color: purchase.messageIsError || purchase.storeError != null
                    ? Colors.redAccent.shade100
                    : AppTheme.textSecondary,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: purchase.canPurchase ? purchase.buyVoiceUnlock : null,
              icon: const Icon(Icons.lock_open_rounded),
              label: Text(
                purchase.isPurchasing
                    ? 'Waiting for Google Play…'
                    : purchase.canPurchase
                        ? 'Unlock voice practice${price == null ? '' : ' · $price'}'
                        : 'Purchase unavailable',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.goldAccent,
                foregroundColor: AppTheme.deepNight,
              ),
            ),
          ),
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: purchase.canRestore ? purchase.restorePurchases : null,
              icon: const Icon(Icons.restore_rounded, size: 17),
              label: const Text('Restore previous purchase'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.goldAccent,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          if (!purchase.isLoadingStore)
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: purchase.refresh,
                child: const Text('Retry purchase setup'),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.textMuted,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildModelSetupPanel() {
    final downloading = _speechService.state == SpeechState.downloadingModel;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.navyDeep.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.textMuted.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.mic_rounded,
                color: AppTheme.goldAccent,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'On-device voice practice',
                  style: GoogleFonts.lato(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Set up the Qur’an-recitation model once (~36 MB). The download is verified; after setup, voice audio is processed on this phone.',
            style: GoogleFonts.lato(
              fontSize: 12,
              color: AppTheme.textMuted,
              height: 1.45,
            ),
          ),
          if (downloading) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _speechService.downloadProgress,
              color: AppTheme.goldAccent,
              backgroundColor: AppTheme.textMuted.withValues(alpha: 0.2),
            ),
            const SizedBox(height: 5),
            Text(
              '${(_speechService.downloadProgress * 100).round()}% downloaded',
              style: GoogleFonts.lato(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ] else ...[
            if (_speechService.errorMessage.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                _speechService.errorMessage,
                style: GoogleFonts.lato(
                  fontSize: 12,
                  color: Colors.redAccent.shade100,
                ),
              ),
            ],
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _setupVoiceModel,
              icon: const Icon(Icons.download_rounded),
              label: Text(
                _speechService.state == SpeechState.error
                    ? 'Retry model setup'
                    : 'Set up voice model',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.goldAccent,
                foregroundColor: AppTheme.deepNight,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVoicePanel() {
    final processing = _speechService.state == SpeechState.processing;
    final requestingPermission =
        _speechService.state == SpeechState.requestingPermission;
    final micUnavailable = processing || _isMatched;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.navyDeep.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.textMuted.withValues(alpha: 0.16)),
      ),
      child: Column(
        children: [
          Text(
            'Voice check runs on this phone',
            style: GoogleFonts.lato(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          IgnorePointer(
            ignoring: micUnavailable,
            child: Opacity(
              opacity: micUnavailable ? 0.6 : 1,
              child: MicButton(
                state: _micState,
                onTapDown: _onMicPressDown,
                onTapUp: _onMicPressUp,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            requestingPermission
                ? 'Requesting microphone access…'
                : processing
                    ? 'Transcribing locally…'
                    : _speechService.isListening
                        ? 'Recite now, then release to check'
                        : 'Press and hold while reciting',
            style: GoogleFonts.lato(fontSize: 12, color: AppTheme.goldLight),
          ),
          if (processing) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(color: AppTheme.goldAccent),
          ],
          if (_speechService.errorMessage.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _speechService.errorMessage,
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 11,
                color: Colors.redAccent.shade100,
              ),
            ),
          ],
          if (_speechService.microphonePermanentlyDenied)
            TextButton.icon(
              onPressed: () =>
                  unawaited(_speechService.openMicrophoneSettings()),
              icon: const Icon(Icons.settings_rounded, size: 16),
              label: const Text('Open app permissions in Settings'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.goldAccent,
                visualDensity: VisualDensity.compact,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Word matching is approximate; it does not grade Tajweed or unlock the phone.',
            textAlign: TextAlign.center,
            style: GoogleFonts.lato(
              fontSize: 10,
              color: AppTheme.textMuted,
              height: 1.35,
            ),
          ),
          TextButton.icon(
            onPressed:
                _speechService.isBusy ? null : _speechService.removeModel,
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: const Text('Remove the 36 MB model'),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textMuted,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranscriptPanel() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.midnightBlue.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transcript heard',
            style: GoogleFonts.lato(fontSize: 11, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            _recognizedTranscript,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: GoogleFonts.lato(
              fontSize: 18,
              color: AppTheme.textPrimary,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'القرآن الكريم',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textMuted.withValues(alpha: 0.6),
              letterSpacing: 2,
            ),
            textDirection: TextDirection.rtl,
          ),
        ],
      ),
    );
  }

  double _arabicFontSize(String arabic) {
    if (arabic.length < 30) return 38;
    if (arabic.length < 60) return 32;
    return 26;
  }

  String _formatDate(DateTime date) {
    const days = [
      'SUNDAY',
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
    ];
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return '${days[date.weekday % 7]}, ${months[date.month - 1]} ${date.day}';
  }
}
