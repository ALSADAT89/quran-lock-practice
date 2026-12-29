import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/quran_surah.dart';
import '../models/verse.dart';

class QuranService {
  static final QuranService _instance = QuranService._internal();
  factory QuranService() => _instance;
  QuranService._internal();

  List<Verse> _verses = [];
  Map<String, dynamic> _contentSources = {};
  List<QuranSurah> _readerSurahs = [];
  Future<void>? _readerInitialization;
  final Random _random = Random();
  final List<int> _recentIds = [];

  Future<void> initialize() async {
    if (_verses.isNotEmpty && _contentSources.isNotEmpty) return;

    final versesJson = await rootBundle.loadString('assets/quran/verses.json');
    final sourcesJson = await rootBundle.loadString(
      'assets/quran/content_sources.json',
    );

    final List<dynamic> versesList = json.decode(versesJson);
    _verses = versesList.map((v) => Verse.fromJson(v)).toList();
    _contentSources = json.decode(sourcesJson) as Map<String, dynamic>;
  }

  Future<void> initializeReader() {
    if (_readerSurahs.isNotEmpty) return Future<void>.value();
    return _readerInitialization ??= _loadReader();
  }

  Future<void> _loadReader() async {
    final readerJson = await rootBundle.loadString(
      'assets/quran/full_quran.json',
    );
    final data = json.decode(readerJson) as Map<String, dynamic>;
    if (data['source'] != 'Tanzil Project' || data['text_version'] != '1.1') {
      throw const FormatException('Unexpected full Quran source metadata.');
    }
    final rawSurahs = data['surahs'] as List<dynamic>;
    final surahs = rawSurahs
        .map((item) => QuranSurah.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    final ayahCount =
        surahs.fold<int>(0, (sum, surah) => sum + surah.ayahs.length);
    if (surahs.length != 114 || ayahCount != 6236) {
      throw FormatException(
        'Invalid full Quran dataset: ${surahs.length} surahs, $ayahCount ayahs.',
      );
    }
    for (var index = 0; index < surahs.length; index++) {
      final surah = surahs[index];
      if (surah.number != index + 1 ||
          surah.nameArabic.trim().isEmpty ||
          surah.ayahs.isEmpty) {
        throw FormatException('Invalid surah entry at position ${index + 1}.');
      }
      for (var ayahIndex = 0; ayahIndex < surah.ayahs.length; ayahIndex++) {
        final ayah = surah.ayahs[ayahIndex];
        if (ayah.number != ayahIndex + 1 || ayah.text.trim().isEmpty) {
          throw FormatException(
            'Invalid ayah entry at ${surah.number}:${ayahIndex + 1}.',
          );
        }
      }
    }
    _readerSurahs = List<QuranSurah>.unmodifiable(surahs);
  }

  List<QuranSurah> get readerSurahs =>
      List<QuranSurah>.unmodifiable(_readerSurahs);

  QuranSurah getReaderSurah(int surahNumber) {
    if (_readerSurahs.isEmpty) {
      throw StateError(
          'Call initializeReader() before accessing reader content.');
    }
    if (surahNumber < 1 || surahNumber > _readerSurahs.length) {
      throw RangeError.range(
          surahNumber, 1, _readerSurahs.length, 'surahNumber');
    }
    return _readerSurahs[surahNumber - 1];
  }

  Verse getRandomVerse({Verse? excluding}) {
    List<Verse> pool = _verses.where((v) {
      if (excluding != null && v.id == excluding.id) return false;
      if (_recentIds.contains(v.id)) return false;
      return true;
    }).toList();

    if (pool.isEmpty) {
      _recentIds.clear();
      pool = _verses
          .where((v) => excluding == null || v.id != excluding.id)
          .toList();
    }

    final verse = pool[_random.nextInt(pool.length)];

    _recentIds.add(verse.id);
    if (_recentIds.length > 10) _recentIds.removeAt(0);

    return verse;
  }

  String getSurahLabel(int surahNumber) => 'Surah $surahNumber';

  String get arabicSourceName =>
      _sourceSection('arabic')['publisher'] as String;

  String get arabicTextVersion =>
      _sourceSection('arabic')['text_version'] as String;

  String get arabicLicense => _sourceSection('arabic')['license'] as String;

  String get arabicSourceUrl =>
      _sourceSection('arabic')['required_link'] as String;

  String get arabicLicenseUrl =>
      _sourceSection('arabic')['license_url'] as String;

  String get translationPublisher =>
      _sourceSection('english_translation')['publisher'] as String;

  String get translationTitle =>
      _sourceSection('english_translation')['title'] as String;

  String get translationSource =>
      _sourceSection('english_translation')['source'] as String;

  String get translationVersion =>
      _sourceSection('english_translation')['version'] as String;

  String get translationSourceUrl =>
      _sourceSection('english_translation')['source_url'] as String;

  String get translationTermsUrl =>
      _sourceSection('english_translation')['terms_url'] as String;

  Map<String, dynamic> _sourceSection(String key) {
    return _contentSources[key] as Map<String, dynamic>? ?? {};
  }

  Map<String, dynamic> get contentSources =>
      Map<String, dynamic>.unmodifiable(_contentSources);

  bool get isLoaded => _verses.isNotEmpty;
  bool get isReaderLoaded => _readerSurahs.isNotEmpty;
}
