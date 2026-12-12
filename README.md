# Quran Lock — Qur'an recitation practice

Quran Lock is an Android verse-practice app. It displays a small bundled set of Qur'anic excerpts and lets a person compare a typed answer or an optional on-device speech transcript with the verse on screen. It is **not** an Android lock-screen replacement, authentication method, or Tajweed-grading system.

## What works

- Bundled Arabic passages, transliteration, English translation, surah/ayah labels, and local passage selection. Known partial ayah excerpts are marked as excerpts in the practice screen.
- Written-answer checking for Arabic or transliteration, with normalization and ordered word-level matching.
- Optional Arabic Qur'an-recitation transcription on the device using the `quran-asr-small` Conformer-CTC ONNX model through sherpa-onnx.
- A one-time, user-initiated model download (36,081,762 bytes, about 36 MB) with streaming-to-disk and SHA-256 verification. After setup, transcription works without an internet connection. The model can be removed from the practice screen to reclaim storage.
- Microphone permission requested only when the person starts a voice attempt. Recordings are limited to 45 seconds, held temporarily on the device, and deleted after transcription, cancellation, or failure. Recognized text is shown so it can be reviewed.
- Local practice counters stored in Android app preferences; there is no app account, analytics, or cloud transcription service.

The app attempts to prevent unrelated font downloads at runtime. The only intentional network request is the model download when the person chooses “Set up voice model.”

## First use

1. Install and open the app on an Android phone.
2. Choose **Start Verse Practice**.
3. To use voice checks, choose **Set up voice model** while online. The app downloads the pinned int8 model, verifies its size and SHA-256 checksum, and stores it in app-private support storage.
4. Allow microphone access when Android asks. Press and hold the microphone while reciting, then release it to transcribe. Alternatively, use **Check written recitation**; written checking does not request microphone access.
5. Review the transcript and displayed word-match score. Use the score as practice feedback only, not as a measure of recitation quality.

## Important accuracy and content limits

The model's publisher reports 4.49% word error rate and 2.17% character error rate on a 600-clip Qur'anic-recitation benchmark. These are publisher-reported results; Hugging Face labels the scores self-reported/unverified. Results vary with phone microphones, room noise, reciter, pace, pronunciation, and riwayah. The app's matching threshold is a simple heuristic, not a calibrated confidence measure. Recognition or matching can be wrong. It does not assess Tajweed rules, makharij, rhythm, or religious correctness; recite with a qualified teacher when accuracy matters.

This archive contains 30 selected passage records and 15 surah names, **not the complete Qur'an**. At least three passages contain only part of their labeled ayah; the app labels these known excerpts. The uploaded source did not identify the provenance or license/attribution terms for the bundled Arabic, transliterations, English translations, or surah-name data. The dataset has not been independently verified as a publication-ready content edition. Before distributing the app publicly, verify every record against a trusted mushaf, document each source and translation, and comply with their attribution/licensing terms.

## Android security boundary

Android controls the secure device lock. This app intentionally does not request overlay, keyguard-disabling, boot-receiver, or background-microphone privileges and does not attempt to replace the system PIN, password, pattern, or biometrics. Recitation can never authenticate to or unlock Android. Voice capture is started from the foreground practice screen after a deliberate user action; Android may stop microphone use when the app leaves the foreground.

## Build and test

Requirements: Flutter 3.27 or later (Dart 3.6 or later), JDK 17, Android SDK/toolchain, and an Android device or emulator running Android 7.0 / API 24 or later.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Build a local debug APK with:

```bash
flutter build apk --debug
```

The Android Gradle wrapper and project scaffolding are included. Release signing is deliberately not configured with a debug key; before publishing, create and protect your own release/upload key and configure signing in your build environment. A release build also needs the bundled Qur'an content provenance/verification work above before public distribution.

## Model, dependencies, and license notices

The speech model is `Abdou/quran-asr-small` (MIT), pinned to repository revision `89fa27a5f643fe6c565725f7869a7312337d9e3c`. The model's MIT license is in `assets/asr/quran-asr-small/LICENSE`; the tiny vocabulary file is bundled at the same pinned revision. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for attribution and sources. The app uses sherpa-onnx Flutter bindings (Apache-2.0) for local inference.

## Project structure

```text
lib/
  main.dart
  models/verse.dart
  screens/home_screen.dart
  screens/practice_screen.dart
  services/quran_service.dart
  services/recitation_matcher.dart
  services/settings_service.dart
  services/speech_service.dart
assets/
  quran/                 # selected practice excerpts (not a full mushaf)
  asr/quran-asr-small/   # pinned token vocabulary and model license
android/                 # Flutter Android/Gradle scaffolding
test/                    # matcher tests
```
