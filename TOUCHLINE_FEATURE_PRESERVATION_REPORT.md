# TOUCHLINE — Feature Preservation Report

**Date:** 2026-12-13  
**Status:** PASS for existing tested behavior; live network/device evidence remains open.

## Preserved behaviors

| Feature | Preservation evidence | Status |
| --- | --- | --- |
| Home dashboard and `Semua`/competition selection | Existing Home builder, API grouping, and selector tests retained. | PASS for widget/mock scope |
| Match Center dates, competitions, status filters, grouping, match detail navigation | Existing page/service/model tests retained; match-row detail navigation passes. | PASS for widget/mock scope |
| Competitions, standings, schedules/results, teams, scorers | Existing API/model and page behavior retained; phone standings layout exposes all requested statistics. | PASS for static/widget scope; live API NOT VERIFIED |
| Team logos and details | `TeamLogo` network/error/initials fallback remains; team detail sheet is now scrollable and logos have image semantics. | PASS for fallback/navigation tests; live crest requests NOT VERIFIED |
| Team/competition favorites | `FavoriteStore` and `LocalStore` contracts untouched; existing persistence test passes. | PASS |
| API cache, TTL, stale fallback, rate limit, retries, error mapping | `FootballApi` fetch policy unchanged; new `competitions()` uses the same `_get` cache/rate/error path. Existing transport/error tests pass. | PASS for mock tests; live behavior NOT VERIFIED |
| Light/dark/system themes and settings | Existing theme-state behavior remains. Semantic palette added; narrow selector stacks vertically. | PASS for theme test; browser light/dark inspection completed |
| Loading, empty, errors and navigation | Existing patterns/routes retained; Search adds explicit validation, loading, empty, error, partial failure, and navigation. | PASS for mock/widget scope |
| Search | Added after the audit found no baseline implementation. Uses the API's competitions, teams, and matches resources; matches are searched for a chosen local date. | PASS for deterministic mock coverage; live API NOT VERIFIED |

## Scope gaps retained

- Saved match IDs remain unsupported; current Favorites lists club/competition selections and derives fixtures from favorite clubs.
- Match search is limited to the selected day, and club/match results search the six configured competitions. Competition search can list other competitions accessible to the account, but only the configured six can open the in-app Competition screen.
- Search queries currently run only after explicit submit and one category at a time. Existing client-side rate limiting remains in force.
- Search/API calls compile with the build-time token mechanism. Public deployment still requires a server-side proxy; this redesign does not embed a token.

## Regression evidence

- `flutter analyze`: PASS, no issues.
- `flutter test`: PASS, 33 tests.
- `flutter build web --release`: PASS.
- Release Web screen visually checked in a narrow viewport in light/dark mode. Android device/emulator QA: BLOCKED. Authenticated API: NOT VERIFIED.

See `TOUCHLINE_FEATURE_INVENTORY.md` for the full source-backed inventory and `TOUCHLINE_REGRESSION_TEST_REPORT.md` for executed test scope.
