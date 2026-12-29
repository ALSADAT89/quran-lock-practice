class RecitationMatcher {
  static final RecitationMatcher _instance = RecitationMatcher._internal();
  factory RecitationMatcher() => _instance;
  RecitationMatcher._internal();

  /// Normalize Arabic writing variations commonly emitted by keyboards and ASR.
  String normalize(String text) {
    var result = text;
    result = result.replaceAll(
      RegExp(
        r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF\u0640]',
      ),
      '',
    );
    result = result.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
    result = result.replaceAll(RegExp(r'[ىئ]'), 'ي');
    result = result.replaceAll('ة', 'ه');
    result = result.replaceAll('ؤ', 'و');
    result = result.replaceAll(RegExp(r'[،؟۔.,?!؛:]'), ' ');
    result = result.replaceAll(
      RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069]'),
      '',
    );
    return result.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  MatchResult checkMatch(String spoken, String targetArabic) {
    if (spoken.trim().isEmpty) {
      return const MatchResult(
        isMatch: false,
        accuracy: 0,
        feedback: 'No words to check',
      );
    }

    final spokenWords =
        normalize(spoken).split(' ').where((word) => word.isNotEmpty).toList();
    final targetWords = normalize(targetArabic)
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toList();

    if (targetWords.isEmpty) {
      return const MatchResult(
        isMatch: false,
        accuracy: 0,
        feedback: 'Empty target',
      );
    }
    if (spokenWords.isEmpty) {
      return const MatchResult(
        isMatch: false,
        accuracy: 0,
        feedback: 'No Arabic words recognized',
      );
    }

    final errors = _wordEditDistance(spokenWords, targetWords);
    final denominator = max(spokenWords.length, targetWords.length);
    final accuracy = (1 - errors / denominator).clamp(0.0, 1.0).toDouble();
    final isMatch = accuracy >= 0.85;
    final feedback = isMatch
        ? 'Good word match. Please review the recitation yourself.'
        : accuracy >= 0.4
            ? 'Some words differ. Try again or review the transcript.'
            : 'Keep practicing and try again.';

    return MatchResult(
      isMatch: isMatch,
      accuracy: accuracy,
      feedback: feedback,
    );
  }

  int _wordEditDistance(List<String> spoken, List<String> target) {
    var previous = List<int>.generate(target.length + 1, (i) => i);
    for (var i = 1; i <= spoken.length; i++) {
      final current = List<int>.filled(target.length + 1, 0);
      current[0] = i;
      for (var j = 1; j <= target.length; j++) {
        final substitution = spoken[i - 1] == target[j - 1] ? 0 : 1;
        current[j] = min(
          min(current[j - 1] + 1, previous[j] + 1),
          previous[j - 1] + substitution,
        );
      }
      previous = current;
    }
    return previous[target.length];
  }

  int min(int a, int b) => a < b ? a : b;
  int max(int a, int b) => a > b ? a : b;
}

class MatchResult {
  final bool isMatch;
  final double accuracy;
  final String feedback;

  const MatchResult({
    required this.isMatch,
    required this.accuracy,
    required this.feedback,
  });
}
