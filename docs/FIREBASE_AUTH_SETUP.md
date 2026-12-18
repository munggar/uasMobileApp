# Firebase Authentication setup

Arena uses Firebase Authentication and Cloud Firestore. This client initializes Firebase from Dart defines; it does not require a generated `firebase_options.dart` file.

## Firebase Console

1. The Firebase project for this checkout is `touchline-arena-2026-12-17`.
2. In **Build → Authentication → Sign-in method**, **Email/Password** and **Anonymous** are enabled.
3. The registered apps are Web app `1:433076945122:web:0289489efe9f7c486a1ebb` and Android app `1:433076945122:android:bac388ef800fc5fc6a1ebb`. Android package ID: `com.example.project_uas` (from `android/app/build.gradle.kts`).
4. The app client values have been saved to the ignored `api_keys.local.json` file. That file is local-only and must not be committed.
5. For web, confirm `localhost` is listed under **Authentication → Settings → Authorized domains**.
6. Never put a Firebase Admin service account, private key, or Football-Data.org server secret in this file.

Example keys (the sample file contains empty placeholders):

- `TOUCHLINE_FIREBASE_API_KEY`
- `TOUCHLINE_FIREBASE_WEB_APP_ID`
- `TOUCHLINE_FIREBASE_ANDROID_APP_ID`
- `TOUCHLINE_FIREBASE_PROJECT_ID`
- `TOUCHLINE_FIREBASE_MESSAGING_SENDER_ID`
- `TOUCHLINE_FIREBASE_AUTH_DOMAIN` (web)

Restart the app after editing the local Firebase client configuration. On web, use `./run_touchline_web.ps1`; it passes Firebase client values only and filters all provider API keys. For Cloud Functions, Firestore rules, provider secrets, and deployment, follow [ARENA_FIREBASE_SETUP.md](ARENA_FIREBASE_SETUP.md).
