# TOUCHLINE - Backend Security Report

Status: **BLOCKED / PRODUCTION PENDING**

## Client Constraints

- API keys must not be bundled into Flutter Web or APK builds.
- Firebase configuration may identify an app but does not by itself prove server-side authorization.
- Guest access must be limited to public read-only football data.
- Protected account operations require Firebase ID-token verification.

## Required Controls

- Store provider secrets in server environment variables or secret manager.
- Verify Firebase ID tokens server-side.
- Never trust client-supplied user IDs or account roles.
- Validate provider route allowlists and normalize upstream input.
- Apply per-user and per-provider request quotas.
- Use TLS and explicit production CORS origins.
- Avoid logging provider secrets or authorization headers.
- Implement provider status and quota telemetry without secret disclosure.

## Current State

The local SportMonks proxy does not perform Firebase verification and is reachable only on loopback for development. It is not production deployment evidence.
