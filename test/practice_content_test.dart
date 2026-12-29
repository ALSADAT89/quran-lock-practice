import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled practice content has a stable, attributed schema', () async {
    final versesJson = await rootBundle.loadString('assets/quran/verses.json');
    final sourcesJson = await rootBundle.loadString(
      'assets/quran/content_sources.json',
    );
    final verses = jsonDecode(versesJson) as List<dynamic>;
    final sources = jsonDecode(sourcesJson) as Map<String, dynamic>;

    expect(verses, hasLength(30));
    final ids = <int>{};
    final references = <String>{};
    for (final entry in verses) {
      final verse = entry as Map<String, dynamic>;
      expect(
        verse.keys.toSet(),
        equals({'id', 'surah', 'ayah', 'arabic', 'translation', 'footnotes'}),
      );
      expect(verse['id'], isA<int>());
      expect(verse['surah'], isA<int>());
      expect(verse['ayah'], isA<int>());
      expect(verse['arabic'], isA<String>());
      expect(verse['arabic'], matches(RegExp(r'[\u0600-\u06FF]')));
      expect((verse['arabic'] as String).trim(), isNotEmpty);
      expect((verse['translation'] as String).trim(), isNotEmpty);
      expect(verse['footnotes'], isA<String>());
      ids.add(verse['id'] as int);
      references.add('${verse['surah']}:${verse['ayah']}');
    }
    expect(ids, equals(List<int>.generate(30, (index) => index + 1).toSet()));
    expect(references, hasLength(30));

    final arabic = sources['arabic'] as Map<String, dynamic>;
    expect(arabic['publisher'], 'Tanzil Project');
    expect(arabic['text_version'], '1.1');
    expect(arabic['license'], 'Creative Commons Attribution 3.0');
    expect(arabic['required_link'], 'https://tanzil.net/');

    final translation = sources['english_translation'] as Map<String, dynamic>;
    expect(translation['publisher'], 'Rowwad Translation Center');
    expect(translation['source'], 'QuranEnc.com');
    expect(translation['translation_key'], 'english_rwwad');
    expect(translation['version'], '1.0.22');
    expect(translation['written_permission']['status'], 'granted');
  });
}
