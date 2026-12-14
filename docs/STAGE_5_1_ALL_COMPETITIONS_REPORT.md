# Stage 5.1 — All 12 Competitions

## Result

- **PASS** — The central registry now has all 12 required Football-Data.org codes, verified competition IDs, app display names, API names, and API emblem URLs.
- **PASS** — Home and Match Center expose `Semua` and all 12 competition filters in the requested order.
- **PASS** — Selecting `Semua` uses one real API request with Football-Data.org's multi-competition filter, then groups and sorts matches by competition and kickoff.
- **PASS** — Match Center can select a date range and retains Upcoming, Live, and Finished filters. Competition detail pages load the selected season's entire fixture/result list and expose API-provided historical seasons.
- **PASS** — Cup standings are consumed as multiple group tables where returned. The Euro (`EC`) standings tab is suppressed because the endpoint returned HTTP 404.
- **PASS** — Competition emblems use verified API emblem URLs; team crests remain separate. Broken/missing emblem URLs fall back to a generic trophy icon.
- **PASS** — API responses are cached by endpoint and season; identical requests are deduplicated. The global request limiter permits nine per minute and at most four concurrent requests, then observes `X-Requests-Available-Minute` and `X-RequestCounter-Reset` when the transport can read them.
- **PASS** — Empty array payloads for teams, standings, scorers, and matches are valid cache entries.

## Live API validation

Validated against Football-Data.org API v4 on **2026-12-14 (Asia/Jakarta)** with the configured local token. The token was not printed or added to the repository. `/competitions` returned HTTP 200, and `/competitions/{code}` plus the four data resources were queried for each code. See [UAS_ARIZAL_COMPETITION_COVERAGE_REPORT.md](UAS_ARIZAL_COMPETITION_COVERAGE_REPORT.md) for response codes, counts, season dates, and emblem URLs.

The all-competition date-filtered endpoint was also queried directly with all 12 codes and returned **HTTP 200 with 29 fixtures** over 2026-12-13 through 2026-12-14. The app implementation uses the same API resource and groups entries using `match.competition.code`.

The API's current names differ from requested app labels for PD (`Primera Division` → `La Liga`), ELC (`Championship` → `EFL Championship`), and EC (`European Championship` → `UEFA European Championship`). The API name and ID remain preserved in the API model; only the centralized display label uses the required name.

## Request behavior

`FootballApi.matchesForCompetitions` uses the API's documented `competitions` filter for multi-competition requests, so Home and Match Center do not fan out 12 match requests on each visit. A single selected competition uses its competition-scoped resource. The request queue preserves the existing 9/minute safety margin below the free-plan limit, caps in-flight calls at four, and reuses memory/persistent snapshots. The app does not poll in the background.

Competition detail tabs use `GET /competitions/{code}` for season metadata, then `season=<start year>` in fixture, team, standings, and scorer cache keys/requests. Match Center supports a local-device date range; the API date query is expanded to UTC day boundaries and results are filtered back into the selected local range.

## Tests

- **PASS** — Registry codes, order, API IDs, emblems, and unsupported Euro standings are asserted.
- **PASS** — A mock transport confirms that all 12 match filters produce one grouped API request with real-response parsing for stage, group, scores, and emblem data.
- **PASS** — Historical date-range request construction and season query are covered through mock transport.
- **PASS** — Cache reuse, request deduplication, global request failure visibility, search coverage, filter scrolling, and existing regressions pass.
- **PASS** — `flutter analyze` reports no issues; `flutter test` passes all 39 tests.

## References

- [Football-Data.org Competition resource](https://docs.football-data.org/general/v4/competition.html)
- [Football-Data.org Match resource and filters](https://docs.football-data.org/general/v4/match.html)
- [Football-Data.org Team resource](https://docs.football-data.org/general/v4/team.html)

## Remaining limits

- The Euro standings endpoint is unsupported for this authorized token (`HTTP 404`), so the app intentionally omits that tab.
- Emblem metadata URLs were verified in API payloads; image rendering still depends on the device's access to the image host.
- Live payloads and package entitlements may change. The report records this validation snapshot, not a permanent guarantee.
