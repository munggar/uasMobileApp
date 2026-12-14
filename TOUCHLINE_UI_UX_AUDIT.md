# TOUCHLINE — UI/UX Audit

## Evidence and confidence

This is a source-backed heuristic review, not a claim of complete device visual QA. Existing widget tests cover app startup, Home’s missing-key state, settings theme selection, Match Center selector/status rendering, favorite persistence, motion, and match-detail navigation. The prior conversation includes a desktop browser screenshot; it shows the current dark Home page at 1920×1080. The project’s reports also record that Android screenshot QA has been blocked by unavailable hardware/emulator. The automated mobile audit produced heuristic review prompts only (30), not deterministic failures.

## Product and interaction model

TOUCHLINE is an Indonesian football companion using football-data.org v4. The shell presents five bottom destinations: Home, Match Center, Competitions, Favorites, and Settings. The major data tasks are selecting competition/date/status, reviewing grouped fixtures and standings, opening match/team details, and saving favorites.

## Screen-by-screen findings

| Screen / flow | Current user job and behavior | Audit findings | Confidence |
| --- | --- | --- | --- |
| Home Dashboard | `HomePage` selects all or one competition, shows a featured fixture, match list, standings preview, and favorite summary. Pull-to-refresh refreshes match queries. | Strong editorial content exists, but multiple home sections, selectors, last-updated labels, empty states, and calls live in one large builder. Featured/preview hierarchy and vertical density need a deliberate compact/mobile and wide-screen pass. On the supplied 1920px screenshot, content spans nearly full width and leaves large horizontal whitespace within content rows; verify and define a max content width for desktop. | Static + user screenshot; responsive behavior remains heuristic. |
| Match Center | Horizontal date, competition, and Upcoming/Live/Finished selectors; per-competition grouped cards, time and last-updated metadata. | The controls are stacked horizontal strips in a `Column`; match results occupy `Expanded`. Test covers labels and selector presence, not actual selection with fixture data or narrow-screen interactions. Review grouping hierarchy, dates, and status contrast at phone widths. | Static + widget test; visual states heuristic. |
| Competition Explorer | One selected competition; tabs for standings, schedule, clubs, and top scorers. | Selector and four section views share a long conditional widget tree. Standings use a horizontally scrollable `DataTable` with eight columns, creating a likely mobile horizontal-navigation burden (heuristic; no device overflow was demonstrated). | Proven structure; usability impact heuristic. |
| League Standings | Position, crest, club, MP/W/D/L/GD/PTS. | Data is present and horizontally scrollable; row emphasis, movement/relegation zones, and compact mobile prioritization are not evidenced. | Static review. |
| Match Schedule / Results | Competition schedule rendered using `MatchRow`, opening detail by match ID. | Shared row has team names/logos/time/score; dense layout should be verified at narrow width and large text scale. Upcoming/live/finished hierarchy is mainly text-based. | Static review. |
| Match Detail | Fetches a match by ID; shows competition, teams/crest, score, status, local kickoff, venue, matchday, goals, last-updated. | Contains core facts but uses a long `ListView` with generic `ListTile` sections; no timeline/progress hierarchy audit at device sizes is recorded. | Static review. |
| Team Detail | Modal bottom sheet with crest, club metadata, and website. | Team metadata is complete but presentation is a basic column/list-tile sheet; inspect height, safe areas, landscape, and scroll behavior. | Static review. |
| Top Scorers | Rank, player, team crest/name, goals/assists. | List state exists; no search/sort/filter or player detail route was found. Avoid implying these capabilities exist. | Static inventory. |
| Favorites | Persists competition and team favorites; displays current-day matches for favorite clubs. | “Favorite matches” are not independently persisted; current fixtures are derived from favorite clubs. No explicit remove-all/empty-state layout test exists. | Proven from source. |
| Search | User-requested inventory item. | No Search screen, text field, route, or search service existed in the Phase 1 baseline. A follow-up implementation now queries competitions, clubs, and date-scoped matches via API; see implementation evidence below. | Proven baseline absence; mock coverage PASS, live API NOT VERIFIED. |
| Settings | System/light/dark selector, cache clearing, data source details. | Theme switch is widget-tested. Cache clear is an async tile action; user feedback/confirmation and post-clear state are not covered by tests. | Static + partial widget test. |

## Implementation and follow-up evidence — 2026-12-13

Changes after the baseline audit:

- Phone shell retains the five bottom destinations; wide shell switches to a labeled NavigationRail and caps screen content at 1120 logical pixels.
- The Home masthead stacks on narrow widths and exposes a Search action. A real 320 px widget viewport initially exposed a 87 px masthead overflow; the layout was corrected and the 320/390/1440 px shell regression test now passes.
- Match rows now use semantic dividers and score emphasis; live, halftime, finished, postponed, and cancelled states receive compact, screen-reader-labeled status badges.
- Standings use a two-row phone card with position, crest, club, points, MP, W, D, L, and GD; wide screens retain the full table.
- Search now queries competition, team, and match endpoints through the existing `FootballApi`. It is deliberately explicit-submit, category-scoped, and date-scoped for matches.
- Freshness labels show the actual local time from a successful response or cache snapshot and distinguish cache data. No `DateTime.now()` fallback was added.
- Team detail sheets scroll on short viewports, and crests expose image semantics.
- Release web UI was visually inspected at the in-app browser's narrow ~318×495 viewport in both theme modes. Home shows the configured missing-key message. Settings theme options were changed to a vertical layout at this width after the horizontal labels wrapped. This is a browser screenshot review, not Android device QA.

Remaining visual evidence gaps: Android phone/tablet and landscape, large text scaling, RTL, keyboard navigation, contrast measurement, detailed team/match screen screenshots with API data, and live authenticated API behavior. These remain BLOCKED or NOT VERIFIED; widget tests do not imply device acceptance.

## Visual system audit

- **Existing identity:** warm paper `#F2F0E8`, pitch green `#153D32`, signal lime `#C7E36A`, burnt coral `#D96B46`, deep ink `#1C2621`, dark background `#101A16`; local Space Grotesk and DM Sans.
- **Current foundation:** Material 3 ThemeData, system/light/dark themes, NavigationBar, chips/segmented controls, editorial uppercase labels, thin separators, and reusable motion/team-logo widgets.
- **Refinement opportunity:** palette constants currently live in one small `Ball` class; there is no typed `ThemeExtension` for semantic surfaces, text roles, borders, live states, competition surfaces, or spacing. Some screen colors are hard-coded (including `Colors.grey` last-updated text and `Ball.green` section labels), which may drift in dark mode.
- **Typography:** global font family and a few heading styles are defined; many screens set text style locally. Scale behavior at Android large text settings has not been manually checked.
- **Shape/layout:** flat paper/green cards preserve the concept, but component corner, elevation, width, and spacing rules are not consistently centralized. This is an audit observation, not a blanket request for rounded cards.
- **Motion:** `EntranceMotion`, `PressMotion`, `AnimatedSwitcher`, `AnimatedContainer`, and theme transitions respect reduced motion in key places. Scroll performance under many rows is not profiled.

## Accessibility and responsive review

- Positive static evidence: `SafeArea`, Material buttons, `NavigationBar`, tooltips on some icon buttons, `MediaQuery.disableAnimationsOf`, and scrollable lists are used.
- Remaining review: scoreline semantics, selected states/labels on all competition/date controls, minimum touch-target measurements, focus order, text scaling, RTL, measured contrast, landscape/short-height layouts, tablet behavior, and keyboard navigation on Web.
- No screenshot, contrast measurement, semantics tree review, or Android device/emulator pass was executed in this audit. The automated prompts are heuristics only.

## Prioritized findings

1. **P1 — Screen ownership/coupling:** the main app’s presentation and flow are concentrated in `main.dart`. This makes a global redesign harder to test and risks regressions. Refactor by vertical screen slices, first creating shared tokens and component contracts, then moving screens without behavior changes.
2. **Resolved after audit — Search capability:** baseline lacked Search. The user selected all three categories; the feature is now mock-tested and implemented. Authenticated live results remain unverified.
3. **P1 — Responsive evidence gap:** Android is absent from device inventory; no compact phone, tablet, landscape, or scaled-text visual evidence exists. Schedule device QA before claiming responsive acceptance.
4. **Addressed for phone layouts — Dense standings table:** the eight-column DataTable remains on wide layouts; phones use compact entries with all requested statistics. Android device usability still needs visual validation.
5. **P2 — Theme semantics:** several colors are direct constants rather than role-based theme values; audit contrast and dark/light parity before consolidating semantic tokens.
6. **P2 — Favorites scope wording:** favorite matches are derived from favorite clubs’ current-day fixtures and not saved as match IDs. Either keep current behavior accurately labeled or design a separately persisted match favorite.
7. **P3 — Metadata/results density:** verify freshness labels, empty/error/retry spacing, score/status grouping, and six-group match density after the first screen plan.

## Recommended redesign acceptance evidence

- Keep every working navigation/data action connected to its existing API/service contract.
- Test screen behavior with stable mocked responses and explicit loading/error/empty states.
- Capture Chrome and Android screenshots at narrow phone, standard phone, and wide layouts; include light/dark and increased text scale.
- Review semantics and touch target sizes; profile only if the redesigned list/motion evidence shows a performance issue.
- Do not claim Search or persisted favorite matches until implemented and tested.
