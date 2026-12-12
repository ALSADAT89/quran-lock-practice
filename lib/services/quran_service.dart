import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/verse.dart';

class QuranService {
  static final QuranService _instance = QuranService._internal();
  factory QuranService() => _instance;
  QuranService._internal();

  List<Verse> _verses = [];
  Map<String, String> _surahNames = {};
  final Random _random = Random();
  final List<int> _recentIds = [];

  Future<void> initialize() async {
    final versesJson = await rootBundle.loadString('assets/quran/verses.json');
    final surahJson = await rootBundle.loadString(
      'assets/quran/surah_names.json',
    );

    final List<dynamic> versesList = json.decode(versesJson);
    _verses = versesList.map((v) => Verse.fromJson(v)).toList();

    final Map<String, dynamic> surahMap = json.decode(surahJson);
    _surahNames = surahMap.map((k, v) => MapEntry(k, v.toString()));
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

  String getSurahName(int surahNumber) {
    return _surahNames[surahNumber.toString()] ?? 'Surah $surahNumber';
  }

  bool get isLoaded => _verses.isNotEmpty;
}
