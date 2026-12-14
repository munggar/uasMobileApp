# TOUCHLINE Stage 5.1 — Team Logo Fix

## Result

- **PASS** — API crest fields are retained in `Match`, `Team`, `Standing`, and `Scorer` models. Match detail also retains the competition code used for the central display-name mapping.
- **PASS** — A shared `TeamLogo` handles loading, absent/invalid URLs, raster decode failures, and SVG parse/network failures. It sizes logos consistently and uses `BoxFit.contain`; fallback initials use the club name and TOUCHLINE colors.
- **PASS** — Shared component is used in featured matches, match rows, match detail, standings, team lists/details, scorers, and favorite clubs.
- **NOT VERIFIED** — Authenticated API crest fields and logo rendering against a live match response. No API key was present in this environment.
- **BLOCKED** — Screenshot inspection of the launched browser page. Flutter Web started in Chrome, but desktop UI inspection could not safely establish the active URL; no screenshot was taken.

## Cause and correction

Football-Data.org v4 documents `homeTeam.crest` and `awayTeam.crest` in match responses and `team.crest` in team resources. The documented match example includes SVG crest URLs, while some clubs use PNG. The previous `_Crest` and standings image path used `Image.network` for every URL, so Flutter's raster decoder could not render SVG files; null URLs and image errors also produced only a generic shield. See the [official Match resource](https://docs.football-data.org/general/v4/match.html) and [Team resource](https://docs.football-data.org/general/v4/team.html).

`TeamLogo` now chooses the platform-appropriate loader:

- Android and other native targets render `.svg` with `flutter_svg` and other supported raster crests with `Image.network`.
- Web uses Flutter's `WebHtmlElementStrategy.fallback`, which can display cross-origin image URLs in an HTML image when byte fetch is blocked by CORS. A read-only request to a documented crest URL returned HTTP 200 with `image/svg+xml` and no `Access-Control-Allow-Origin` header, so this fallback addresses the observed browser restriction. See [Flutter Image.network](https://api.flutter.dev/flutter/widgets/Image/Image.network.html).
- Loading shows a small progress indicator. Empty or invalid URLs and loading/decode errors show two initials in the shared neutral badge. No crest URLs are invented.

The API model audit covers `homeTeam.crest`, `awayTeam.crest`, `team.crest`, team-list `crest`, and `scorer.team.crest`. The football-data match list endpoint remains `/competitions/{code}/matches`; match detail remains `/matches/{id}`.

## Tests

- **PASS** — Model tests parse crest URLs for match, team, standings, and scorer data and tolerate missing crest fields.
- **PASS** — Widget tests cover missing crest fallback and an image decode failure.
- **PASS** — `flutter analyze` and the full `flutter test` suite are recorded in `STAGE_5_1_UI_REFINEMENT_REPORT.md`.

## Remaining evidence

Live logo loading and cross-origin rendering on a real browser response remain **NOT VERIFIED** because the API key was not configured. Android visual QA is **BLOCKED** because no emulator/device is connected. Widget tests verify deterministic fallback behavior without external network access.
