# TOUCHLINE Arena — Firebase setup

Arena uses Firebase Authentication for identity, Cloud Firestore for private profile, predictions, history and inventory, and callable Cloud Functions for all score awards and item redemption. Clients can read the leaderboard but Firestore rules deny every client write to Arena records. The Functions runtime validates match outcomes against Football-Data.org and keeps the shared Football-Data.org token server-side.

The Firebase project created for this checkout is `touchline-arena-2026-12-17` (configured as the local CLI default in `.firebaserc`). The Web and Android apps are registered and their client configuration is in the ignored `api_keys.local.json`. The default Firestore database is provisioned as **Standard / Native** in `asia-southeast2`. Email/Password and Anonymous Authentication are enabled. Firestore rules deny client access to provider statistics cache and provider proxy rate limits.

**Deployment status:** Firebase project identity and CLI authentication are verified. A Functions listing attempt returned HTTP 403 `SERVICE_DISABLED`: `cloudfunctions.googleapis.com` has not been enabled for this project. Callable Cloud Functions and the server-side `FOOTBALL_DATA_API_KEY` secret are not verified as deployed/configured. The project setup record indicates the Spark plan; do not deploy the Functions/Secret Manager path until an authorized billing plan is configured. Consequently, API proxy calls, Arena scoring, rewards, and global leaderboard writes are not live-verified. Match statistics are being moved to the Cloudflare Worker described in `CLOUDFLARE_STATS_WORKER.md`.

## Prerequisites

1. Firebase project, app registrations, and Email/Password and Anonymous providers are already configured; see [FIREBASE_AUTH_SETUP.md](FIREBASE_AUTH_SETUP.md).
2. The Cloud Firestore database already exists in `asia-southeast2`; reviewed rules are deployed.
3. For callable Functions and Secret Manager, configure a Firebase plan that supports them. This is not enabled on the current Spark plan.
4. Install the Firebase CLI and authenticate with a project administrator account. Project selection is in `.firebaserc`; no deployment credentials are stored in the repository.
5. Set the backend secret without placing it in Flutter configuration:

   ```powershell
   firebase use <firebase-project-id>
   firebase functions:secrets:set FOOTBALL_DATA_API_KEY
   ```

   Paste each provider token only into its CLI prompt. Never add them to source code, Firebase client config, or Dart defines.

6. Deploy callable functions after the plan and secret are configured. Firestore rules are already deployed:

   ```powershell
   firebase deploy --only firestore:rules,functions
   ```

7. Firebase client defines are in the ignored local `api_keys.local.json`; run `./run_touchline_web.ps1`. It filters the file to Firebase client values and never sends provider tokens to Flutter.

## Data and abuse controls

- `arenaProfiles/{uid}` is private to that signed-in Firebase UID. `predictions`, `history`, and `inventory` are private subcollections.
- `arenaLeaderboard/{uid}` contains a pseudonymous display name and points/XP/rank. Signed-in clients can read it; only the Admin SDK functions can write it.
- `arenaQuizSessions` stores the server-side answer and is not readable by clients. A session can be submitted once and expires after one hour. Daily quiz requests are limited per account.
- `arenaProviderCache` is server-only. It caches Football-Data.org match lookups briefly and scorer catalogs for one day to avoid duplicate API calls.
- `providerProxyRateLimits` is server-only. `footballDataProxy` uses a global cap of 9 requests per minute. Match-statistics provider credentials and cache are not stored in Firebase; they are managed by the Cloudflare Worker.
- Match predictions lock on first submission and are settled only after the server sees `FINISHED` and full-time scores from Football-Data.org. The callable awards progress idempotently.
- Daily check-in is keyed to the `Asia/Jakarta` calendar date, awards 10 points and 10 XP once per day, and adds a 25-point seven-day streak bonus. The profile tier rises at 3, 7, 14, and 30 consecutive days. Prediction points are awarded by the server only after the Football-Data.org result is final.
- Reward cards are based on the selected competition's actual Football-Data.org scorer response. If the account cannot access the endpoint, the store reports that and keeps the API-independent virtual frames available.
- Configure Firebase App Check and abuse monitoring before a public launch. Anonymous accounts alone are not strong protection from automated sign-ups.

## Local verification

```powershell
cd functions
npm ci
npm test
npm run lint
cd ..
npx firebase-tools emulators:exec --project demo-touchline --only auth,functions,firestore "npm --prefix functions test"
```

The emulator command does not prove deployment or a live Football-Data.org call. The current project has Authentication and Firestore rules deployed, but callable Functions and the server API secret are still unavailable on the current Spark plan. Arena check-in, score validation, point awards, purchases, and profile writes therefore remain **NOT VERIFIED / BLOCKED** until Functions are deployed. Keep generated Firebase debug logs and local credential files out of Git.
