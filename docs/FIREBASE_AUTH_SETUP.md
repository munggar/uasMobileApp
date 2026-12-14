# Firebase Authentication setup

Login and registration use Firebase Authentication's Email/Password provider. Guest access can remain local-only or create a Firebase anonymous session; registration from an anonymous session links the email credential to the same Firebase user ID so the guest identity is upgraded rather than replaced.

## Firebase Console configuration

1. Create or select the Firebase project and register the Android application using the exact Android application ID from `android/app/build.gradle.kts`.
2. Register the iOS bundle ID if building for iOS, and add the web app if using Flutter Web.
3. In **Authentication → Sign-in method**, enable **Email/Password** and **Anonymous**.
4. Add the development and production web hostnames to **Authentication → Settings → Authorized domains**.
5. Add Firebase API key restrictions appropriate to the registered app/domain. The Firebase `apiKey` identifies the project and is client-visible; it is not a substitute for Firebase Security Rules or backend authorization.
6. Create `api_keys.local.json` from `api_keys.example.json` and fill the Football-Data.org token plus the Firebase values. The file is ignored by Git. Never commit real Football-Data.org credentials.

The app reads these Dart defines: `TOUCHLINE_FIREBASE_API_KEY`, `TOUCHLINE_FIREBASE_APP_ID`, `TOUCHLINE_FIREBASE_PROJECT_ID`, `TOUCHLINE_FIREBASE_MESSAGING_SENDER_ID`, optionally `TOUCHLINE_FIREBASE_AUTH_DOMAIN` (defaults to `<project-id>.firebaseapp.com`), and optionally `TOUCHLINE_FIREBASE_IOS_BUNDLE_ID`. `firebase_options.local.json` or any credential file must remain untracked. Existing `api_keys.local.json` may contain these properties alongside `FOOTBALL_DATA_API_KEY`.

Run the web app with the local proxy script so SportMonks requests work in the browser. Native commands remain regular Flutter commands with `--dart-define-from-file=api_keys.local.json`:

```powershell
.\run_touchline_web.ps1
flutter run -d <android-device> --dart-define-from-file=api_keys.local.json
flutter build apk --release --dart-define-from-file=api_keys.local.json
```

This source uses explicit `FirebaseOptions`, so Google Services Gradle plugin JSON files are not required. Native app IDs must still match the Firebase registrations. Keep Firebase Authentication and its generated app identifiers distinct from the Football-Data.org service token.

## Behavior and restrictions

- With Firebase configuration missing or invalid, public API browsing and local guest favorites remain available. Login and registration show a setup explanation and are not simulated.
- A configured guest can authenticate anonymously. Email registration links to that anonymous Firebase identity when one exists; otherwise it creates a real email/password Firebase account.
- Signing in/out changes the Firebase identity only. This app does not implement server-side favorite synchronization, email verification, password reset, or account deletion yet. Favorites remain local to this installation and are not protected account data.
- Firebase ID tokens do not authorize privileged football-data.org API access directly. A production proxy must verify Firebase ID tokens on the server and enforce its own allowlist and rate limits.

## Verification requirements

Automated tests inject an `AuthGateway` fake to verify state transitions without Firebase credentials or network access. Before release, configure a non-production Firebase project and test: anonymous continuation, email registration, linking anonymous to email without changing UID, email/password login, invalid credentials, already-used email during link, sign-out, persistence after restart, and network/provider-disabled errors. Test Android, iOS, and Web registrations separately. No configured Firebase project is included in this repository, so live provider integration remains unverified until those steps are completed.
