# Quran Lock privacy policy — draft for completion

**Draft date:** 17 December 2026
**Publisher:** TekSolve Uganda
**Status:** Do not publish until the contact email and production verifier hosting details are filled in and the final app build is checked against this text.

## Who operates Quran Lock

Quran Lock is operated by TekSolve Uganda. For privacy questions or data requests, contact **[add the publisher’s monitored privacy email before publication]**.

## Information processed on your device

The app stores practice counters and settings in local app preferences. They are not synchronized to a cloud account. You can reset the practice counters in the app. Android app backup is disabled.

Typed Arabic answers are checked on the device against the selected ayah. The app does not send typed answers to a server.

If you choose voice practice, Android asks for microphone access. The app records a practice attempt for up to 45 seconds and transcribes it on the device. It does not send recordings or transcripts to Quran Lock’s verifier. The app deletes the recording after normal transcription, cancellation, or failure. Cleanup of an interrupted recording at the next startup is best-effort.

Voice practice downloads an optional speech-recognition model from Hugging Face when you choose to set it up. The app verifies the downloaded file before use and stores it in app-private storage. Hugging Face and any content-delivery service used for redirects may receive connection information such as your IP address.

## One-time voice-practice purchase

Google Play processes the purchase. To verify a purchase or restore access, the app sends the Google Play purchase token and product ID over HTTPS to the Quran Lock verification service. The service checks the token with Google Play. The verifier code does not store or log purchase tokens. The production host and ingress must also be configured to avoid retaining request bodies or tokens before release.

After a successful server verification, the app stores the verified token in encrypted app storage so previously verified voice access can work offline. The app removes the cached token if Google later reports that the purchase is invalid. Clearing app data or uninstalling the app removes local app data. Google Play handles payment details under its own terms and privacy policy.

## Information not collected by Quran Lock

The app has no Quran Lock account, analytics, advertising SDK, or cloud synchronization. It does not send microphone recordings, transcripts, typed answers, or practice counters to Quran Lock servers.

Opening a source or license link launches your external browser. The linked website handles information under its own privacy policy.

## Retention and deletion

Practice counters and settings remain on the device until you reset them, clear app data, or uninstall the app. Verified purchase tokens remain in encrypted app storage until removed by the app, cleared with app data, or removed by uninstalling.

The verifier code handles purchase tokens for the live verification request and does not persist them. The production service provider may process connection and operational metadata. Its location, access controls, and retention settings must be recorded here after hosting is selected and before the policy is published.

## Security

The app uses HTTPS for purchase verification and encrypted app storage for the offline entitlement token. No online service can be described as secure in every circumstance. Before release, the operator will configure the verifier’s production identity, HTTPS ingress, access controls, rate limits, and logging safeguards.

## Children and worldwide availability

Quran Lock is intended as a practice aid. Its age rating and any child-specific privacy terms must match the final Google Play listing and applicable law in each distribution country. The app is not yet released worldwide.

## Changes to this policy

The publisher will update this policy when app features or data handling change. The current policy version and effective date must be added before publication.

## Contact

Privacy contact: **[add a monitored TekSolve Uganda privacy email before publication]**
