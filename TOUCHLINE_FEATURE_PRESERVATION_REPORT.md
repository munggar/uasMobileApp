# TOUCHLINE - Feature Preservation Report

**Date:** 2026-12-17
**Status:** PASS for tested existing features; live Firebase and Android QA remain blocked.

| Feature | Evidence | Status |
| --- | --- | --- |
| Home and 12 supported competitions | Central registry, combined match request, five rows per league tests | PASS for mock/widget scope |
| Match Center, filters, schedules/results, navigation | Existing service and widget tests | PASS for mock/widget scope |
| Competitions, standings, teams, scorers, crests | Existing API models/request tests; endpoint entitlements remain account-dependent | PASS for mock scope |
| Match Detail | Tests cover optional minute, halftime, stats, lineup, bench, and coach; H2H/person API methods added | PASS for parser/mock scope; live entitlements NOT VERIFIED |
| Favorites and persistent cache | LocalStore/FavoriteStore, request dedupe/stale cache tests | PASS |
| Light/dark, motion, responsive shell | Theme, animation, viewport tests | PASS for widget scope |
| Account/guest/upgrade | Firebase auth controller and mocked auth unit/widget tests | PASS for mock provider; real project blocked |
| Arena score prediction, quiz, rewards, collection, leaderboard, history | Flutter client, callable Functions, Firestore rules | PASS for points logic/static scope; live cloud flow BLOCKED |
| Football data integrity | Football-Data.org only; no static match/result fallback | PASS for source audit and API mock scope |

Indonesia-specific league coverage and secondary API adapters have been removed. General football quiz facts are authored trivia; club quizzes and player cards are built from API responses when available.
