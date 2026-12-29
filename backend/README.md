# Quran Lock purchase verifier

Small Node.js service for server-side Google Play verification of the one-time, non-consumable `voice_practice_unlock` product for `com.quranlock.app`.

## Local setup

Requirements: Node.js 22 or newer and npm. The locked Google Play API dependencies require Node 22.

```sh
npm ci
npm run check
npm test
npm start
```

The local service listens on `127.0.0.1:8080` by default. Set `PORT` or `HOST` to override. `GET /healthz` returns a minimal readiness response. Local development defaults to package `com.quranlock.app` and provisional product `voice_practice_unlock`; production refuses to start unless `PLAY_PRODUCT_ID` is explicitly set.

A local call to Google Play requires Application Default Credentials authorized to access the app in Google Play Console. For example, `gcloud auth application-default login` can establish local user ADC. The service requests scope `https://www.googleapis.com/auth/androidpublisher` and calls Google Play Developer API v3 `purchases.productsv2.getproductpurchasev2`. Do not put service-account key files or other credentials in this directory or source control. Prefer a managed runtime identity; use `GOOGLE_APPLICATION_CREDENTIALS` only for a securely managed file when ADC cannot use an attached identity.

Example local request (use a real token only in a secure local environment):

```sh
curl -X POST http://127.0.0.1:8080/v1/verify-purchase \
  -H 'Content-Type: application/json' \
  -d '{"productId":"voice_practice_unlock","purchaseToken":"TOKEN"}'
```

The route expects `{ "productId": string, "purchaseToken": string }`. It returns `{ "verified": true, "productId": "voice_practice_unlock" }` only when Google reports `PURCHASED` and exactly one returned product line item matches the configured product ID. Invalid input, pending/cancelled/unknown states, wrong products, and API errors fail closed. Responses never include upstream details or the submitted token, and purchase responses use `Cache-Control: no-store`.

## Container and production configuration

The included `Dockerfile` is a deployment image recipe only; no image has been built, uploaded, or deployed. It runs as the unprivileged `node` user, binds to `0.0.0.0`, and expects an HTTPS-enforcing platform ingress. Required production settings:

- `NODE_ENV=production`
- `PLAY_PRODUCT_ID` set to the exact product ID created in Play Console
- `PLAY_PACKAGE_NAME=com.quranlock.app` (or the verified production package)
- `PORT` provided by the hosting platform
- A runtime identity with least-privilege Play Developer API access
- If behind a known proxy chain, `TRUST_PROXY_HOPS` set to the exact number of trusted proxy hops; otherwise leave it unset

The service applies a small in-memory per-instance throttle (`VERIFY_MAX_REQUESTS_PER_MINUTE`, default 60) and bounds JSON bodies to 8 KB. This is only a local guardrail: before client traffic, configure a distributed rate limit and abuse controls at the HTTPS ingress/API gateway, verify proxy trust settings, and review platform log retention/redaction. Never record request bodies, headers containing secrets, or purchase tokens. Use least-privilege runtime identity, monitor provider quotas and errors, and restrict access where feasible.

The verifier does not persist purchase tokens or credentials. It does not acknowledge purchases; the Flutter client calls `completePurchase` only after verification. No Play Console product, service identity, hosting, HTTPS endpoint, distributed rate limit, or production client URL has been configured. The local backend remains a scaffold until these are completed and tested against Google Play internal testing.
