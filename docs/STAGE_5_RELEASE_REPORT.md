# TOUCHLINE — Stage 5 Android Release Report

## Build outputs

All outputs below were generated from the Stage 5 source and exist in `build/app/outputs`.

| Artifact | Status | Size | SHA-256 |
| --- | --- | ---: | --- |
| `flutter-apk/app-debug.apk` | PASS | 171,354,720 bytes (163.41 MiB) | `C0FA3728915996E3C25C0C023CA31CDFA2F645019A961458481DDE4B4BA9DE3F` |
| `flutter-apk/app-release.apk` | PASS | 49,240,450 bytes (46.96 MiB) | `B165530544D982AE60D72552C282B8DF69B3FA2E402DB01D55CCD0B1D7E4F0E3` |
| `bundle/release/app-release.aab` | PASS | 48,773,093 bytes (46.52 MiB) | `427CA22304A2A0E71D66713A31D0271701F35D66C4BB1441819546063190D533` |
| `flutter-apk/app-armeabi-v7a-release.apk` | PASS | 14,838,000 bytes | `1AEF86AF51B13A513EF4519AF282750C2AA2CB4CB4B5313748B7EC9D86BED52E` |
| `flutter-apk/app-arm64-v8a-release.apk` | PASS | 17,560,356 bytes | `0D6CDE24460377F946AA532CA3C3BDE46810849F84B49A94D476F19DDA2B529B` |
| `flutter-apk/app-x86_64-release.apk` | PASS | 19,044,128 bytes | `072B2E51F6D46687A4BC6014E98BF2F4418E58327E969888D0F5353135190745` |

## Signing and Android metadata

- `apksigner verify`: release APK **Verifies** with APK Signature Scheme v2.
- Signer: standard **Android Debug** self-signed certificate. This is not a production release signature.
- `jarsigner -verify`: AAB signature verifies; expected self-signed debug-certificate warnings apply.
- Package ID: `com.example.project_uas`; version `1.0.0` / code `1`.
- APK metadata confirms app label `TOUCHLINE`, `INTERNET` permission, and compile/target SDK 36.
- Custom TOUCHLINE adaptive/legacy launcher icons and branded launch backgrounds compiled successfully.
- No keystore file or release signing secret was found. **BLOCKED** for Play Store distribution until a production signing key and final application ID are configured.

## Toolchain and dependency resolution

- Flutter 3.47.5 stable, Dart 3.13.4, JDK 21, Gradle wrapper 9.3.1, AGP 9.1.0, Kotlin 2.4.0, Android SDK 36.1.0.
- `flutter clean`: PASS; `flutter pub get`: PASS with no resolution conflict. Windows displayed a symlink/Developer Mode advisory.
- Added `web: ^1.1.2` as a direct dependency because Chrome needs a browser transport. This version was already in `pubspec.lock` transitively; no package version was upgraded.
- Universal APKs include multiple ABIs and native Flutter/JNI libraries. Split-per-ABI outputs reduce each download to 14.84–19.04 MB.

## Quality checks

- `flutter analyze`: PASS, no issues.
- `flutter test`: PASS, all 18 tests.
- Live API: **NOT VERIFIED**; no token was configured, and none was embedded or printed.
- Android install/launch: **BLOCKED**; no device or AVD was available.
