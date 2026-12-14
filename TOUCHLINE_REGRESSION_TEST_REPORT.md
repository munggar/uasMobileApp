# TOUCHLINE — Regression Test Report

**Date:** 2026-12-13  
**Status:** PASS for executed static/widget/mock checks; live/device checks are not claimed.

## Commands and results

| Command | Result | Output |
| --- | --- | --- |
| `flutter analyze` | PASS | No issues found. |
| `flutter test --reporter compact` | PASS | All 33 tests passed. |
| `flutter build web --release` | PASS | Compiled successfully to `build/web`. |
| `flutter run -d chrome --web-port 80` | BLOCKED | Failed to establish the Flutter debug connection to Chrome (`AppConnectionException`); subsequent incremental dill temp file was missing. This is separate from the successful release build/static browser render. |

## Relevant regression coverage

- Existing API transport tests retain 401, 403, 429, timeout, network, malformed/empty response, stale-cache fallback, retry bounds, and token-log redaction coverage.
- Existing cache, all-competition grouping/deduplication, TeamLogo fallback, Match Center filters, match-detail navigation, favorite persistence, theme selection, and motion tests remain present and pass.
- Added a mocked Search widget test. It exercises `/competitions`, six configured competition team resources, and six date-scoped match resources; it does not require a real key or network.
- Added a responsive shell widget test at 320, 390, and 1440 logical px and checks `tester.takeException()` after each layout.
- Existing crest parser assertions now also cover the API competition model's area field.

## Not covered by this test run

- Authenticated live API requests, actual API entitlements, live CORS behavior, and populated screen rendering: NOT VERIFIED.
- Android installation, device screenshots, landscape, large text, RTL, measured contrast, keyboard/focus navigation: BLOCKED or NOT VERIFIED.
- APK build: NOT RUN. The release target built in this pass was Flutter Web.

No existing tests were deleted or weakened to obtain these results.
