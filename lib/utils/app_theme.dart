// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Shared visual tokens for the Quran Lock recitation-practice app.
class AppTheme {
  AppTheme._();

  static const Color deepNight = Color(0xFF080D18);
  static const Color navyDeep = Color(0xFF101A2B);
  static const Color midnightBlue = Color(0xFF17263D);
  static const Color background = deepNight;
  static const Color surface = Color(0xFF111C2D);
  static const Color surfaceElevated = Color(0xFF1A2940);

  static const Color goldAccent = Color(0xFFD6B465);
  static const Color gold = goldAccent;
  static const Color goldLight = Color(0xFFF0D99A);
  static const Color goldFaint = Color(0x33D6B465);
  static const Color emeraldAccent = Color(0xFF55C49A);
  static const Color emerald = emeraldAccent;
  static const Color emeraldDark = Color(0xFF1D6C55);
  static const Color successGreen = Color(0xFF74D6A6);
  static const Color error = Color(0xFFE88484);
  static const Color textPrimary = Color(0xFFF5F2EA);
  static const Color textSecondary = Color(0xFFC7CCD5);
  static const Color textMuted = Color(0xFF8993A4);

  static const LinearGradient goldGradient = LinearGradient(
    colors: [goldAccent, goldLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get theme {
    final scheme = ColorScheme.fromSeed(
      seedColor: goldAccent,
      brightness: Brightness.dark,
      surface: surface,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: deepNight,
      dividerColor: goldFaint,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: goldLight,
        selectionColor: Color(0x667A6334),
        selectionHandleColor: goldAccent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: const TextStyle(color: textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: goldFaint),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: goldFaint),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: goldAccent, width: 1.5),
        ),
      ),
    );
  }

  static TextStyle arabicFallback({double fontSize = 34}) => TextStyle(
        fontFamilyFallback: const ['Noto Naskh Arabic', 'Noto Sans Arabic'],
        fontSize: fontSize,
        height: 1.9,
        color: textPrimary,
        fontWeight: FontWeight.w500,
      );
}
