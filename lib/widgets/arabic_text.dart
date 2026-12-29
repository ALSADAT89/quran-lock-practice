// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

class ArabicVerseText extends StatelessWidget {
  final String arabic;
  final double fontSize;
  final TextAlign textAlign;

  const ArabicVerseText({
    super.key,
    required this.arabic,
    this.fontSize = 34,
    this.textAlign = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      arabic,
      textAlign: textAlign,
      textDirection: TextDirection.rtl,
      style: AppTheme.arabicFallback(fontSize: fontSize),
    );
  }
}

class GoldDivider extends StatelessWidget {
  const GoldDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, AppTheme.goldAccent],
              ),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppTheme.goldAccent,
            shape: BoxShape.circle,
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.goldAccent, Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
