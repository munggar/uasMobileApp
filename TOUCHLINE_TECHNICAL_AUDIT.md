# TOUCHLINE — Technical Audit

**Audit scope:** read-only Phase 1 review of the existing Flutter project at `C:\SMT 5\Mobile App\apk2\project_uas`. No application source was changed for this audit.  
**Environment observed:** Flutter 3.47.5, Dart 3.13.4, Windows host; runnable targets Windows, Chrome, and Edge. No Android emulator was configured.

## Project structure

| Area | Current ownership |
| --- | --- |
| `lib/main.dart` | Theme setup, shell/navigation state, Home, Match Center, Competition Explorer, Match Detail, Team Detail sheet, Favorites, Settings, shared presentation widgets, and error/loading states. It is approximately 1,900 lines and is the primary UI coupling point. |
| `lib/core/config` | Central palette (`Ball`) and six competition codes/names. |
| `lib/data/models` | Typed parsers for match, team, scorer, standings, API failures, and grouped match results. |
| `lib/data/services` | `FootballApi`, conditional platform transport, `LocalStore`, request/cache policy. |
| `lib/features/favorites` | `FavoriteStore` (`ChangeNotifier`) and persistent favorite state. |
| `lib/shared/widgets` | `TeamLogo` and motion wrappers. |
| `test` | Widget/model/API service regression suites in `widget_test.dart`, `stage_two_test.dart`, `stage_5_1_test.dart`. |
| `android`, `ios`, `web`, `windows`, `macos`, `linux` | Flutter platform projects; generated/build output is excluded from this audit. |

No repository Git metadata was present at the inspected project root, so a Git diff/working-tree baseline could not be recorded.

## Architecture, state, and navigation

- **State:** no Riverpod, Bloc, or equivalent dependency. `Shell` owns selected tab, Home competition, Match Center competition/status, and date; `FavoriteStore` uses `ChangeNotifier`; most pages otherwise keep local state.
- **Navigation:** Material 3 `NavigationBar` switches five shell tabs. Match detail uses `Navigator.push`; team detail uses a modal bottom sheet. There is no separate route table or deep-link layer.
- **Feature boundary:** data, transport, and favorites have separate modules, but screens and shared widgets are coupled in `main.dart`. Only Favorites currently has a dedicated feature folder.
- **Theme:** `TouchlineApp` uses Material 3, system/light/dark modes, local Space Grotesk and DM Sans fonts, and central palette constants.

## API integration and security

- `FootballApi` defaults to `https://api.football-data.org/v4`, reads `FOOTBALL_DATA_API_KEY` via `String.fromEnvironment`, and accepts injectable transport/storage for tests.
- Platform transport is conditional: Web uses `window.fetch` from `package:web`; native uses `dart:io` `HttpClient`; unsupported platforms use a stub.
- Requests are bodyless GETs with `Accept: application/json` and `X-Auth-Token`. The API service does not print the token. The web token is still compiled into a client bundle when configured; it must not be treated as secret for public deployment. A backend proxy is the production-safe boundary.
- Error mapping distinguishes missing configuration, 401, 403/package restrictions, 429, timeout, socket/network, browser CORS-or-network, malformed JSON, and server errors. Browser Fetch intentionally cannot distinguish CORS from several underlying network failures.
- **Live API evidence:** not part of this audit run. Existing Stage 5/5.1 documentation records prior missing-key runs. No authenticated response is claimed here.

## Cache, rate limiting, and retry

- `LocalStore` persists API payloads and saved timestamps in SharedPreferences under versioned keys; favorites and restricted endpoint routes are persisted separately.
- `FootballApi._get` deduplicates simultaneous requests by path, checks in-memory then persistent cache, applies endpoint TTLs, and returns stale valid cached payloads after fetch failure.
- TTLs currently include 15 minutes for matches/details, 45 minutes for standings, 24 hours for teams, and six hours for scorers; completed match responses can receive a longer effective TTL.
- A process-local sliding request window admits at most nine requests per minute and queues excess requests. HTTP 429 blocks new fetches for 30 or 60 seconds depending on the response header. Timeout and HTTP 5xx retry are bounded; server errors use exponential 1/2 second waits.
- “Semua” loads six competition endpoints through the shared service, so cache, pending-request deduplication, queue, and rate-limit rules are reused. There is no periodic polling.
- Current cache storage is SharedPreferences JSON; capacity/eviction behavior and multi-isolate coordination are not implemented. This is adequate for the current small dataset but should be treated as a scaling limit.

## Models and data contracts

- `Match.fromJson` reads `id`, `utcDate`, `status`, competition name/code, home/away names and crest URLs, full-time score, matchday, venue, and goals.
- `Team.fromJson`, `Scorer.fromJson`, and `Standing.fromJson` map their endpoint-specific `crest` nesting instead of assuming one universal response shape.
- Model defaults are defensive for nullable API fields. Status predicates classify live and finished matches; upcoming filtering is implemented in `competition_matches.dart`.
- Device-local date display uses parsed UTC kickoff values converted with `toLocal()`. Match query construction spans the selected local calendar day and client-filters results back to that local day.

## Baseline verification

- `flutter analyze`: **PASS**, no issues found (68.2 seconds on this host, including Flutter startup/package-lock delay).
- `flutter test`: **PASS**, all 31 tests passed.
- `flutter devices`: Windows, Chrome, and Edge detected. `flutter emulators`: **BLOCKED**, no emulator sources/AVD available.
- The full mobile audit script ran with `--profile full`. It emitted 30 heuristic review entries and no proven deterministic findings. Most generic entries were file-level accessibility/adaptive review suggestions, including non-UI files; they are not test failures and should not be treated as 30 independent defects.
- No Android build, real device, authenticated live API request, text-scale, RTL, or manual screenshot pass was run as part of this read-only audit.

## Technical risks to address during implementation

1. `main.dart` combines all primary screens and many unrelated presentation primitives. Redesign work should extract cohesive screen/widget modules gradually, without changing the service contract.
2. Build-time API token handling is convenient for local development but exposes a shared key in public web/APK artifacts. Keep this limitation explicit; do not add a key to checked-in files.
3. `FutureBuilder` screen requests are constructed from `build`; service dedup/cache reduces network repetition, but a later screen refactor should give asynchronous state stable ownership and explicit retry behavior.
4. SharedPreferences cache has no explicit size bound or schema migration beyond the key version. Preserve current behavior during visual changes; persistence redesign is a separate technical decision.

## Scope boundary

This audit does not change the API, cache semantics, credentials, package versions, or application UI. Visual audit findings and the staged UI plan are in `TOUCHLINE_UI_UX_AUDIT.md` and `TOUCHLINE_REDESIGN_PLAN.md`.

## Post-audit implementation evidence — 2026-12-13

The read-only statements above describe the Phase 1 baseline. The following changes were made after that baseline:

- Added `TouchlineTheme` semantic colors and spacing tokens, responsive shell navigation (bottom bar on phone, rail on wide screens), and a centered content width.
- Added a Search screen backed by the API's `/competitions`, `/competitions/{code}/teams`, and `/competitions/{code}/matches` resources. Match search is date-scoped; club and match search fan out over the six competitions configured in the app. Search queries are submitted explicitly and use the existing API cache, rate limiter, and failure mapping.
- Added an API competition model/parser and visible status labels in match rows. The standings table now uses a compact phone presentation with all requested statistics available without horizontal scrolling.
- Made team detail content scrollable, gave team logos image semantics, and made freshness labels reflect the API/cache timestamp and cache/fresh state.
- `flutter analyze`: PASS; full `flutter test`: PASS, 33 tests. `flutter build web --release`: PASS, output in `build/web` (compiled `main.dart.js`: 2.73 MiB).
- A browser loaded the release bundle and displayed Home, Search, and Settings in a narrow viewport; light and dark theme controls were visually checked. Live API data was not requested in this run, and authenticated integration remains NOT VERIFIED.
- `flutter run -d chrome --web-port 80` did not attach to Chrome: Flutter reported an `AppConnectionException` while opening its debug service, followed by a missing incremental dill file. The release bundle was separately served as static web content and rendered. No Android device/emulator was available for device QA.

The architecture remains centered in `lib/main.dart`; extraction into screen modules and Android visual QA are still future work. These results supplement rather than rewrite the audit baseline.
