# TOUCHLINE — Stage 5 Runtime Report

## Runtime attempts

- `flutter devices`: Windows, Chrome, Edge available; no Android device listed.
- `flutter emulators`: **BLOCKED** — no available emulator source/AVD.
- `flutter run -d windows`: **BLOCKED** — desktop build requires Windows Developer Mode/symlink support, which is not enabled.
- Initial `flutter run -d chrome`: **FAIL** — app crashed constructing `dart:io` `HttpClient` (`Platform._version` unsupported on web).
- Added conditional transports, then `flutter run -d chrome`: **PASS** — Flutter debug service connected and `main()` started without the platform crash. The final run keeps the Chrome session open. With no API key, Home now skips network calls and renders the configuration message without request stack traces.

## Screen and navigation checks

- Home dashboard: **PASS in widget test** — `TOUCHLINE` header and the informative API setup message are present; `tester.takeException()` is null.
- Manual screenshot / pixel visual check: **BLOCKED** — desktop control stopped because it could not determine the active Chrome URL with enough confidence; no screenshot was captured.
- Manual bottom navigation, Match Center, Competition, Settings, and light/dark flows: **NOT VERIFIED** at runtime. Existing regression tests cover match detail navigation, theme selection, and motion preferences.
- Android splash and launcher assets: **PASS at build/resource metadata level**; physical splash/icon appearance remains **NOT VERIFIED**.

## API/runtime logs

- No API-key environment value or secret config was configured; the secret itself was never displayed.
- App startup makes no authenticated request without a key. Home and data pages render the expected `Tambahkan API key melalui --dart-define=FOOTBALL_DATA_API_KEY=...` guidance without starting API requests; no live endpoint response was obtained.
- Mock API success and error paths pass in tests. Live Football-Data.org integration is **NOT VERIFIED**.
- After the web transport and no-key UI fixes, no `Platform._version` startup crash or request error stack trace was observed in the final run. The home missing-key test confirms the API configuration error is rendered without a Flutter widget exception.

## Remaining QA

Reconnect an Android device or create an AVD to verify Android install and launch, native splash and launcher icon, responsive layouts, navigation, both themes, runtime logs, and screenshots. Supply an authorized API key or server-side proxy before live API validation. Use profile mode on representative hardware before making performance claims.
