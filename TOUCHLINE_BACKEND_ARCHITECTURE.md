# TOUCHLINE Backend Architecture

The Flutter client retrieves football information from Football-Data.org v4 through `FootballApi`, which handles request limiting, de-duplication, cache TTLs, stale fallback, and typed API errors. A multi-competition fixture request uses the combined `matches?competitions=...` resource. A deployment must proxy Football-Data.org requests through HTTPS so the shared token remains server-side.

TOUCHLINE Arena uses Firebase Authentication for identity, Cloud Firestore for private progress and the global leaderboard, and Cloud Functions callable endpoints for scoring, quiz validation, reward redemption, and showcase updates. Firebase Admin writes are authoritative; Firestore client rules deny client writes to Arena records. The backend uses Secret Manager for the Football-Data.org token and caches provider match/scorer data.

No production Firebase project is configured in this workspace, so deployment and live callable verification are blocked. Setup instructions: [docs/ARENA_FIREBASE_SETUP.md](docs/ARENA_FIREBASE_SETUP.md).
