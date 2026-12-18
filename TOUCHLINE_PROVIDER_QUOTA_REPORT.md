> Historical report: its provider/Indonesia statements describe an earlier application revision and are superseded as of 2026-12-17. The active app has only Football-Data.org integration; do not use this document as current provider/runtime status.

# TOUCHLINE - Provider Quota Report

Status: **PARTIAL**

## API-Football

- Liga 1 fixtures are filtered by league ID `274`.
- Local `Asia/Jakarta` dates are used for the fixture date parameter.
- Single-day requests use one date request instead of multiple UTC day requests.
- Independent API-Football request slots limit requests per minute.
- Cached and pending requests prevent repeated rebuild calls.
- HTTP 429 responses block further provider requests for a bounded reset period.
- Response quota headers are inspected when exposed by the transport.

Limits used by the client remain defensive and must be confirmed against the active API-Football plan.

## SportMonks

- SportMonks requests use a separate limiter and separate pending/cache keys.
- Web access is routed through the documented local proxy.
- Pagination and upstream error handling remain in the provider adapter.

## Football-Data.org

- Existing provider limiter remains separate from additional providers.
- Cache freshness and stale fallback remain implemented.

## Remaining Verification

- Live quota-header behavior can vary by provider plan and proxy.
- Production request quotas require a server-side coordinator.
