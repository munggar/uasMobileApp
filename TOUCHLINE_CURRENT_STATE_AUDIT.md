# TOUCHLINE Current State Audit — 2026-12-17

This report supersedes the earlier baseline audit. The active Flutter client now uses Football-Data.org API v4 as its only football data provider and contains 12 supported competition codes. Indonesia-specific competitions and the API-Football/SportMonks adapters have been removed from runtime code, local launch configuration, and current API documentation.

- Home, Match Center, standings, competition, teams, scorers, favorites, cache, authentication, theme, and navigation remain in the existing app.
- Match Detail parses optional provider data for match state/minute, score, halftime, venue, attendance, timeline, statistics, formations, lineups, bench, coach, player profile, and head-to-head. Missing response fields are shown as unavailable.
- Arena UI and client repositories use Firebase Authentication, Firestore, and callable Functions. Global leaderboard and server-awarded rewards require an actual Firebase project deployment.
- A local Football-Data API key is present in the ignored config file, but credentials are never included in reports or source. Firebase client settings are not configured in the current environment, so live Firebase Arena is blocked pending setup.
- Android device/emulator visual testing remains unavailable in the current environment; Flutter widget tests can run without one.

Run status is maintained in `docs/TOUCHLINE_FINAL_REDESIGN_REPORT.md` and `docs/TOUCHLINE_REGRESSION_TEST_REPORT.md`; only commands executed for this revision are marked PASS there.
