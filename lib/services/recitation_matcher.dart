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

  MatchResult checkMatch(
    String spoken,
    String targetArabic,
    String targetTransliteration,
  ) {
    if (spoken.trim().isEmpty) {
      return const MatchResult(
        isMatch: false,
        accuracy: 0,
        feedback: 'No words to check',
      );
    }

    final arabicResult = _matchArabic(spoken, targetArabic);
    if (arabicResult.isMatch) return arabicResult;

    final transResult = _matchTransliteration(
      spoken.toLowerCase(),
      targetTransliteration.toLowerCase(),
    );
    if (transResult.isMatch) return transResult;

    return arabicResult.accuracy >= transResult.accuracy
        ? arabicResult
        : transResult;
  }

  MatchResult _matchArabic(String spoken, String target) {
    final spokenWords = normalize(spoken)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    final targetWords = normalize(target)
        .split(' ')
        .where((w) => w.isNotEmpty)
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

  MatchResult _matchTransliteration(String spoken, String target) {
    final spokenClean = spoken.replaceAll(RegExp(r'[^a-z\s]'), ' ').trim();
    final targetClean = target.replaceAll(RegExp(r'[^a-z\s]'), ' ').trim();
    final spokenWords = spokenClean
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final targetWords = targetClean
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (targetWords.isEmpty || spokenWords.isEmpty) {
      return const MatchResult(isMatch: false, accuracy: 0, feedback: '');
    }

    final rows = spokenWords.length + 1;
    final columns = targetWords.length + 1;
    final scores = List.generate(rows, (_) => List<double>.filled(columns, 0));
    for (var i = 1; i < rows; i++) {
      for (var j = 1; j < columns; j++) {
        final similarity = _similarity(spokenWords[i - 1], targetWords[j - 1]);
        final matched = similarity >= 0.78
            ? scores[i - 1][j - 1] + 1
            : scores[i - 1][j - 1];
        scores[i][j] = _maxDouble(
          _maxDouble(scores[i - 1][j], scores[i][j - 1]),
          matched,
        );
      }
    }

    final denominator = max(spokenWords.length, targetWords.length);
    final accuracy = (scores.last.last / denominator)
        .clamp(0.0, 1.0)
        .toDouble();
    return MatchResult(
      isMatch: accuracy >= 0.85,
      accuracy: accuracy,
      feedback: accuracy >= 0.85
          ? 'Good written transliteration match.'
          : 'Try again.',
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

  double _similarity(String a, String b) {
    if (a == b) return 1;
    if (a.isEmpty || b.isEmpty) return 0;
    final previous = List<int>.generate(b.length + 1, (index) => index);
    for (var i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0);
      current[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final substitutionCost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1)
            ? 0
            : 1;
        current[j] = min(
          min(current[j - 1] + 1, previous[j] + 1),
          previous[j - 1] + substitutionCost,
        );
      }
      previous.setAll(0, current);
    }
    return 1 - previous[b.length] / max(a.length, b.length);
  }

  double _maxDouble(double a, double b) => a > b ? a : b;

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
