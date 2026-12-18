# Stage 2.5 verification report - refreshed 2026-12-17

| Check | Status | Evidence |
| --- | --- | --- |
| HTTP 401 invalid token | PASS | Mock tests classify invalid credentials and redact tokens. |
| HTTP 403 subscription restriction | PASS | Mock tests show typed restriction and preserve valid stale cache. |
| HTTP 429 rate limit | PASS | Mock tests prevent repeated requests and honor reset headers. |
| Timeout and offline/network errors | PASS | Deterministic transport tests run without retry storms. |
| Empty and malformed JSON | PASS | Single-attempt error handling is tested. |
| Cache fallback and freshness | PASS | Persistent-cache/stale fallback tests pass; combined league snapshots expose shared metadata. |
| `flutter pub get` | PASS | `Got dependencies!`; no dependency conflict. |
| `flutter analyze` | PASS | No issues found. |
| `flutter test` | PASS | 63 tests passed. |
| Android SDK/JDK | PASS | SDK 36.1.0 and JDK 21 detected. |
| Live API | PASS | Direct authenticated Premier League standings GET returned HTTP 200 and 20 rows. Token was not printed. Browser CORS is not implied. |
| Debug APK | PASS | `build/app/outputs/flutter-apk/app-debug.apk`, 173,790,672 bytes. |
| Android emulator/device | BLOCKED | Flutter detects Windows, Chrome, and Edge only. |
| Firebase Arena deployment | BLOCKED | Firebase project/client settings, deployment, and server secret are absent. |

Endpoint availability and seasons depend on Football-Data.org account entitlements. No failure is filled with static football data. See `docs/ARENA_FIREBASE_SETUP.md` for cloud verification requirements.
