# TOUCHLINE match statistics and Arena status

Checked: 17 December 2026 (Asia/Jakarta)

## Completed match statistics

- Football-Data.org match `567381` (Sport Lisboa e Benfica 3–2 Sporting Clube de Braga, 14 December 2026 UTC) returned HTTP 200, but the response did not contain `homeTeam.statistics` or `awayTeam.statistics`.
- The configured API-Football account was checked for Primeira Liga season 2026. The API returned a plan restriction stating that the account can access seasons 2022–2024, so it cannot provide statistics for this 2026 fixture.
- The detail page parses and visualizes statistics whenever the provider returns them. It now states clearly when none were returned and does not substitute guessed or unrelated values.
- API-Football documents a fixture statistics endpoint, but a fixture lookup and its statistics must be performed server-side for a public app; embedding the shared provider key in Flutter Web or an APK would expose it.

## Arena callable status

- The app previously displayed Firebase's raw `internal [0]` error. Known callable error codes now map to a clear Indonesian message, and quiz failures appear in the quiz panel with a retry action.
- The Firebase CLI could not list deployed functions, and the log query returned no `ensureArenaProfile` entries. Treat Arena callables as **NOT VERIFIED** until deployment and runtime logs are available.
- Quiz scoring, check-in, purchases, showcase writes, and leaderboard updates must remain server-authoritative. They cannot be made reliable by writing points directly from the Flutter client.
- The standalone match-archive page and navigation item have been removed. The dashboard now offers exactly yesterday's finished results or tomorrow's scheduled matches.
- Score Predictor remains limited to today's not-yet-started fixtures. Quiz is club-favorite-only; no general quiz is offered. If no favorite club is selected, the screen directs the user to Favorites.
- If the callable reward catalog is unavailable, the store can show virtual frame previews and API-sourced scorers as a read-only catalog. Purchase remains disabled until the backend is healthy.
- Scrollbar visuals are hidden globally while Flutter scroll views remain scrollable.

## Required for live completion

1. Deploy and verify the Arena Cloud Functions in the configured Firebase project; inspect callable runtime logs for the source of `internal` errors.
2. Configure Football-Data.org and API-Football credentials as server-side secrets. Do not put them in Flutter's public build configuration.
3. Use an API-Football plan that covers the requested league season, or keep showing the explicit unavailable state for matches outside the account's coverage.
4. Reopen the Benfica–Braga detail after server-side statistics access is available. Until then, displaying match statistics for this fixture would require fabricating data.
