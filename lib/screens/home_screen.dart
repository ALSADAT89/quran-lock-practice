// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/settings_service.dart';
import '../utils/app_theme.dart';
import '../widgets/geometric_pattern.dart';
import '../widgets/source_privacy_sheet.dart';
import '../widgets/stars_background.dart';
import 'practice_screen.dart';
import 'quran_reader_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _versesRecited = 0;
  int _matchedPractices = 0;
  int _recitationAttempts = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final settings = SettingsService.instance;
    final stats = await Future.wait<int>([
      settings.versesDisplayed,
      settings.successfulMatches,
      settings.recitationAttempts,
    ]);
    if (!mounted) return;
    setState(() {
      _versesRecited = stats[0];
      _matchedPractices = stats[1];
      _recitationAttempts = stats[2];
    });
  }

  Future<void> _openPractice() async {
    await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (ctx, anim, _) => const PracticeScreen(),
        transitionsBuilder: (ctx, anim, _, child) {
          return FadeTransition(opacity: anim, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
    if (mounted) await _loadStats();
  }

  Future<void> _openReader() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const QuranReaderScreen()),
    );
  }

  Future<void> _openSourcePrivacy() async {
    await showSourcePrivacySheet(
      context,
      onPracticeStatsReset: _loadStats,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.deepNight,
        body: StarsBackground(
          child: Stack(
            children: [
              const Positioned.fill(child: GeometricPattern(opacity: 0.04)),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 32),
                      _buildAppHeader(),
                      const SizedBox(height: 40),
                      _buildEnableCard(),
                      const SizedBox(height: 24),
                      _buildStatsRow(),
                      const SizedBox(height: 24),
                      _buildReaderButton(),
                      const SizedBox(height: 14),
                      _buildPracticeButton(),
                      const SizedBox(height: 24),
                      _buildInfoCards(),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: _openSourcePrivacy,
                          icon: const Icon(Icons.info_outline_rounded),
                          label: const Text('Sources & privacy'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.goldAccent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.goldAccent.withValues(alpha: 0.4),
                ),
                gradient: const LinearGradient(
                  colors: [AppTheme.navyDeep, AppTheme.midnightBlue],
                ),
              ),
              child: const Center(
                child: Text('☽', style: TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quran Lock',
                  style: GoogleFonts.crimsonPro(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                    height: 1,
                  ),
                ),
                Text(
                  'قفل القرآن',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.goldAccent,
                    letterSpacing: 1,
                  ),
                  textDirection: TextDirection.rtl,
                ),
              ],
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Sources and privacy',
              onPressed: _openSourcePrivacy,
              icon: const Icon(
                Icons.info_outline_rounded,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.2),
        const SizedBox(height: 16),
        Text(
          'Recite, reflect, and practice memorizing Qur\'anic verses.',
          style: GoogleFonts.crimsonPro(
            fontSize: 18,
            color: AppTheme.textSecondary,
            height: 1.5,
          ),
        ).animate().fadeIn(delay: 250.ms),
      ],
    );
  }

  Widget _buildEnableCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.28)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.goldAccent.withValues(alpha: 0.08),
            AppTheme.navyDeep,
          ],
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.goldAccent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_stories_rounded,
              color: AppTheme.goldAccent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verse-by-verse practice',
                  style: GoogleFonts.crimsonPro(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.goldLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Practice complete selected ayahs with optional on-device voice transcription or approximate Arabic text matching. This app does not replace or unlock your Android lock screen.',
                  style: GoogleFonts.lato(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 350.ms).slideY(begin: 0.2);
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: '📖',
            value: _versesRecited.toString(),
            label: 'Verses\nDisplayed',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: '✓',
            value: _matchedPractices.toString(),
            label: 'Matched\nPractices',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: '⭐',
            value: _recitationAttempts > 0
                ? '${((_matchedPractices / _recitationAttempts) * 100).round()}%'
                : '—',
            label: 'Match\nRate',
          ),
        ),
      ],
    ).animate().fadeIn(delay: 450.ms);
  }

  Widget _buildStatCard({
    required String icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.textMuted.withValues(alpha: 0.15)),
        color: AppTheme.navyDeep.withValues(alpha: 0.6),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.crimsonPro(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppTheme.goldAccent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.lato(
              fontSize: 10,
              color: AppTheme.textMuted,
              height: 1.3,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPracticeButton() {
    return GestureDetector(
      onTap: _openPractice,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.3)),
          gradient: const LinearGradient(
            colors: [AppTheme.goldAccent, AppTheme.goldLight],
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.auto_stories_rounded,
              color: AppTheme.deepNight,
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(
              'Start Verse Practice',
              style: GoogleFonts.crimsonPro(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.deepNight,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 550.ms);
  }

  Widget _buildReaderButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _openReader,
        icon: const Icon(Icons.menu_book_rounded),
        label: const Padding(
          padding: EdgeInsets.symmetric(vertical: 13),
          child: Text('Read the full Qur’an offline'),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.goldLight,
          side: BorderSide(color: AppTheme.goldAccent.withValues(alpha: 0.55)),
          textStyle: GoogleFonts.crimsonPro(
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    ).animate().fadeIn(delay: 500.ms);
  }

  Widget _buildInfoCards() {
    final cards = [
      (
        '📖',
        '30 selected complete ayahs',
        'Arabic text, English meanings, and translation footnotes are bundled for offline practice. This is a small selection, not a complete Qur’an edition.',
      ),
      (
        '↻',
        'Choose another ayah',
        'Move at your own pace and load another selected ayah whenever you want.',
      ),
      (
        '✦',
        'English meaning and notes',
        'Reveal the published English translation and its accompanying footnotes. Source and version details are available under Sources & privacy.',
      ),
      (
        'ⓘ',
        'Voice and practice limits',
        'Voice practice is an optional one-time purchase and needs a separate ~36 MB model download. After setup, speech runs locally and recordings are deleted. Matching does not assess Tajweed or unlock Android.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How it works',
          style: GoogleFonts.crimsonPro(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        ...cards.asMap().entries.map((entry) {
          final i = entry.key;
          final card = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.textMuted.withValues(alpha: 0.12),
                ),
                color: AppTheme.navyDeep.withValues(alpha: 0.4),
              ),
              child: Row(
                children: [
                  Text(card.$1, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.$2,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          card.$3,
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(delay: Duration(milliseconds: 650 + i * 80))
                .slideX(begin: 0.1),
          );
        }),
      ],
    );
  }
}
