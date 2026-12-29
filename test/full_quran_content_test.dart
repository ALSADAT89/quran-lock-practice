import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled full reader contains complete attributed Tanzil text',
      () async {
    final raw = await rootBundle.loadString('assets/quran/full_quran.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final surahs = data['surahs'] as List<dynamic>;

    expect(data['source'], 'Tanzil Project');
    expect(data['text_version'], '1.1');
    expect(data['source_url'], 'https://tanzil.net/');
    expect(data['license_url'], 'https://tanzil.net/docs/text_license');
    expect(data['copyright_notice'],
        contains('Copyright (C) 2007-2021 Tanzil Project'));
    expect(data['copyright_notice'], contains('CHANGING IT IS NOT ALLOWED'));
    expect(surahs, hasLength(114));

    var ayahCount = 0;
    for (var surahIndex = 0; surahIndex < surahs.length; surahIndex++) {
      final surah = surahs[surahIndex] as Map<String, dynamic>;
      expect(surah['number'], surahIndex + 1);
      expect((surah['name_arabic'] as String).trim(), isNotEmpty);
      final ayahs = surah['ayahs'] as List<dynamic>;
      expect(ayahs, isNotEmpty);
      for (var ayahIndex = 0; ayahIndex < ayahs.length; ayahIndex++) {
        final ayah = ayahs[ayahIndex] as Map<String, dynamic>;
        expect(ayah['number'], ayahIndex + 1);
        expect((ayah['text'] as String).trim(), isNotEmpty);
        ayahCount++;
      }
    }
    expect(ayahCount, 6236);
    expect(surahs.first['name_arabic'], 'الفاتحة');
    expect((surahs.first['ayahs'] as List).first['text'],
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ');
    expect(surahs.last['name_arabic'], 'الناس');
    expect((surahs.last['ayahs'] as List).last['text'],
        'مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ');
  });
}
