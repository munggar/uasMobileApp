# UAS Arizal API Security Report

Tanggal audit: 18 Desember 2026

## Credential findings

- The ignored local `api_keys.local.json` currently contains configured Football-Data.org and API-Football values. Values were not displayed or copied into this report.
- The Football-Data.org value matches text in the Git history at `b5344dc:docs/LOCAL_API_KEY_SETUP.md`. Treat it as exposed and rotate it.
- The current API-Football value was not found in the checked Git history. Older launcher behavior forwarded all local defines to Flutter, so rotate it too before public release unless provider records confirm it was already rotated.
- Current tracked source and documentation examples contain no provider credential values.

## Client build protection

- `FootballApi` no longer reads provider keys from Dart defines. Runtime provider access uses Firebase callables.
- `run_touchline_web.ps1` creates a temporary define file with only `TOUCHLINE_FIREBASE_*` client configuration. It omits both provider keys even if they remain in the ignored local file.
- `api_keys.example.json` contains only Firebase client configuration fields.
- Firebase Web API keys and app IDs are public client identifiers; provider API credentials are not.

## Backend design and deployment

- `footballDataProxy` validates provider routes/query parameters, requires Firebase Auth, and limits global Football-Data.org traffic to 9 requests per minute.
- Match statistics use the Cloudflare Worker proxy with server-side API-Football and SportMonks secrets, Firebase ID-token verification, fixture identity validation, a per-IP request cap, and edge caching. Worker deployment/runtime remains pending Cloudflare account authentication.
- Firebase Functions and Secret Manager deployment are **NOT VERIFIED**. Firebase project setup records the Spark plan; the configured provider keys have not been verified as backend secrets.
- Rotate exposed credentials, set each secret through the Firebase CLI prompt, and only then deploy the callable backend under an authorized billing plan.
