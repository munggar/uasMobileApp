# TOUCHLINE — Flutter Web API Diagnostics

> Superseded on 18 December 2026: provider requests now use Firebase callable `footballDataProxy`; do not follow the historical Dart-define instructions below for provider keys. Use [LOCAL_API_KEY_SETUP.md](LOCAL_API_KEY_SETUP.md) for current setup.

## Diagnosis

- The project does **not** use Dio. `pubspec.yaml` and `pubspec.lock` contain no Dio dependency, adapter, default-header configuration, or interceptor. Web requests use `window.fetch` through `package:web`.
- API URL construction is already `https://api.football-data.org/v4/competitions/PL/standings`; no endpoint or token format was changed.
- The browser request is a bodyless `GET` with only `Accept: application/json` and `X-Auth-Token`. It has no `Content-Type`, `X-Requested-With`, or project interceptor. `X-Auth-Token` is the API's documented auth header.
- The important CORS mismatch is the **origin**, not the auth header. An `OPTIONS` probe with Origin `http://localhost:7357` returned `Access-Control-Allow-Origin: http://localhost`, which does not match because origins include scheme, host, and port. A probe with Origin `http://localhost` returned the matching allow-origin value. Methods `GET,OPTIONS` and `X-Auth-Token` are allowed. See [Football-Data.org API reference](https://www.football-data.org/documentation/api) and [MDN CORS](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS).
- The local Flutter web app must use `--web-hostname=localhost --web-port=80`. A different port or the `127.0.0.1` hostname creates a different browser origin and fails the observed allow-origin policy.
- A separate GET without any token returned HTTP 403 with `X-Authenticated-Client: anonymous`; this is expected for standings without authentication and is **not** a test of the user's verified token. No API key was sent in this diagnostic.

## Error reporting and code changes

- Added a shared request-header builder used by both native and browser transports: `Accept: application/json` and `X-Auth-Token: <token>` only.
- Browser Fetch rejection is now categorized as `browserCorsOrNetwork` and reports that the browser could not read a response, with CORS/preflight and DNS/TLS/network checks. Browsers intentionally do not expose enough detail to distinguish those causes from a rejected Fetch promise; inspect DevTools Network/Console and the OPTIONS response.
- HTTP 401, 403, and 429 remain separate typed failures (`unauthorized`, `restricted`, and `rateLimited`). Timeout, ordinary socket network failure, HTTP status, malformed JSON, and service failure also have distinct types/messages.
- No key is printed. The token is read with `String.fromEnvironment('FOOTBALL_DATA_API_KEY')` and may be passed through `--dart-define` or `--dart-define-from-file`. Do not publish the resulting JavaScript build with a shared token; use a server-side proxy for public deployment.

## Verification

- `flutter analyze`: **PASS**, no issues.
- `flutter test`: **PASS**, 21 tests, including HTTPS URL/token forwarding, exact request headers, 401/403/429 classification, timeout/network failures, and browser CORS/network classification.
- CORS `OPTIONS` for `Origin: http://localhost`: **PASS**, HTTP 204; allow-origin matched, GET and `X-Auth-Token` were permitted.
- CORS `OPTIONS` for a non-default localhost port: **FAIL**, the API returns `Access-Control-Allow-Origin: http://localhost`.
- Unauthenticated GET: HTTP **403** (`anonymous`), expected without a token. It does not validate or invalidate the user's verified key.
- Live authenticated Flutter Web GET: **NOT VERIFIED**. `FOOTBALL_DATA_API_KEY` was absent from the process environment. No token was displayed or fabricated.
- Flutter was started with `flutter run -d chrome --web-hostname=localhost --web-port=80`. Its `dartvm.exe` owns port 80, and `http://localhost/` returned HTTP 200 with the `project_uas` title.

## Local run with a verified token

Flutter 3.47.5 supports `--dart-define-from-file`. For a persistent local setup, copy the example file to the ignored local file, edit it without pasting the key into the terminal command, then restart Flutter on the API's allowed origin:

```powershell
Set-Location 'C:\SMT 5\Mobile App\apk2\project_uas'
Copy-Item api_keys.example.json api_keys.local.json
notepad api_keys.local.json
.\run_touchline_web.ps1
```

The local file must contain the exact key `FOOTBALL_DATA_API_KEY` with the API key as its JSON string value. `.gitignore` excludes `api_keys.local.json`; verify it remains untracked before committing. The application now uses Football-Data.org only; the local launcher starts Flutter Web directly on port 80. Stop it from its Flutter terminal with `q` or `Ctrl+C` before starting another one. A non-default port or `127.0.0.1` hostname will not match the observed allow-origin.

This method prevents the local key file from being committed by accident, but it does not protect the key in a distributed application: Flutter embeds compile-time defines in the web bundle/APK. Use an HTTPS backend proxy for public deployment.
