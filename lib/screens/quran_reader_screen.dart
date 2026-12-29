// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/quran_surah.dart';
import '../services/quran_service.dart';
import '../utils/app_theme.dart';

class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({super.key, this.initialSurah = 1});

  final int initialSurah;

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  final QuranService _quran = QuranService();
  late final Future<void> _loadFuture;
  late int _surahNumber;

  @override
  void initState() {
    super.initState();
    _surahNumber = widget.initialSurah.clamp(1, 114);
    _loadFuture = _quran.initializeReader();
  }

  void _changeSurah(int number) {
    if (number < 1 || number > 114) return;
    setState(() => _surahNumber = number);
  }

  Future<void> _showSurahPicker() async {
    final chosen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.navyDeep,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.8,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Choose a surah',
                        style: Theme.of(sheetContext)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: AppTheme.goldLight),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _quran.readerSurahs.length,
                  itemBuilder: (context, index) {
                    final surah = _quran.readerSurahs[index];
                    final selected = surah.number == _surahNumber;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: selected
                            ? AppTheme.goldAccent.withValues(alpha: 0.18)
                            : AppTheme.surface,
                        child: Text(
                          '${surah.number}',
                          style: TextStyle(
                            color: selected
                                ? AppTheme.goldLight
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                      title: Text(
                        surah.nameArabic,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 20,
                        ),
                      ),
                      subtitle: Text(
                        '${surah.ayahs.length} ayahs',
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                      trailing: selected
                          ? const Icon(Icons.check, color: AppTheme.goldAccent)
                          : null,
                      onTap: () => Navigator.pop(sheetContext, surah.number),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) _changeSurah(chosen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qur’an reader'),
        actions: [
          IconButton(
            tooltip: 'Choose surah',
            onPressed: _showSurahPicker,
            icon: const Icon(Icons.list_rounded),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'The bundled Quran text could not be loaded. Reinstall the app or check the content bundle.\n\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.error),
                ),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.goldAccent),
            );
          }
          return _buildSurah(_quran.getReaderSurah(_surahNumber));
        },
      ),
    );
  }

  Widget _buildSurah(QuranSurah surah) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Previous surah',
                onPressed: surah.number > 1
                    ? () => _changeSurah(surah.number - 1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: TextButton(
                  onPressed: _showSurahPicker,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: Column(
                    children: [
                      Text(
                        surah.nameArabic,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontSize: 26,
                          color: AppTheme.goldLight,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Surah ${surah.number}  •  ${surah.ayahs.length} ayahs',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next surah',
                onPressed: surah.number < 114
                    ? () => _changeSurah(surah.number + 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            key: PageStorageKey<int>(surah.number),
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            itemCount: surah.ayahs.length,
            separatorBuilder: (context, index) => const SizedBox(height: 18),
            itemBuilder: (context, index) => _buildAyah(surah.ayahs[index]),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 10),
          decoration: BoxDecoration(
            color: AppTheme.navyDeep,
            border: Border(
              top: BorderSide(
                  color: AppTheme.goldAccent.withValues(alpha: 0.18)),
            ),
          ),
          child: const Text(
            'Arabic text: Tanzil Project · Uthmani 1.1 · read Sources & privacy for license',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _buildAyah(QuranAyah ayah) {
    return Semantics(
      label: 'Ayah ${ayah.number}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7, right: 12),
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppTheme.goldAccent.withValues(alpha: 0.4)),
                color: AppTheme.goldAccent.withValues(alpha: 0.07),
              ),
              child: Text(
                '${ayah.number}',
                style: const TextStyle(
                  color: AppTheme.goldLight,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              ayah.text,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style:
                  AppTheme.arabicFallback(fontSize: 27).copyWith(height: 2.05),
            ),
          ),
        ],
      ),
    );
  }
}
