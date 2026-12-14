# Keamanan

## Token Football-Data.org

- API key Football-Data.org adalah kredensial layanan, bukan rahasia yang dapat disimpan aman di Flutter. `--dart-define`, file lokal, obfuscation, assets, dan APK/Web bundle tidak menyembunyikannya dari pengguna yang mengunduh aplikasi.
- Gunakan `api_keys.local.json` hanya untuk pengembangan lokal. File itu dikecualikan dari Git. Jangan memasukkan token ke source code, output build, screenshot, log, issue, dokumentasi, atau laporan.
- Audit menemukan token berbentuk kredensial dalam panduan lokal pada revisi repository sebelumnya. Nilai sudah diganti placeholder pada working tree ini, tetapi pernah diterbitkan di riwayat GitHub. **Rotasikan token Football-Data.org yang bersangkutan sekarang melalui dashboard provider.** Perubahan ini tidak merotasi kredensial dan tidak menulis ulang riwayat Git.
- Jangan membangun atau menerbitkan APK/Web publik yang mengandung shared token.

## Desain proxy backend untuk deployment publik

```text
Flutter app -- HTTPS + Firebase ID token --> TOUCHLINE API proxy
                                              | verifies Firebase ID token
                                              | applies endpoint allowlist and per-user/IP quota
                                              | adds server-only X-Auth-Token
                                              v
                                      Football-Data.org API v4
```

Recommended controls:

1. Store the Football-Data.org key in the hosting provider's secret manager; never return it to the client or log authorization headers.
2. Accept only the app's required read-only routes and validate competition codes, season IDs, date ranges, pagination, and query sizes server-side.
3. Verify Firebase ID tokens with the Firebase Admin SDK. Treat Firebase API keys and client checks as public; enforce all authorization and request quotas on the server.
4. Apply per-user and per-IP rate limits, short response caching, upstream quota monitoring, bounded retries, and circuit breaking. Do not fan out a single client request into unbounded upstream calls.
5. Return sanitized status/error bodies and cache timestamps/source metadata. Never translate an upstream failure into invented scores, fixtures, teams, or standings.
6. Configure CORS for the production app origins only. The proxy should use HTTPS and preserve upstream status semantics (including 401, 403, 404, and 429) without exposing the provider credential.

This repository has no proxy server implementation or production Firebase project. The design above is a deployment plan, not a claimed production control.

## Other controls and known scope

- API requests use HTTPS, `X-Auth-Token`, and do not log token/header/body values.
- Cache contains public football responses and local favorites, not passwords or API credentials.
- Firebase Authentication is client-integrated when configured. Account ID does not currently scope the local favorites store, and favorites are not synchronized or protected account data.
- Current email/password flow does not include email verification, password reset, or account deletion. Configure and validate these before using the app for a public account product.
