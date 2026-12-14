# TOUCHLINE — Redesign Plan

## Audit gate

This plan follows the read-only technical and UI/UX audits. It is intentionally incremental; each stage is a complete, reviewable vertical slice. Preserve API, cache, and favorite contracts unless a separate decision is documented. Do not start by replacing the app or applying one global redesign pass to every screen.

## Direction

- **Product feel:** premium football editorial with match-center precision. Fixtures, scores, table position, status, and competition identity remain the visual content; decorative dashboard widgets remain secondary.
- **Current identity to retain:** warm paper `#F2F0E8`, pitch green `#153D32`, lime `#C7E36A`, burnt coral `#D96B46`, deep ink `#1C2621`, and dark background `#101A16`; Space Grotesk + DM Sans; thin dividers and restrained surfaces.
- **Design dials:** information density medium-high; editorial hierarchy high; ornament low; shape language compact/square with selective soft corners; color concentrated in pitch/live/points states; motion brief and reduced-motion aware.
- **Responsive rule:** phone-first data hierarchy, bounded centered content on wide screens, horizontal scrolling only where it remains discoverable and usable. Text scaling and landscape are acceptance conditions, not afterthoughts.

## Staged implementation

### Stage 1 — Design tokens and shared football primitives

- Audit current hard-coded colors/spacing/type roles; introduce semantic theme tokens only where they remove proven drift.
- Define reusable match identity/score/status and competition section contracts; preserve `TeamLogo` and reduced-motion wrappers.
- Add focused theme/semantics/widget tests before changing layouts.
- **Gate:** light/dark semantic colors and core primitives render in existing screen tests; analyzer and full tests pass.

### Stage 2 — Home Dashboard

- Refine featured match, compact all-competition grouping, standings preview, date/freshness context, loading/error/empty states.
- Add max-width behavior for wide web and validate phone-width selector/content hierarchy.
- Keep all existing refresh/cache/API actions.
- **Gate:** mocked Home widget tests for loading, populated, empty, partial error, individual competition, and “Semua”; screenshot review at narrow phone and desktop.

### Stage 3 — Match Center

- Design a compact date/competition/status control hierarchy and grouped sections; emphasize live status and score without losing full names or kickoff time.
- Preserve local-date filtering and grouped partial failures/retries.
- **Gate:** tests for status/date/individual/all selection, actual fixture rendering, horizontal controls and text scaling; narrow and landscape screenshot review.

### Stage 4 — Competition, standings, schedule, and scorers

- Refine competition header and tab navigation as distinct from shell navigation.
- Rework standings for phone scanability while retaining all requested columns and making all fields reachable; compare desktop and phone patterns.
- Refine teams/scorers rows, empty/error/restricted states, favorite actions.
- **Gate:** API mock tests for each tab and layout evidence at phone/wide sizes.

### Stage 5 — Match detail and team detail

- Establish scoreline/status/time/competition hero hierarchy, then goals/venue/matchday. Improve team modal/sheet scrolling and safe-area behavior.
- Preserve route identity and all existing facts; show cache time only when available.
- **Gate:** detail fixtures covering scheduled/live/finished and sparse responses; navigation/back and sheet semantics tests.

### Stage 6 — Favorites and Settings

- Clarify favorite club/competition organization and derived fixture section; refine theme/cache controls and clear-cache feedback.
- Search now uses explicit, category-scoped API queries for clubs, competitions, and matches. Do not label derived club fixtures as saved match favorites.
- **Gate:** persistence, empty/populated state, theme, cache clear, and navigation tests.

### Stage 7 — Accessibility, motion, and release verification

- Check semantics, focus, touch target sizes, text scale, RTL, contrast, insets, compact/tablet widths, landscape, reduce motion, and list performance.
- Run `flutter analyze` and full `flutter test` after each significant slice; run authenticated API checks only with locally configured credentials and never report the value.
- Capture actual Chrome and Android screenshots when an emulator/device is available. Keep environment-blocked items labeled BLOCKED/NOT VERIFIED.

## Known decisions and constraints

1. **Search:** the user selected clubs + competitions + matches via API. It is implemented with `/competitions`, `/competitions/{code}/teams`, and `/competitions/{code}/matches`. Club/match search covers the six configured leagues; match search has a selectable local date. The current service filters returned endpoint lists because it has no global query endpoint.
2. **Saved match favorites:** absent as persistent match IDs. The existing Favorites screen derives current fixtures from favorite clubs. Do not change storage or label until the product behavior is agreed.
3. **API key:** local `--dart-define-from-file` is build configuration, not a secret boundary. Public deployment requires a server-side proxy; no redesign should expose or hardcode the token.
4. **Device QA:** no Android emulator was available during audit. Visual acceptance needs a connected phone or configured emulator.
5. **Repository metadata:** no `.git` metadata was found at the project root, preventing a normal diff/branch review.

## Implementation status — 2026-12-13

| Stage | Delivered | Verification | Status |
| --- | --- | --- | --- |
| 1 — Tokens and shared football components | Semantic light/dark palette and spacing; responsive shell navigation; freshness/logo semantics; status-aware match row. | `flutter analyze`; full `flutter test`; 320/390/1440 px shell viewport test. | PASS |
| 2 — Home | Responsive masthead, Search action, centered max-width content, themed featured/error state and cache freshness. | Release web page visually inspected at a narrow viewport. No API key was passed to this build. | PASS; live API NOT VERIFIED |
| 3 — Match Center | Status badges and score emphasis; existing date/competition/status filters and grouped results retained. | Grouping/status tests and full suite. Live fixture screenshots not captured. | PASS for widget scope; live data NOT VERIFIED |
| 4 — Competition and stats | Phone standings layout exposes all requested columns; wide layout retains DataTable; themed team/scorer rows and freshness. | Full suite and analyzer. | PASS for widget scope; device QA BLOCKED |
| 5 — Match/team detail | Theme-aware score hero; scrollable team sheet; logo semantics. | Existing navigation and logo fallback tests. Populated API screenshots not run. | PASS for covered tests; full visual QA NOT VERIFIED |
| 6 — Search, Favorites, Settings | New API-backed Search; favorite behavior retained; narrow theme selector stacks vertically. | Mock Search test covers all categories; favorite/theme tests remain green. | PASS for widget scope |
| 7 — Accessibility and release verification | Reduced-motion behavior retained; compact/wide shell test; Web release artifact built and inspected. | Analyzer clean; 33 Flutter tests pass; `flutter build web --release` succeeds. Chrome debug attach fails at DWDS; no Android device/emulator. | PARTIAL; device/live checks BLOCKED/NOT VERIFIED |

The plan is partially implemented; these results do not establish full device acceptance. Landscape, large text, RTL, contrast measurement, Android screenshots, and authenticated API data remain outstanding.

## Definition of done per stage

- Preserve implemented inventory behavior and real API sources.
- New/changed interactive behaviors have deterministic widget or model tests.
- `flutter analyze` and `flutter test` pass; no failures are hidden by deleting tests or loosening assertions.
- Screens have explicit loading, empty, error, retry where applicable, and cached/fresh presentation states.
- Both themes and reduced motion are reviewed; claims distinguish static/widget evidence from device/live API evidence.
- Update the final redesign, visual QA, regression test, and feature preservation reports with actual outcomes.
