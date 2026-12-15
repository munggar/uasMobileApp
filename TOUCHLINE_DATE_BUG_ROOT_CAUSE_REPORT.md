# TOUCHLINE - Date Bug Root Cause

Status: **PASS**

## Root Cause

The Match Center did not have one timezone-independent date model:

- `_matchesPath()` and `_matchesRangePath()` converted local `DateTime` values through the host timezone.
- `_matchesForCompetitionsPath()` used the same implicit conversion.
- Match grouping used `utcDate.toLocal()`, which differs on UTC and Asia/Jakarta hosts.
- `_MatchPageState` recreated `_loadMatches()` inside `FutureBuilder`, causing rebuild-driven request churn.
- The date strip was permanently centered on `DateTime.now()` instead of the selected date.

## Fix

- Added explicit Asia/Jakarta calendar helpers.
- API football-data dateFrom/dateTo now use stable WIB-selected calendar dates.
- Provider fixture filtering compares kickoff timestamps against WIB calendar boundaries.
- MatchPage now stores and owns its match Future.
- Date, competition, range, filter, and refresh changes recreate the Future deliberately.
- The selected date remains synchronized through Shell, Home, Match Center, and the date picker.
- Request versioning prevents stale Future results from overwriting newer selections.
