# TOUCHLINE — Production Recovery Report

**Date:** 18 December 2026
**Firebase project:** `touchline-arena-2026-12-17`
**Status:** `PARTIALLY COMPLETED`

## Executive summary

The repository now contains a server-side Football-Data.org proxy and a callable path for match statistics from API-Football. Fixture matching validates competition, season, both clubs, home/away order, and kickoff proximity; missing and unsupported data receive explicit statuses instead of fabricated statistics. The existing detail screen can display provider statistics or a retryable unavailable state.

Arena callable source, client contracts, and Firestore rules were audited. Backend unit tests and Flutter tests pass. Production Functions could not be listed, deployed, or runtime-tested: Firebase CLI is authenticated and targets the configured project, but Google Cloud returned HTTP 403 `SERVICE_DISABLED` because `cloudfunctions.googleapis.com` is disabled. The project setup record also identifies the project as Spark, and neither provider secret is verified in Functions. No billing plan or secrets were changed.

## Initial findings and root causes

### Match statistics

- Football-Data.org match `567381` returned HTTP 200, status `FINISHED`, and the expected Benfica–Braga 3–2 score, but its response omitted both teams' statistics fields.
- The configured API-Football account's fixture query returned HTTP 200 with a plan error for season 2026; its free plan indicated access only to seasons 2022–2024.
- Therefore, no live statistics were available for this fixture. The blank section was caused by absent data from Football-Data.org and insufficient API-Football season entitlement, not a failed score response.

### Arena `internal [0]` and deployment

- Firebase CLI authentication and project identity were verified.
- `firebase functions:list --project touchline-arena-2026-12-17 --debug` reached Google Cloud and received HTTP 403 `SERVICE_DISABLED`: Cloud Functions API has not been used or is disabled for the project. This is the confirmed cause of the listing failure.
- Functions have not been runtime-verified. The project setup record says Spark, and provider secrets are not verified in Functions. The previous `internal [0]` cannot be assigned to a particular callable exception without deployed runtime logs; it remains not diagnosed at runtime.

## Changes implemented

- Added `functions/football_data_proxy.js` allowlisting supported Football-Data.org paths and query parameters. Added authenticated `footballDataProxy` callable and project-wide request throttling.
- Added `functions/match_statistics.js` for competition-to-provider mapping, strict fixture matching, response parsing, status classification, and limiter helpers.
- Added authenticated `getMatchStatistics` callable, provider-side caching, secret-backed API-Football requests, and safe diagnostic logging.
- Updated Flutter's API transport to use Firebase callable rather than forwarding the Football-Data.org token from the app. Added the match-statistics repository and an explicit finished-match statistics state with retry and provider messages.
- Changed the Web launcher to pass only Firebase client configuration; provider keys are no longer forwarded as Dart defines. Updated example configuration and setup/security documentation.
- Audited Arena callable contracts and Firestore rules. Client writes to profiles, predictions, history, inventory, leaderboard, statistics cache, and provider limiters are denied. Quiz questions and scores are server-authoritative; daily check-in, prediction awards, purchases, and showcase updates use authenticated backend logic and transaction checks.
- Adjusted regression tests for the login-first flow and the actual Jakarta date-window query.

## Statistics result and callable statuses

`getMatchStatistics` is implemented to return `available`, `unavailable_not_provided`, `unsupported_plan`, `fixture_not_found`, `ambiguous_fixture`, `provider_error`, or `invalid_response`. Successful values are parsed from API-Football fixture statistics; missing fields are omitted rather than converted to zero. Available responses are cached for 24 hours; unsupported-plan results for 6 hours; other resolved states for 30 minutes.

**Live Benfica–Braga status:** `BLOCKED / NOT VERIFIED`. The API-Football 2026 season entitlement blocks the query, and the callable is not deployed. No match statistics were fabricated.

## Arena callable inventory

All functions below are present in source and use region `asia-southeast2`. Production deployment and runtime status are `NOT VERIFIED` because the Cloud Functions API is disabled.

| Callable | Purpose | Source checks | Deployment/runtime |
|---|---|---|---|
| `ensureArenaProfile` | Initializes a user profile | Source audit | NOT VERIFIED |
| `checkInArena` | Daily idempotent check-in and streak | Transaction/source audit | NOT VERIFIED |
| `syncFavoriteTeams` | Stores authenticated user's favorite IDs | Input validation/source audit | NOT VERIFIED |
| `submitPrediction` | Locks a prediction and settles against Football-Data.org | Source audit | NOT VERIFIED |
| `getArenaQuiz` | Creates a quiz from a finished match of a server-stored favorite | Favorite validation/source audit | NOT VERIFIED |
| `submitArenaQuiz` | Evaluates one server-held answer and awards progress once | Transaction/source audit | NOT VERIFIED |
| `getRewardCatalog` | Reads virtual frames and provider-sourced scorer cards | Source audit | NOT VERIFIED |
| `redeemReward` | Checks server catalog and atomically charges points | Transaction/source audit | NOT VERIFIED |
| `updateArenaShowcase` | Validates ownership before equipping items | Transaction/source audit | NOT VERIFIED |
| `footballDataProxy` | Authenticated allowlisted Football-Data.org proxy | Unit tests | NOT VERIFIED |
| `getMatchStatistics` | Resolves fixture and fetches cached statistics | Helper unit tests; runtime not available | NOT VERIFIED |

## Security

- Provider keys are read by Functions through Firebase Secret Manager definitions; Flutter no longer embeds or forwards provider keys.
- The Football-Data.org key was found in Git history at `b5344dc:docs/LOCAL_API_KEY_SETUP.md`. Treat it as exposed and rotate it. The checked API-Football key was not found in Git history, but the old launcher passed all local defines to Flutter; rotate both provider keys before public release. Secret values are intentionally omitted from this report.
- Git history was not rewritten. Current tracked source scans found no provider credential literals.
- Firestore client rules deny writes to Arena progression and server caches. Firestore rules/emulator tests were not run in this environment.

## QA results

| Check | Result | Evidence |
|---|---|---|
| Functions unit tests | PASS | Node 22.24.0: 11/11 tests passed |
| Functions syntax lint | PASS | `npm run lint` passed under local Node 26; Node 22 test runtime was separately verified |
| `flutter test` | PASS | 63 tests passed |
| `flutter pub get` | PASS | Dependencies resolved without conflicts; four packages have newer versions outside current constraints and were left unchanged |
| `flutter analyze --no-pub` | NOT CLEAN | No errors/warnings; 15 info-level SDK deprecations for `package:flutter/material.dart`; command exits 1 due infos |
| Web build | PASS | `flutter build web --no-pub` produced `build/web` |
| Android debug build | BLOCKED | `flutter build apk --debug --no-pub` made no visible task progress. Verbose retry showed Gradle resolving/downloading AGP 9.1.1 and Kotlin Gradle plugin 2.4.10; temporary artifact files remained empty. Range checks against both Maven hosts returned HTTP 206 but took 8.4s and 3.7s for only 1 KiB, respectively. Stopped the build after confirming the dependency-download bottleneck; no APK was produced |
| Android emulator/device | BLOCKED | `flutter devices` lists Windows, Chrome, and Edge only |
| Firestore rules/emulator integration | NOT RUN | No rules test harness is configured in this checkout |
| Live Functions/statistics callables | BLOCKED | Cloud Functions API disabled; provider secrets/deployment unavailable |

## Deployment and remaining blockers

Project identity is `touchline-arena-2026-12-17`; Firebase CLI authenticated successfully. Cloud Functions listing failed with HTTP 403 `SERVICE_DISABLED`, not an authentication or project mismatch.

To enable production verification, a project administrator must enable the Cloud Functions API, switch the project to a Functions/Secret Manager-capable billing plan, configure `FOOTBALL_DATA_API_KEY` and `API_FOOTBALL_API_KEY` as Functions secrets, then deploy and inspect runtime logs. API-Football must also grant access to the target competition/season before live statistics can appear. Rotate the exposed Football-Data.org credential before deployment.

Visual QA on a physical Android device remains unavailable because no Android device or emulator is detected. The APK build is blocked by very slow Gradle artifact downloads during first-time Android plugin resolution; no Gradle versions were changed because no compatibility error was observed.

## Final status

**PARTIALLY COMPLETED.** Source integration, security hardening, and local unit/widget tests are implemented and tested. Production callable deployment, live Arena transactions, live statistics, emulator rules tests, and device QA remain unverified or blocked by environment/project configuration.

## Follow-up: Cloudflare statistics and cost controls (18 December 2026)

The selected architecture now puts match statistics behind `cloudflare/stats-worker`; Firebase remains the Arena backend. The Worker also exposes narrow, allowlisted Football-Data.org paths because the project cannot deploy the existing Firebase data callable on Spark. Flutter uses the Worker URL and Firebase ID token. The Worker verifies Firebase token claims, restricts CORS and routes, caps each edge-isolate/IP bucket, caches successful statistics, tries API-Football first and SportMonks as a verified-data fallback, and returns no invented values. The old Firebase `getMatchStatistics` callable was removed from source.

Arena Functions have global `maxInstances: 2`. Reward exchanges are explicitly disabled in both catalog output/UI and server callable until production Arena behavior is verified. This cap limits concurrent instances but is not a monthly spending ceiling.

Worker unit tests pass locally using mocked providers, and Wrangler `deploy --dry-run` succeeds. `wrangler whoami` succeeds, but secret upload/deploy from this non-interactive environment requires `CLOUDFLARE_API_TOKEN`, which is not configured. No secrets were uploaded and the Worker was **not deployed**. `TOUCHLINE_STATS_WORKER_URL` remains unset locally until deployment. The SportMonks key authenticates and league discovery worked, but the tested fixture route returned HTTP 404; a live fallback result remains **NOT VERIFIED**.

When Firebase Arena callables are unavailable, Arena now has a clearly labeled local practice mode. Predictions save only to the current device; a quiz uses real Football-Data.org results for the chosen favorite. Practice mode grants no points or XP. Check-in, authoritative points, global leaderboard, inventory, and purchases remain unavailable until Firebase Functions are deployed and verified. Item purchases stay disabled in both client and server.

Expired match and standings cache is no longer rendered after an API error. A response cached within its normal freshness TTL remains usable; after expiry, the page shows the request error/empty state rather than stale league or match values.

No Google Cloud billing account access was available to create or inspect a budget. The project remains recorded as Spark, and Cloud Functions deployment remains blocked pending an owner-authorized billing plan. No billing was enabled. See `docs/PRODUCTION_COST_CONTROLS.md` for the alert thresholds and routine monitoring procedure.
