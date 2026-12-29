# Google Play data-safety worksheet — draft

This worksheet records observed Quran Lock behavior for the Play Console form. It is not the final declaration. Verify the current Console questions, final app binary, hosting provider, and any SDK or service changes before submission.

| Data or activity | Current app behavior | Destination and purpose | Retention / control |
|---|---|---|---|
| Google Play purchase token and product ID | Sent only when buying or restoring the optional voice unlock. Sent over HTTPS to the verifier. | Quran Lock verifier checks purchase status through the Google Play Developer API. The token is not stored or logged by the verifier code. | The app caches a server-verified token in encrypted local storage for offline entitlement. The cache is removed if Google reports the purchase invalid, or when app data is cleared or the app is uninstalled. Hosting and ingress logs must be configured to avoid retaining tokens or request bodies. |
| Microphone audio | Captured only after the user starts voice practice, for up to 45 seconds. | Transcribed on the device. The app does not send recordings or transcripts to its verifier. | Temporary recording is deleted after normal transcription, cancellation, or failure. Startup cleanup for an interrupted recording is best-effort. |
| Typed answers, recognized transcripts, and practice counters | Processed or stored locally by the app. | No Quran Lock server destination. | Counters can be reset in the app. Local app data is removed by clearing app data or uninstalling. |
| Model-download connection metadata | The user may download the optional model from Hugging Face. | Hugging Face and redirect/content-delivery services may process network data such as the device IP address to provide the download. | Follow each provider’s current privacy and retention terms. The app verifies the model file before use. |
| Purchase and model connection metadata | Network connections are made to Google Play, the configured verifier, and model-download providers. | These services may process connection metadata under their own terms. | Record the final verifier host/provider and its operational-log retention before publishing disclosures. |

The app has no account creation, analytics, advertising SDK, or cloud synchronization. Source and license links open the user's external browser.

Before submission, confirm the Play Console’s current definitions for purchase-related data and its “collected,” “shared,” encryption, deletion, and purpose questions. The final declaration must describe both app behavior and the production hosting/logging configuration. Do not submit this worksheet as the official form.
