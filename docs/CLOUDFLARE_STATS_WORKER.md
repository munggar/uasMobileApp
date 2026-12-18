# TOUCHLINE match statistics on Cloudflare Workers

## Current design

- Flutter calls `GET /stats/matches/{football-data-match-id}` for supplemental stats and `/football-data/v4/{allowlisted-path}` for live Football-Data.org app data. Both routes send the signed-in Firebase ID token as a Bearer token.
- The Worker verifies the token signature and Firebase project claims before calling any provider. Routes and query parameters are allowlisted; it is not an open proxy.
- Football-Data.org supplies the canonical match, status, competition, and kickoff. Statistics are requested only for `FINISHED` matches.
- API-Football is tried first. SportMonks is tried when API-Football does not yield paired statistics. The response is accepted only when home/away teams and kickoff match; missing provider values are never replaced with guessed values.
- Provider keys are Cloudflare Worker Secrets. The Firebase project ID and allowed browser origins are non-secret Worker variables.
- Available statistics are cached at the Worker edge for six hours; unavailable results are cached for fifteen minutes. Firebase remains the Arena backend.

## Configure and deploy

1. Install Node.js 22+ and Wrangler, then authenticate with the intended Cloudflare account. If running non-interactively, provide `CLOUDFLARE_API_TOKEN` through the shell's local secret/environment manager; never paste it into chat or commit it.
2. In `cloudflare/stats-worker/wrangler.toml`, set the Firebase project ID and exact browser origins, including the production domain and local development origins as needed.
3. From `cloudflare/stats-worker`, set secrets with `wrangler secret put`: `FOOTBALL_DATA_API_KEY`, `API_FOOTBALL_API_KEY`, and `SPORTMONKS_API_KEY`. Paste values only at Wrangler's interactive prompt.
4. Run `npm test`, `npx wrangler deploy`, then set the resulting Worker origin as `TOUCHLINE_STATS_WORKER_URL` in ignored `api_keys.local.json`.
5. Test a finished match and an unfinished match with a signed-in Firebase account; confirm provider `source`, result stats, CORS, and access-denied behavior in Worker logs without logging request headers or secret values.

For local development before deployment, leave `TOUCHLINE_STATS_WORKER_URL` blank and run the root `run_touchline_web.ps1` launcher. It starts `src/dev_server.js` on loopback and reads provider secrets from ignored `api_keys.local.json`; keys are never added to Dart defines. Set the URL to the deployed `workers.dev` origin to skip the local adapter.

## Provider coverage limits

The existing local SportMonks key was verified for the leagues endpoint, but its tested fixture-date route returned HTTP 404 and its currently visible league list does not include Primeira Liga. Therefore SportMonks is implemented as a guarded fallback, but a specific match is reported unavailable unless the provider returns a uniquely matching fixture and both teams' statistics. API-Football's current account does not include the 2026 season. Live statistics for Benfica–Braga and the production Worker are **NOT VERIFIED** until actual authorized fixture data and a deployed Worker return those values.

## Free-plan boundary

Cloudflare documents Workers Free at 100,000 requests/day, 10 ms CPU per invocation, and 50 subrequests per invocation. Each statistics request can make up to four provider calls in the fallback path, below the subrequest cap. Review Workers Analytics and the account usage page routinely. This worker does not add paid Cloudflare products.

## Security

Firebase ID tokens are verified against Google's published Firebase signing keys. CORS only allows configured origins; native clients still require a valid token. The Worker never returns or logs provider credentials. An authenticated user can request only allowlisted Football-Data routes or a numeric match ID, not an arbitrary URL or provider path.
