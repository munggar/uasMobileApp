# TOUCHLINE - Current State Audit

Status: **PARTIAL**

## Baseline

- Branch: `feature/touchline-p0-refinement`
- Flutter dependencies restored successfully.
- `flutter analyze`: no issues at baseline.
- `flutter test`: 53 tests passed at baseline.
- Available runtime targets: Windows desktop, Chrome, and Edge.
- Android/iOS physical-device QA: NOT VERIFIED.

## Architecture

- Existing application remains centered in `lib/main.dart`.
- API orchestration is primarily implemented in `lib/data/services/football_api.dart`.
- Football-Data.org, API-Football, and SportMonks adapters are implemented.
- Liga 1 Indonesia is registered as competition `ID1` with `providerOnly: true`.
- Shared preferences provide local persistence and cache storage.
- Firebase authentication and guest mode are represented, with configuration-dependent behavior.

## P0 Findings

1. Liga 1 competition detail previously could trigger unsupported Football-Data.org resource paths.
2. Liga 1 schedule now uses API-Football or SportMonks date-range fixtures instead of season-wide Football-Data.org calls.
3. Standings, teams, and scorers remain unavailable for Liga 1 and are hidden in the Competition Explorer.
4. Provider requests require independent quota and deduplication management.
5. Provider-specific errors must not be attached to unrelated competition groups.

## Verification Limitations

- Live provider credentials were not assumed or fabricated.
- No production backend deployment infrastructure was identified during baseline inspection.
- Web and device visual verification remain dependent on runtime availability.
