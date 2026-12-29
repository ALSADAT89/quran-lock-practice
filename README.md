# Quran Lock

Quran Lock includes a full offline Arabic Qur’an reader and a separate practice feature for a small selection of ayahs. It does not replace Android’s secure lock screen, authenticate a person, or assess Tajweed or religious correctness.

## Release status

This repository is prepared for development and internal QA, not for client or commercial release. Written worldwide permission for the selected Rowwad translation and footnotes has been received, with conditions documented below. The local purchase client and verifier are not connected to a Play Console product or deployed service. The debug APK has not been tested on a physical device and is not a signed release artifact. A privacy policy draft and release checklist are included, but the policy still needs the publisher's monitored contact email and final hosting details. Client release also requires a protected upload key, store disclosures, a configured Play product and HTTPS verifier, and supported-device QA. See `CLIENT_RELEASE_CHECKLIST.md`.

## Full Arabic reader and practice features

The full-reader feature bundles the complete Tanzil Uthmani 1.1 Arabic text: all 114 surahs and 6,236 ayahs. It works offline, lets the reader choose any surah, scroll through its ayahs, and move to the previous or next surah. Its dataset is separate from the practice model and reproduces Tanzil's Arabic text verbatim.

The practice feature remains limited to 30 selected complete ayahs. Only those ayahs have the Rowwad English translation and footnotes, bundled unchanged for offline use. The practice screen displays the required QuranEnc source, translation title, and version beside each English meaning. This does not provide a full English translation. Source and license links appear under **Sources & privacy**.

Typed checking accepts Arabic only. It normalizes selected Arabic marks and estimates ordered word overlap against the displayed ayah. The score is approximate and can be wrong. Text content and typed practice are free to all users. Optional voice practice uses the same approximate matcher after local speech transcription and is offered as a one-time Google Play purchase.

After purchase, the user can download a pinned 36 MB model once. The app checks its size and SHA-256 before installing it in app-private storage. The model then runs on-device without an internet connection. Users can remove it from the practice screen.

## Offline use and privacy

The complete bundled Arabic reader, practice ayahs, English meanings, footnotes, and typed Arabic checking work offline. Voice transcription works offline after a verified purchase and optional model setup. A new purchase or restore requires Google Play and the configured HTTPS verifier. A previously verified purchase is cached in encrypted app storage for offline access. Lato and Crimson Pro font files are bundled, and runtime font fetching is disabled. Opening a source or license link launches the external browser; linked sites apply their own privacy practices. Setting up voice practice downloads the model from Hugging Face and may follow redirects to content-delivery endpoints.

The microphone is requested only when the user starts a voice attempt. Recordings are limited to 45 seconds, processed on-device, and deleted after normal transcription, cancellation, or failure. The app attempts to clear any leftover practice recording at startup; that cleanup is best-effort. Voice recordings and transcripts are not sent to a server. If a user buys or restores voice access, the app sends the Google Play purchase token and product ID over HTTPS to the Quran Lock verifier. The verifier checks the token with Google Play and does not store or log it. Hugging Face and any redirect/content-delivery endpoint may receive connection metadata, such as the device IP address, during model download.

Practice counters are stored in local app preferences and can be reset from **Sources & privacy**. Android app backup is disabled. The app has no account, analytics, or cloud synchronization.

## Content sources and reuse terms

The full Arabic text and the practice-set Arabic text are Tanzil Quran Text, Uthmani version 1.1. They are reproduced verbatim under the [Tanzil text license](https://tanzil.net/docs/text_license), with attribution and a link to [Tanzil](https://tanzil.net/). The license prohibits changing the text. The copyright/terms notice is embedded in `assets/quran/full_quran.json` and documented in `THIRD_PARTY_NOTICES.md`.

The app includes **English Translation - Rowwad Translation Center**, key `english_rwwad`, version 1.0.22, from [QuranEnc](https://quranenc.com/en/home). Written worldwide publisher permission for the selected ayahs was received on 2026-12-13 from IslamHouse.com Team (`admin@islamhouse.com`). The translation and footnotes must remain unchanged and free to every user, including users who do not buy voice practice. Show **“Source: QuranEnc.com”** with the translation title and version beside the content. Use the current version and update the bundle from QuranEnc with every app release. Report errors to the publisher. The reply says no fee or separate license is required and is not a legal opinion on the laws of any country. See the [QuranEnc republication terms](https://quranenc.com/en/home/api/).

## Build and validation

The Android project is configured for Flutter 3.50.3, JDK 21, Android SDK Platform 36, Build Tools 36.0.0, and NDK 28.2.13676358. The Gradle wrapper is pinned to 9.5.0; AGP is 9.3.1 and Kotlin Gradle Plugin is 2.4.20. The app targets Android API 24 or later. The purchase verifier requires Node.js 22 or newer. After installing the SDK components and accepting their license terms, run:

```bash
flutter pub get
python3 tools/sync_practice_content.py --check
python3 tools/sync_full_quran.py --check
flutter analyze
flutter test
flutter build apk --debug
npm ci --prefix backend
npm run check --prefix backend
npm test --prefix backend
npm audit --prefix backend --audit-level=moderate
```

The client fails closed for purchases unless the release build sets the HTTPS verifier base URL with `--dart-define=QURAN_LOCK_PURCHASE_VERIFY_URL=https://your-host`. The client appends `/v1/verify-purchase`. Product ID `voice_practice_unlock` is provisional until created and confirmed in Play Console. The backend requires `PLAY_PRODUCT_ID` when `NODE_ENV=production`; its per-instance throttle does not replace distributed ingress rate limits. Internal voice smoke tests can use `--dart-define=QURAN_LOCK_DEBUG_VOICE_UNLOCK=true` in a debug build; release builds ignore this override.

On 2026-12-17, `flutter analyze`, the QuranEnc/Tanzil source check, backend syntax checks, ten backend tests, `npm audit --audit-level=moderate` (zero vulnerabilities), `git diff --check`, and a fresh debug APK build passed. The APK signature and archive integrity were verified. On 2026-12-20, `flutter analyze`, all ten backend tests, `npm audit` (zero vulnerabilities), `git diff --check`, and the live QuranEnc/Tanzil source check passed again. `flutter test` was rerun, but both test files failed to load because the bundled `flutter_tester` subprocess segfaulted on this ARM64 host; run them on a compatible x86-64 CI runner. The release AAB remains intentionally blocked because no protected upload key is configured. The debug APK has not been installed or tested on a physical device. Flutter also warns that `record_android` applies the Kotlin Gradle Plugin; review this before future Flutter upgrades.

The practice source sync command checks the current QuranEnc version index and compares the selected Arabic ayahs, translations, and footnotes against their sources. The full-reader sync command separately compares all 114 surahs and 6,236 Arabic ayahs with Tanzil Uthmani 1.1. Both checks need internet access; the app itself does not. If QuranEnc publishes a new translation version, update the version constants and `assets/quran/content_sources.json`, then run:

```bash
python3 tools/sync_practice_content.py --write
```

Release signing never falls back to the debug key. Generate the upload key on a trusted computer where you can securely back it up; do not create or send the private key in chat. From the project root, run:

```bash
cd android
umask 077
keytool -genkeypair -v \
  -keystore upload-keystore.jks \
  -storetype JKS \
  -alias quran-lock-upload \
  -keyalg RSA -keysize 2048 -validity 10000
cd ..
cp android/key.properties.example android/key.properties
chmod 600 android/key.properties android/upload-keystore.jks
git check-ignore -v android/key.properties android/upload-keystore.jks
```

`keytool` prompts for passwords and certificate details in the local terminal. Enter the same alias and actual passwords in the ignored `android/key.properties` file; its `storeFile=../upload-keystore.jks` path is relative to `android/app`. Use strong unique passwords, store them in a password manager, and keep an encrypted backup of the keystore outside the repository. Before staging anything, confirm `git check-ignore` reports both files as ignored. If either appears in `git status`, stop and fix the ignore rules; never commit or email the keystore or passwords. Opt into Google Play App Signing when publishing and use this key only as the upload key.

The release task fails closed when the key or configuration is missing. Build a client AAB only after the production verifier URL is configured: `flutter build appbundle --release --dart-define=QURAN_LOCK_PURCHASE_VERIFY_URL=https://<production-host>`. Confirm all content terms, dependency notices, store requirements, and the completed, publicly hosted privacy policy before release.

## Speech model and dependencies

The optional speech model is `Abdou/quran-asr-small`, revision `89fa27a5f643fe6c565725f7869a7312337d9e3c`, under the MIT license. Its license is included at `assets/asr/quran-asr-small/LICENSE`. The matching token vocabulary is bundled from the same revision. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for content and model attribution.

## Project structure

```text
lib/
  main.dart
  models/verse.dart          # permitted 30-ayah translation/practice model
  models/quran_surah.dart    # full Arabic reader model
  screens/home_screen.dart
  screens/practice_screen.dart
  screens/quran_reader_screen.dart
  services/purchase_service.dart
  services/quran_service.dart
  services/recitation_matcher.dart
  services/settings_service.dart
  services/speech_service.dart
  widgets/source_privacy_sheet.dart
  backend/                    # local, un-deployed Google Play purchase verifier
assets/
  quran/                 # full Arabic Tanzil text, 30 practice ayahs, source metadata
  asr/quran-asr-small/   # pinned token vocabulary and model license
  fonts/                 # bundled Lato and Crimson Pro files and OFL licenses
  branding/              # generated app icon master and Play listing icon
android/                 # Android and Gradle project
test/                     # matcher and bundled-content tests
tools/                    # reproducible Tanzil and QuranEnc source sync/check scripts
PRIVACY_POLICY_DRAFT.md      # factual draft; requires contact and host details
PLAY_DATA_SAFETY_DRAFT.md    # worksheet for the Play Console declarations
CLIENT_RELEASE_CHECKLIST.md  # remaining Play Console and QA gates
```
