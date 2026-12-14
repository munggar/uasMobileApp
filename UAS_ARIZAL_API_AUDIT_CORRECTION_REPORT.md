# UAS Arizal API Audit Correction Report

Tanggal audit: 14 Desember 2026

## API integrity

- Football-Data.org remains the real API source for matches, standings, teams, scorers, competition metadata, and crest URLs.
- The app does not contain hardcoded match scores, fixture rows, standings, scorer lists, or team names as API replacements.
- Failed responses return Indonesian API failure states and may use persisted stale cache only with cache metadata.
- EC/UEFA European Championship keeps standings disabled because its standings endpoint is not manufactured by the application.

## Request optimization

- `matchesForCompetitions()` already uses `/v4/matches?competitions=...&dateFrom=...&dateTo=...` for multi-competition loads.
- Home and Match Center use the combined method for all-competition views.
- Club search now loads teams in batches of three instead of all twelve concurrently, while preserving persistent cache and in-flight deduplication.
- Search presents progressive batch results and reports partial failures.
- Global local limiter remains 9 requests per minute with a four-request concurrency ceiling. Provider quota headers can block repeated calls after a 429 or exhausted quota.
- Home and the current-day Match Center refresh every minute while active; Match Center defaults to all statuses.
- The featured card auto-slides among today's finished/live matches every three seconds; reduced-motion mode disables autoplay while retaining swipe navigation.
- Match detail parses goals, assists, cards, and substitutions, including event minute and stoppage time when provided by the API.

## Cache behavior

- Fresh cache entries retain existing TTL behavior.
- Stale cache fallback is marked as `Cache Lokal · Data lama` together with the saved timestamp.
- Live API responses are marked `Data API` or `Data diperbarui`.
- Refresh operations invalidate and re-fetch the selected API resources.

## Twelve competition filters

The configured filter registry contains: `WC`, `CL`, `BL1`, `DED`, `BSA`, `PD`, `FL1`, `ELC`, `PPL`, `EC`, `SA`, and `PL`.

Live entitlement verification was **NOT VERIFIED** in this run because no active API credential was configured after local credential sanitization. Existing test transport coverage passed for all competition filters and combined match grouping.

## Verification run

- `flutter pub get`: PASS
- `flutter analyze`: PASS, no issues
- `flutter test`: PASS, 49 tests

**Data provided by football-data.org**
