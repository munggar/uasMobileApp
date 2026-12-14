# Stage 4 Android build report

## Artifact

- Status: **PASS** — `flutter build apk --debug` completed successfully after local fonts were added.
- APK: `build/app/outputs/flutter-apk/app-debug.apk`
- Size: 171,160,160 bytes (163.23 MiB).
- SHA-256: `DC6E14462B5E0E346244A1FEF3B9B6881BCB034622F52ABA957856EA05B360A8`.
- `apksigner verify --verbose --print-certs`: **Verifies**, signed with Android debug key v2.
- `aapt dump badging`: package/version metadata readable; launcher label is TOUCHLINE.
- Main Android manifest now declares `android.permission.INTERNET`, so production variants retain API networking (previously this permission existed only in debug/profile manifests).

## Toolchain

- Flutter 3.47.5 stable; Dart 3.13.4.
- Gradle wrapper 9.3.1; Android Gradle Plugin 9.1.0; Kotlin plugin 2.4.0.
- Android SDK 36.1.0; JDK from Android Studio JBR, OpenJDK 21.0.10.
- Android Platform 35 was installed by Gradle during build because a dependency required it.

## Build findings

Gradle wrapper download that previously stalled is now complete in the user Gradle cache. The first successful clean build took about 8m51s, spent time downloading Gradle/Android Platform 35 and initializing native/JNI dependency tasks. Gradle daemon and Flutter Android Gradle plugin configured and built successfully; no version change was necessary. The output is large because the default debug APK includes multiple ABIs and a native JNI dependency.

`flutter clean`: PASS. First post-clean `flutter pub get` resolved packages but reported Windows symlink support; the subsequent `flutter pub get` completed with `Got dependencies!`. Flutter may display a Developer Mode requirement after clean; enable Windows Developer Mode and rerun if it recurs.

## Validation

- `flutter analyze`: PASS, no issues.
- `flutter test`: PASS, 17 tests.
- Android physical installation: BLOCKED at final handoff because the USB phone disconnected before the APK was produced; it was not available for the install command.
- API live test: NOT VERIFIED; no API token environment variable or secret configuration file was present.
