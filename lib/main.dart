import 'dart:async';

// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';

import 'services/quran_service.dart';
import 'services/purchase_service.dart';
import 'services/speech_service.dart';
import 'utils/app_theme.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(PurchaseService().initialize());
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['Crimson Pro'],
      await rootBundle.loadString('assets/fonts/OFL-CrimsonPro.txt'),
    );
    yield LicenseEntryWithLineBreaks(
      ['Lato'],
      await rootBundle.loadString('assets/fonts/OFL-Lato.txt'),
    );
  });

  // Lock to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI to transparent/dark
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.deepNight,
    ),
  );

  // Pre-load Quran data
  await QuranService().initialize();
  await SpeechService().cleanupStaleRecordings();

  runApp(const QuranLockApp());
}

class QuranLockApp extends StatelessWidget {
  const QuranLockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quran Lock',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const HomeScreen(),
    );
  }
}
