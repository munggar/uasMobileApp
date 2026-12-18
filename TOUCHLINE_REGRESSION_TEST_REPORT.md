# TOUCHLINE - Regression Test Report

**Date:** 2026-12-17
**Status:** PASS for Flutter static/widget/mock and Functions unit checks; Firebase deployment and Android device checks remain blocked.

## Executed commands

| Command | Status | Result |
| --- | --- | --- |
| `flutter pub get` | PASS | Dependencies resolved; no conflict. |
| `flutter analyze` | PASS | No issues found. |
| `flutter test` | PASS | 63 tests passed. |
| `npm test` in `functions/` | PASS | 3 passed, 0 failed. |
| `npm run lint` in `functions/` | PASS | Node syntax checks passed. |
| `flutter build apk --debug` | PASS | APK at `build/app/outputs/flutter-apk/app-debug.apk` (173,790,672 bytes). |

## Relevant coverage

- API transport tests for 401, 403, 429, timeout, offline/network, malformed/empty response, stale cache, retry bound, and token redaction.
- Twelve-competition grouping, one combined match request, caching, search partial failures, favorite fixtures, match filters, and team crest parsing.
- Match Detail parser for minute, halftime, statistics, formation, lineup, bench, and coach.
- Guest/upgrade authentication behavior and unavailable Firebase configuration message.
- Responsive shell, skeleton/motion behavior, and theme widget tests.
- Score/quiz point calculations, draw outcomes, and XP rank calculation in server logic.

## Not verified / blocked

- Football-Data.org live request: PASS from sanitized direct GET for Premier League standings, HTTP 200 and 20 rows; browser CORS/populated Flutter Web render: NOT VERIFIED.
- Firebase Auth/Firestore/Functions deployed flow: BLOCKED until project config, CLI deployment, and server secret exist.
- Android device visual QA: BLOCKED; only Windows/Chrome/Edge are detected.
- Store redemption and cloud leaderboard have no live Firebase proof in this environment.
