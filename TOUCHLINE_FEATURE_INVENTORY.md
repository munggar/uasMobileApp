# TOUCHLINE — Feature Inventory

This inventory distinguishes **implemented** behavior from features named in the redesign brief but not found in the existing app source. Status is based on `lib/`, tests, and available reports; it does not upgrade mock coverage to live API verification.

| Feature | Current implementation | Evidence / notes | Status |
| --- | --- | --- | --- |
| Home dashboard | Featured match, Home competition selector (`Semua` + six leagues), grouped match preview, standings preview, favorite summary, refresh. | `HomePage`, `FootballApi.matchesForCompetitions`, `FootballApi.standings`; widget test verifies selector labels. | Implemented; API live not verified. |
| Match Center | Device-local date selector, all/individual competition chips, Upcoming/Live/Finished filter, grouped matches, detail navigation. | `MatchPage`, `filterAndGroupMatches`; model/service/widget tests. | Implemented; live data not verified. |
| Competition selection | Central six-code configuration with full labels; Home, Match Center, explorer selectors. | `core/config/competitions.dart`. | Implemented. |
| League standings | Competition TOTAL table, rank/crest/club/MP/W/D/L/GD/PTS. | `_StandingsTable` now renders all stats in a compact phone card and the full table on wide layouts. | Implemented; widget viewport test, Android visual QA not verified. |
| Match schedule/results | Competition schedule and daily date-filtered match cards with local kickoff, status, scores, logos. | `FootballApi.matches`, `MatchRow`; compact live/HT/FT/postponed/cancelled status labels. | Implemented; mocked parser/UI tests. |
| Match detail | Match by API ID, competition, score/status, local date-time, venue/matchday, goals. | `MatchDetailPage`; navigation widget test. | Implemented. |
| Team details | Team list and modal details (name, crest, short name, TLA, country, founding year, venue, website); team favorites. | `CompetitionPage`, `TeamDetailSheet`, `TeamLogo`. | Implemented; visual QA not device-tested. |
| Team logos | Shared loading/error/null handling; SVG/native and web image fallback; initials fallback. | `TeamLogo`; parser/decode/fallback widget tests; Stage 5.1 report. | Implemented; live crest request not verified. |
| Top scorers | Competition scorer list with team crest and goals/assists; restricted-plan response surfaced. | `FootballApi.scorers`, `Scorer`, Competition tab; 403 mock test. | Implemented subject to API package entitlement. |
| Favorite teams/competitions | Persistent team JSON and competition keys using SharedPreferences; can open current-day matches for favorite clubs. | `FavoriteStore`, `LocalStore`; persistence tests. | Implemented. |
| Favorite matches | No match-ID favorite store/action found; current club fixtures are derived rather than saved. | Full source search and `FavoriteStore` model. | Not implemented as an independent feature. |
| Search | Search screen with Clubs, Competitions, and Matches scopes. User submits a two-character query. Club search reads team lists for the six configured leagues; competition search uses `/competitions`; match search uses `/matches` on a selected local date. Results open team details, match details, or a supported competition tab. | `SearchPage`, `FootballApi.competitions/teams/matches`; deterministic mock widget test verifies all three result scopes. Search uses the existing cache, limiter, auth, and failure handling. | Implemented; mock tests PASS. Live API NOT VERIFIED. Matches are date-scoped. Competition results outside the six app-supported leagues are visible but cannot open a competition tab. |
| Persistent API cache | Payload/timestamp stored in SharedPreferences. | `LocalStore.readCache/writeCache`. | Implemented. |
| Cache TTL | Endpoint TTLs plus extended TTL for all-finished match lists. | `FootballApi._effectiveTtl`. | Implemented; exact boundaries have API service tests. |
| Stale fallback | Returns stale persistent payload after fetch failure, if present. | `FootballApi._load`; test checks stale standings. | Implemented. |
| Rate limiting / retry | Client sliding window, queued requests, 429 cooldown, bounded timeout/5xx retry. | `FootballApi._acquireRequestSlot/_fetch`; 429/timeout tests. | Implemented; rate-limit stress not device-tested. |
| Error states | Typed messages for configuration, auth, restricted plan, 429, timeout, network/CORS, status, malformed response. | `ApiFailureKind`; mock transport suite. | Implemented. |
| Theme and settings | System/light/dark; cache clear. | `TouchlineApp`, `SettingsPage`; narrow settings theme selector stacks vertically under 380 px; both themes visually reviewed in browser. | Implemented; manual contrast measurement and Android QA pending. |
| Navigation | Five shell tabs, pushed match detail, team modal sheet. | `Shell`, `_openMatch`, `showModalBottomSheet`; match detail test. | Implemented. |
| Motion | Entrance, press, switcher, selector and theme transitions; reduced-motion check in shared wrappers. | `shared/widgets/motion.dart`, main screen code; tests cover reduced motion. | Implemented; scrolling performance unprofiled. |
| API credentials | Build-time `FOOTBALL_DATA_API_KEY`, never logged by service. | `FootballApi` constructor and security docs. | Local development supported; public client secret not secure. |

## Regression contract for redesign

Redesign changes must preserve every **Implemented** row above. Independently persisted match favorites remain absent: current match lists are derived from favorite clubs. None of the live API-dependent rows should be reported as live verified unless run with a valid key and captured response evidence.
