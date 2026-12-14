# TOUCHLINE — Stage 5 Final Report

## Summary

- **PASS** — Existing Stage 1/2 features and current navigation/state/data implementation were audited. No feature was removed.
- **PASS** — Replaced the Flutter template launcher icon with TOUCHLINE branding, added a branded native splash for older Android and Android 12+, and preserved the existing palette and app UI.
- **PASS** — Added a platform-selected API transport. Android/Windows continue using `dart:io`; Chrome uses the already-locked `web` package. This fixes the Chrome startup crash caused by constructing `HttpClient` on web.
- **PASS** — Release compilation tree-shakes unused Material icons. Split-per-ABI release APKs are available to reduce the download size per device.
- **NOT VERIFIED** — Live Football-Data.org integration. No API key was configured, so no live request was made and no real data was fabricated.
- **BLOCKED** — Android device QA and screenshots. No Android device or configured emulator was available.
- **BLOCKED** — Play Store readiness. A release keystore is absent, the release build uses the debug signing key, and the application ID is still `com.example.project_uas`.

## Regression evidence

- `flutter analyze`: **PASS**, no issues.
- `flutter test`: **PASS**, all 18 tests.
- Coverage includes models, favorites/persistence, cache, match detail navigation, themes, motion/Reduce Motion, API 200 parsing, 401/403/429, bounded timeout, offline, malformed/empty response, stale cache, and the missing-key Home state.
- Mock transport is used for API tests. A successful mock 200 response is verified; it is not evidence of live API access.

## Environment and runtime

- Android SDK/JDK were present. `flutter devices` listed Windows, Chrome, and Edge; no Android target appeared. `flutter emulators` found no available emulator.
- `flutter run -d windows` was blocked because Windows Developer Mode/symlink support is not enabled.
- `flutter run -d chrome` reached the app entry point after the web transport fix. Home renders under widget testing, shows the missing API configuration message, and raises no widget exception in the test. The browser log records the expected missing-key error; no authenticated API call was sent.
- Pixel-level screenshot, manual bottom-navigation, settings, and light/dark checks are **BLOCKED** because desktop control could not confidently determine the active Chrome URL. No screenshot was captured. The final Chrome `flutter run` session was left running.

## Performance evidence and limits

- Stage 4 universal debug APK: 171,160,160 bytes (163.23 MiB).
- Stage 5 universal debug APK: 171,354,720 bytes (163.41 MiB).
- Stage 5 universal release APK: 49,240,450 bytes (46.96 MiB), about 71.2% smaller than the Stage 4 debug artifact. This compares different build modes, so it is not a like-for-like runtime optimization benchmark.
- Split release APKs: 14.84 MB (armeabi-v7a), 17.56 MB (arm64-v8a), and 19.04 MB (x86_64).
- App assets contain the two bundled fonts (376,840 bytes total) and small launcher icon PNGs. Release compilation reduced the Material icon font from 1,645,184 bytes to 3,944 bytes.
- **NOT VERIFIED** — Startup time, frame pacing, memory, image caching, and runtime performance profiles. No Android device/profile session was available; no performance claim is made for those metrics.

## Remaining release work

1. Configure and protect a production release keystore and replace debug release signing through a secure local configuration.
2. Choose and verify the permanent unique Android application ID before publishing.
3. Provide an API key through the intended build configuration or server-side proxy, then verify a live request while respecting provider rate limits. Do not distribute the provider token inside a mobile APK.
4. Reconnect an Android device or create an AVD; verify install, launch, navigation, themes, splash, and screenshots.
5. Complete a profile-mode performance session on representative Android hardware.
