import 'package:shared_preferences/shared_preferences.dart';

/// Local preferences and counters for verse practice.
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _versesDisplayedKey = 'verses_recited';
  static const _attemptsKey = 'recitation_attempts';
  static const _successfulMatchesKey = 'successful_practices';
  static const _legacySuccessfulMatchesKey = 'successful_unlocks';

  Future<int> get versesDisplayed async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_versesDisplayedKey) ?? 0;
  }

  Future<int> get recitationAttempts async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_attemptsKey) ?? 0;
  }

  Future<int> get successfulMatches async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_successfulMatchesKey);
    if (current != null) return current;
    final legacy = prefs.getInt(_legacySuccessfulMatchesKey) ?? 0;
    if (legacy > 0) await prefs.setInt(_successfulMatchesKey, legacy);
    return legacy;
  }

  Future<void> recordVerseDisplayed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _versesDisplayedKey,
      (prefs.getInt(_versesDisplayedKey) ?? 0) + 1,
    );
  }

  Future<void> recordRecitationAttempt({required bool matched}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_attemptsKey, (prefs.getInt(_attemptsKey) ?? 0) + 1);
    if (matched) {
      await prefs.setInt(
        _successfulMatchesKey,
        (prefs.getInt(_successfulMatchesKey) ??
                prefs.getInt(_legacySuccessfulMatchesKey) ??
                0) +
            1,
      );
    }
  }

  Future<void> resetPracticeStats() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_versesDisplayedKey);
    await prefs.remove(_attemptsKey);
    await prefs.remove(_successfulMatchesKey);
    await prefs.remove(_legacySuccessfulMatchesKey);
  }
}
