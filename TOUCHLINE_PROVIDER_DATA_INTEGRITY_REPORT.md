> Historical report: its provider/Indonesia statements describe an earlier application revision and are superseded as of 2026-12-17. The active app has only Football-Data.org integration; do not use this document as current provider/runtime status.

# TOUCHLINE - Provider Data Integrity Report

Status: **PARTIAL**

## Identity Rules

- Football-Data.org and provider fixtures retain source and provider fixture identifiers.
- Liga 1 is identified by competition code `ID1`.
- API-Football Liga 1 fixtures are recognized by league ID `274`.
- Fixture reconciliation requires compatible competition identity, normalized home/away names, and kickoff proximity.
- Same-provider matches with conflicting provider fixture IDs are not merged.
- Provider-level errors are not incorrectly assigned to a competition group.

## Provenance

- Match models retain `source` and `sourceId`.
- Primary provider values remain authoritative when already populated.
- Secondary values fill missing crests, venue, events, and status fields.
- Match event provenance is represented through normalized event data and provider source identity.

## Remaining Work

- Add explicit per-field source labels and disagreement reporting to the normalized response contract.
- Extend fixtures with team IDs, country/region, and season fields.
