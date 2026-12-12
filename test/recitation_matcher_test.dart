import 'package:flutter_test/flutter_test.dart';
import 'package:quran_lock/services/recitation_matcher.dart';

void main() {
  final matcher = RecitationMatcher();

  group('RecitationMatcher', () {
    test('matches Arabic despite diacritics and normalized alef variants', () {
      final result = matcher.checkMatch(
        'قُلْ هُوَ اللَّهُ أَحَدٌ',
        'قل هو الله احد',
        'Qul huwa Allahu ahad',
      );

      expect(result.isMatch, isTrue);
      expect(result.accuracy, 1);
    });

    test(
      'does not let repeated copies of one word satisfy the whole verse',
      () {
        final result = matcher.checkMatch(
          'الله الله الله الله',
          'قل هو الله احد',
          'Qul huwa Allahu ahad',
        );

        expect(result.isMatch, isFalse);
        expect(result.accuracy, lessThan(0.70));
      },
    );

    test('rejects target words recited in the wrong order', () {
      final result = matcher.checkMatch(
        'احد الله هو قل',
        'قل هو الله احد',
        'Qul huwa Allahu ahad',
      );

      expect(result.isMatch, isFalse);
      expect(result.accuracy, lessThan(0.75));
    });

    test('penalizes inserted unrelated words', () {
      final result = matcher.checkMatch(
        'قل ثم هو الله احد',
        'قل هو الله احد',
        'Qul huwa Allahu ahad',
      );

      expect(result.isMatch, isFalse);
      expect(result.accuracy, lessThan(0.85));
    });

    test('normalizes Quranic marks and accepts the exact ordered verse', () {
      final result = matcher.checkMatch(
        'قُلۡ هُوَ ٱللَّهُ أَحَدٌ',
        'قل هو الله احد',
        'Qul huwa Allahu ahad',
      );

      expect(result.isMatch, isTrue);
      expect(result.accuracy, 1);
    });

    test('matches a written transliteration', () {
      final result = matcher.checkMatch(
        'Qul huwa Allahu ahad',
        'قل هو الله احد',
        'Qul huwa Allahu ahad',
      );

      expect(result.isMatch, isTrue);
    });

    test('penalizes inserted words in written transliteration', () {
      final result = matcher.checkMatch(
        'Qul then huwa Allahu ahad',
        'قل هو الله احد',
        'Qul huwa Allahu ahad',
      );

      expect(result.isMatch, isFalse);
      expect(result.accuracy, lessThan(0.85));
    });

    test('rejects empty input', () {
      final result = matcher.checkMatch(
        '',
        'قل هو الله احد',
        'Qul huwa Allahu ahad',
      );

      expect(result.isMatch, isFalse);
      expect(result.accuracy, 0);
    });
  });
}
