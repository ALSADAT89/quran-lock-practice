# Quran Lock client release checklist

**Current disposition:** Not ready for client release. The repository contains local QA work and preparation documents only. A full offline Arabic reader has been added, but the Flutter test runner crashes on this ARM64 host and the reader has not been tested on a physical device. No public release, Play product, hosted verifier, or release key has been completed.

## Completed locally

- [x] Preserve the 30 complete Arabic ayahs, Rowwad translations, and footnotes for free typed practice and offline use.
- [x] Add an offline Arabic reader with 114 surahs and 6,236 Tanzil Uthmani ayahs; verify the bundled text against the official source and retain the required copyright notice and attribution.
- [x] Record worldwide written publisher permission for Rowwad `english_rwwad` v1.0.22. Keep the selected translation and footnotes unchanged and free. Display “Source: QuranEnc.com” with title and version. Update each app release and report errors.
- [x] Run live QuranEnc/Tanzil synchronization checks; they verify the exact selected practice content/current translation version and all 114 full-reader surahs/6,236 ayahs.
- [x] Implement local one-time voice unlock flow with server-side purchase verification, restore, and encrypted offline entitlement cache.
- [x] Prepare a draft privacy policy and the Android signing configuration template.
- [x] Generate Android launcher icons and a 512 × 512 Play listing icon.
- [x] Add a local verifier throttle and Dockerfile. No service has been deployed.

## Required before a client release

### Publisher details and privacy policy

- [ ] Provide a monitored privacy/support email owned by TekSolve Uganda.
- [ ] Select a public HTTPS location for the privacy policy and publish the completed policy there.
- [ ] Confirm the final hosting provider, service region, log retention, access controls, and data-request process; update the privacy policy with those facts.
- [ ] Complete the current Google Play Data safety, privacy, microphone, age-rating, and target-audience declarations using the final build and backend behavior.
- [ ] Prepare the store listing and support contact details for the countries where the app will be distributed.
- [ ] Prepare localized store text and any required listing graphics/screenshots from tested app screens.

### Google Play billing and verifier

- [ ] Create and activate a one-time non-consumable product in Play Console. Confirm whether `voice_practice_unlock` is the final product ID and set the price for all intended markets.
- [ ] Enable Google Play Developer API access and grant a dedicated production runtime identity only the access needed for purchase verification.
- [ ] Choose and configure production HTTPS hosting. Set `PLAY_PRODUCT_ID`, `PLAY_PACKAGE_NAME=com.quranlock.app`, `NODE_ENV=production`, and platform `PORT`.
- [ ] Configure the trusted proxy-hop count only after confirming the exact ingress path. Add distributed ingress rate limits, abuse controls, monitoring, and log redaction for tokens and request bodies.
- [ ] Verify that `/healthz` is reachable only as intended and `/v1/verify-purchase` is HTTPS-only.
- [ ] Build the client with `--dart-define=QURAN_LOCK_PURCHASE_VERIFY_URL=https://<production-host>` (base URL only; the app adds `/v1/verify-purchase`).

### Signing and build

- [ ] Generate and protect an upload keystore outside this repository. Do not send the key or passwords in chat or commit them.
- [ ] Copy `android/key.properties.example` to ignored `android/key.properties`, then enter the protected key path and passwords in a secure local environment.
- [ ] Decide final app version and monotonically increasing version code.
- [ ] Run `flutter pub get`, `flutter analyze`, `flutter test` on a compatible runner, `python3 tools/sync_practice_content.py --check`, `python3 tools/sync_full_quran.py --check`, backend checks/tests/audit, `flutter pub licenses`, and `flutter build appbundle --release` with the production verifier URL.
- [ ] Confirm the AAB signature and verify its Play Console upload acceptance. Keep the upload key and Play App Signing recovery details safely backed up.

### Device and Play testing

- [ ] Run the app on supported physical Android devices and screen sizes.
- [ ] Confirm offline install/start, reader access without connectivity, all 114-surah navigation and first/last ayah boundaries, and displayed Tanzil attribution.
- [ ] Confirm the 30 practice ayahs, English attribution/footnotes, typed practice, and counters without connectivity; verify the full reader does not imply a full English translation.
- [ ] Test purchase success, pending, cancellation, failure, restore, duplicate updates, revoked/refunded purchase, slow service, verifier outage, and app restart.
- [ ] Verify that a previously verified buyer can practice offline; a new unverified purchase stays locked offline.
- [ ] Test microphone denial, permanent denial, hold/release, 45-second recording cap, transcript UI, cleanup, model download checksum, model deletion, and offline voice use after setup.
- [ ] Complete an internal Play testing track with license testers and collect evidence before expanding rollout.
- [ ] Run Flutter tests in a compatible CI runner; the current sandbox test runner is x86-64 on an ARM64 host and segfaults.
- [ ] Review dependency notices, store declarations, crash-free behavior, and accessibility before release.

## Do not do yet

- Do not distribute the debug APK to clients.
- Do not publish a Play listing or production release until every required gate above is complete.
- Do not push the current project to `alsadat89.github`; the client-readiness condition has not been met.
