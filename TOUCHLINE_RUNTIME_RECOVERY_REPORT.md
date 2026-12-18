# TOUCHLINE runtime recovery report

**Date:** 18 December 2026
**Overall status:** PARTIALLY VERIFIED — production deployment is still blocked

## Changes completed

- The Home standings cards and match endpoints no longer fall back to expired cache after an API request fails. Fresh cache inside the endpoint TTL still works. Expired standings, match lists, match details, head-to-head, and team match history now surface the API error instead of old values.
- Migrated Flutter Material imports to the official `material_ui` package required by Flutter 3.50, so the analyzer no longer exits with SDK deprecation infos.
- Added an authenticated Cloudflare Worker for allowlisted Football-Data.org API routes and match statistics. It verifies Firebase ID tokens, applies CORS and an IP request cap, hides provider keys, and uses API-Football followed by SportMonks only when a uniquely matching fixture and real paired statistics are returned.
- Flutter's Football-Data transport and match-statistics repository can use the same Worker URL. `run_touchline_web.ps1` starts a loopback Worker adapter when no deployed Worker URL is configured; provider keys stay in ignored `api_keys.local.json` and never enter Dart defines.
- Arena retains Firebase as its authoritative backend. When Firebase callables are unavailable, prediction practice is saved only on device, and club quiz practice is built from actual Football-Data.org results. Practice awards no XP or points. Cloud check-in, server-scored points, global leaderboard, cloud inventory, and purchases still require deployed Firebase Functions. Reward purchases remain explicitly disabled in the app and callable.
- Firebase Functions global maximum is two instances. This caps concurrent instances; it is not a monthly billing cap.

## Live checks

- A real Football-Data.org request through the Worker source returned HTTP 200 and Premier League standings.
- A real finished-match statistics lookup returned `unsupported_plan`; no statistics were displayed or fabricated. API-Football does not include the target 2026 season, and the configured SportMonks fixture route was previously observed returning HTTP 404.
- The loopback Worker returned HTTP 401 without a Firebase token and HTTP 204 to an allowed localhost CORS preflight.
- Wrangler `deploy --dry-run` compiled the Worker successfully. `wrangler whoami` succeeded, but secret upload/deploy in this non-interactive environment required `CLOUDFLARE_API_TOKEN`, which is not configured. No Worker secrets were uploaded and no production Worker was deployed.
- Firebase Functions remain undeployed: the project is recorded as Spark and the Cloud Functions API returned `SERVICE_DISABLED`. No billing was enabled.
- Google Cloud budget alerts were not created because this environment has no Cloud Billing/GCloud management access. See `docs/PRODUCTION_COST_CONTROLS.md` for the owner setup steps.

## Verification results

| Check | Result |
|---|---|
| Flutter tests | PASS — 71 tests |
| Firebase Functions Node tests | PASS — 12 tests |
| Cloudflare Worker Node tests | PASS — 9 tests |
| Functions lint | PASS |
| `flutter pub get` | PASS — dependencies resolved; newer versions remain outside current constraints |
| `flutter analyze --no-pub` | PASS — no issues found |
| Flutter Web build | PASS — `build/web` produced |
| Wrangler Worker dry run | PASS |
| `git diff --check` | PASS |
| Flutter device discovery | PASS — Windows, Chrome, and Edge detected; no Android emulator/device detected |
| Android/visual QA | NOT VERIFIED — no Android device/emulator; Web build was compiled but not manually exercised through authenticated screens in this pass |
| Live Worker deployment and Firebase-token provider request | BLOCKED / NOT VERIFIED |
| Cloud Functions Arena transactions | BLOCKED / NOT VERIFIED |
| Google Cloud budget alerts | BLOCKED |

## To reach production operation

1. Authenticate Wrangler for non-interactive secret writes/deploy using a Cloudflare token in the local process environment. Do not share it in chat. Add the three provider values to Worker Secrets only after rotating any credential still exposed in old Git history or builds.
2. Deploy `cloudflare/stats-worker`, set `TOUCHLINE_STATS_WORKER_URL` in ignored `api_keys.local.json`, then verify live API calls using a signed-in Firebase session.
3. For full Arena services, the project owner must enable an approved billing plan that supports Firebase Cloud Functions and Secret Manager. Create the alerts-only monthly budget first, then deploy Functions and verify check-in, quiz scoring, leaderboard, inventory, and transactions. Purchases remain locked until that verification passes.
