// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/quran_service.dart';
import '../services/settings_service.dart';
import '../utils/app_theme.dart';

Future<void> showSourcePrivacySheet(
  BuildContext context, {
  Future<void> Function()? onPracticeStatsReset,
}) async {
  final sources = QuranService();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.navyDeep,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: FractionallySizedBox(
        heightFactor: 0.88,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textMuted.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Sources & privacy',
                style: Theme.of(sheetContext).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 18),
              _sectionTitle(sheetContext, 'Qur’anic Arabic text'),
              _body(
                sheetContext,
                'The full offline reader contains 114 surahs and 6,236 ayahs. '
                'Its Arabic Uthmani text is reproduced verbatim from '
                '${sources.arabicSourceName}, Uthmani text version '
                '${sources.arabicTextVersion}. The text is licensed under '
                '${sources.arabicLicense}. The source and license are shown '
                'here so readers can follow updates. The full reader is Arabic '
                'only; English translation is not included for the full Quran.',
              ),
              _sourceButton(
                sheetContext,
                'Open Tanzil source',
                sources.arabicSourceUrl,
              ),
              _sourceButton(
                sheetContext,
                'Read Tanzil text license',
                sources.arabicLicenseUrl,
              ),
              const SizedBox(height: 16),
              _sectionTitle(sheetContext, 'English meaning and notes'),
              _body(
                sheetContext,
                '${sources.translationTitle}, published by '
                '${sources.translationPublisher} through '
                '${sources.translationSource}, version '
                '${sources.translationVersion}. The translation and footnotes '
                'are included unchanged only for the 30 selected practice '
                'ayahs and remain free to every user, '
                'including users who do not buy voice practice.',
              ),
              _sourceButton(
                sheetContext,
                'Open QuranEnc translation source',
                sources.translationSourceUrl,
              ),
              _sourceButton(
                sheetContext,
                'Read QuranEnc republication terms',
                sources.translationTermsUrl,
              ),
              const SizedBox(height: 16),
              _sectionTitle(sheetContext, 'Optional voice purchase and data'),
              _body(
                sheetContext,
                'Voice practice is a one-time Google Play purchase. If you buy '
                'or restore it, the app sends the Google Play purchase token '
                'and product ID over HTTPS to the Quran Lock verifier, which '
                'checks the purchase with Google Play and does not store or log '
                'the token. A previously verified token is stored in encrypted '
                'app storage for offline access. Voice recordings and '
                'transcripts are not sent to a server.',
              ),
              const SizedBox(height: 16),
              _sectionTitle(sheetContext, 'Offline use and microphone'),
              _body(
                sheetContext,
                'Bundled Arabic text, English meanings, and typed Arabic '
                'checking work offline. The complete Arabic reader is also '
                'bundled and works offline. Voice checking needs an optional '
                'one-time download of about 36 MB. After setup, audio is '
                'transcribed on this device.',
              ),
              _body(
                sheetContext,
                'The microphone is used only after you start a voice attempt. '
                'Recordings are temporary, limited to 45 seconds, and deleted '
                'after transcription, cancellation, or failure. The app does '
                'not send recordings or transcripts to a server. The model '
                'download contacts Hugging Face; that service may receive '
                'connection metadata such as your IP address, and redirected '
                'content-delivery services may receive it too. Source and '
                'license links open your external browser; linked websites '
                'have their own privacy practices. Practice counters stay in '
                'local app preferences and can be reset here; Android app backup '
                'is disabled. The app has no account, analytics, or cloud sync.',
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: sheetContext,
                      builder: (dialogContext) => AlertDialog(
                        backgroundColor: AppTheme.navyDeep,
                        title: const Text('Reset practice counters?'),
                        content: const Text(
                          'This clears the practice counters stored on this '
                          'device. This action cannot be undone.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.goldAccent,
                            ),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true) return;
                    await SettingsService.instance.resetPracticeStats();
                    await onPracticeStatsReset?.call();
                    if (!sheetContext.mounted) return;
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(
                        content: Text('Local practice counters reset.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Reset local practice counters'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.goldAccent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _sectionTitle(sheetContext, 'Practice limits'),
              _body(
                sheetContext,
                'Typed and voice practice use only 30 selected ayahs; the full '
                'Arabic reader is a separate read-only feature. Word matching '
                'is approximate and does not evaluate Tajweed, '
                'pronunciation, or religious correctness. The app does not '
                'unlock or replace Android’s secure device lock.',
              ),
              const SizedBox(height: 16),
              _sectionTitle(sheetContext, 'Third-party licenses'),
              _body(
                sheetContext,
                'Font and software license notices are available in the app.',
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LicensePage(
                          applicationName: 'Quran Lock',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.description_outlined, size: 16),
                  label: const Text('View third-party licenses'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.goldAccent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _sectionTitle(BuildContext context, String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppTheme.goldLight,
            fontWeight: FontWeight.w700,
          ),
    ),
  );
}

Widget _body(BuildContext context, String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textSecondary,
            height: 1.45,
          ),
    ),
  );
}

Widget _sourceButton(BuildContext context, String label, String url) {
  return Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: () async {
        final uri = Uri.tryParse(url);
        if (uri == null) return;
        final opened =
            await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!opened && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open the source link.')),
          );
        }
      },
      icon: const Icon(Icons.open_in_new_rounded, size: 16),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.goldAccent,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),
    ),
  );
}
