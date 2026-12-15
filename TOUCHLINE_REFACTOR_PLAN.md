# TOUCHLINE - Refactor Plan

Status: **PARTIAL**

## Execution Order

1. Critical provider and quota fixes.
2. Provider-aware competition detail.
3. Match Detail redesign.
4. Home and Match Center refinement.
5. Account, search, favorites, settings, and theme consistency.
6. Tests, documentation, builds, and release-readiness report.

## Ownership Plan

- `lib/core/config/competitions.dart`: centralized competition registry.
- `lib/data/services/football_api.dart`: provider orchestration and cache/quota coordination.
- `lib/data/models/`: normalized models and provider provenance.
- `lib/main.dart`: existing presentation root to be gradually extracted.
- `lib/features/`: feature-level screens and controllers.
- `lib/shared/widgets/`: reusable visual components.

## Refactor Rules

- Preserve existing API behavior and cache fallback.
- Do not replace provider data with fixtures.
- Keep provider-only competitions separate from Football-Data.org resources.
- Introduce stable state ownership rather than creating unrelated request Futures during rebuild.
- Make changes in coherent, testable vertical slices.
