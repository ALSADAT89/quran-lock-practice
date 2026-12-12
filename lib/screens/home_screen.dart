import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/settings_service.dart';
import '../utils/app_theme.dart';
import '../widgets/geometric_pattern.dart';
import '../widgets/stars_background.dart';
import 'practice_screen.dart';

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
                      _buildPracticeButton(),
                      const SizedBox(height: 24),
                      _buildInfoCards(),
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
                  'Read an excerpt, recite aloud with optional on-device transcription, or check typed Arabic/transliteration. This app does not replace or unlock your Android lock screen.',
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

  Widget _buildInfoCards() {
    final cards = [
      (
        '📖',
        'Bundled verse excerpts',
        'Selected Arabic passages, transliterations and English translations are included for offline reading. This is not a complete Qur’an text; the set is not fully verified, and known partial ayah excerpts are labeled in the practice screen.',
      ),
      (
        '↻',
        'Choose another excerpt',
        'Move at your own pace and load another verse whenever you want.',
      ),
      (
        '✦',
        'Helpful hints',
        'Tap "Transliteration" or "Translation" hints if you need help.',
      ),
      (
        'ⓘ',
        'Voice and security limits',
        'The optional model downloads once (~36 MB); after setup, speech runs locally and recordings are deleted. Word matching is approximate and does not assess Tajweed or unlock Android.',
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
            child:
                Container(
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
