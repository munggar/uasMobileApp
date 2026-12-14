# TOUCHLINE Stage 5.1 — UI Refinement and Verification

## UI changes

- Added the `Semua` option as the first competition selector item on Home and Match Center. Both horizontal selectors keep the existing chip style and expose all six full names.
- Match Center keeps the selected date, competition, and status in the app shell so these controls survive navigation. Home's selected competition also remains shell-owned.
- All-competition results are grouped under compact competition headers. Empty groups are omitted; failed groups display their own message and retry button while other leagues remain visible.
- Match cards now place consistent team badges beside each club name. Existing score, kickoff, status, favorite, navigation, animation, and light/dark color behavior remains in place.
- Featured and detail match labels resolve the competition code through the central mapping, including `CL` → `UEFA Champions League`.

## Verification

| Check | Status | Evidence |
| --- | --- | --- |
| `flutter analyze` | **PASS** | No issues found. |
| `flutter test` | **PASS** | All 31 tests passed across existing and new test files. |
| Mock API/data tests | **PASS** | Crest parsing, cache, deduplication, empty results, partial failure, status/date/group logic, and existing 401/403/429/network regressions. |
| Flutter Web startup | **PASS** | Follow-up run used `flutter run -d chrome --web-hostname=localhost --web-port=80`; `http://localhost/` returned HTTP 200. |
| CORS preflight for local web origin | **PASS** | `OPTIONS` for Origin `http://localhost` returned HTTP 204 and matching `Access-Control-Allow-Origin`; `GET` and `X-Auth-Token` were allowed. |
| Visual screenshot QA | **BLOCKED** | Browser control could not establish the active URL confidently, so no screenshot or pixel-level visual claim is recorded. |
| Live API integration | **NOT VERIFIED** | `FOOTBALL_DATA_API_KEY` was absent from the process environment. Mock transport was used for API tests; live data was not fabricated. |
| Android device QA | **BLOCKED** | `flutter devices` detected Windows, Chrome, and Edge; no Android emulator or device was available. |

## Dependency note

Added `flutter_svg` because the official Football-Data.org match example includes `.svg` crests and Flutter's default raster `Image.network` decoder cannot render SVG on native platforms. `flutter pub add flutter_svg` completed successfully and resolved dependencies. It did not intentionally change any existing direct dependency constraint.

## Remaining work

1. Configure `FOOTBALL_DATA_API_KEY` locally using the existing `--dart-define` workflow, launch Chrome, and verify authenticated Premier League/all-competition data and browser crest loading. Do not include the key in logs or reports.
2. Re-run visual QA on Chrome and on an Android emulator/device, including light and dark themes and narrow screens.
3. Confirm deployment security separately: a shared API key must not be embedded in a public Flutter Web bundle; public deployment requires a server-side proxy.

No APK build was requested or claimed in this stage. This report records only the checks actually run.
