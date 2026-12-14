# Stage 4 API validation report

- Live API: **NOT VERIFIED** — no `FOOTBALL_DATA_API_KEY`/API key environment variable was configured, and no secret config file was present.
- No key was printed or embedded in the debug build.
- Mock transport regression tests continue to cover successful Teams parsing/cache, Scorers 403 access restriction, HTTP 401, HTTP 429, bounded timeout retries, offline failure, empty/malformed response, and stale-cache fallback.
- Six live competition standings endpoints, matches, teams, and scorers were not requested. Cached test fixtures are not represented as live API evidence.
- Request scheduler remains capped below the documented free-plan limit; 429 blocks additional requests temporarily.
- Production deployment should route requests through a backend proxy holding the provider token.
