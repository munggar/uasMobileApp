# TOUCHLINE - Backend Architecture

Status: **BLOCKED / DOCUMENTED INTERFACE**

## Status

No production backend deployment infrastructure was found in the repository baseline. The local SportMonks proxy is development-only. The Flutter client therefore remains the direct-provider development implementation until a deployment target is configured.

## Planned Boundary

```text
Flutter Client
  -> HTTPS backend API
  -> Football-Data.org adapter
  -> API-Football adapter
  -> SportMonks adapter
  -> unified match repository
  -> cache and quota manager
```

## Required Backend Contracts

- Environment-only provider secrets.
- Firebase ID-token verification for protected operations.
- Public read-only football routes with per-IP/per-user limits.
- Endpoint allowlists for provider proxying.
- Upstream timeout, retry, and stale-cache behavior.
- Stable normalized match, fixture, competition, standing, and provider-warning schemas.
- Health and readiness endpoints.
- HTTPS and explicit CORS origins.

## Development Adapter

`tool/sportmonks_proxy.dart` remains a loopback-only development proxy and must not be described as production infrastructure.
