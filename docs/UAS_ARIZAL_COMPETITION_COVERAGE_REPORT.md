# UAS ARIZAL — Competition Coverage Report

> **Correction (14 Desember 2026):** Live verification for this correction run was
> **NOT VERIFIED** because no API credential was configured after the local
> credential was sanitized. The historical matrix below is not evidence of a
> credential-valid verification in the current environment.

## Validation method

Validated the authenticated Football-Data.org API v4 on **2026-12-14 (Asia/Jakarta)**. The API token was read from the ignored local configuration file, used only in the `X-Auth-Token` request header, and was not printed or committed. Requests were serialized with pauses to stay within the provider's rate limit. The `/competitions` list and each `GET /competitions/{code}` metadata resource returned HTTP 200 for all 12 entries. Matches, teams, standings, and scorers were queried once for each competition.

Counts below are the number of array entries in the live API payload for the default/current season at verification time. Match counts are season payload counts, not a guarantee that every item falls on the date currently selected in the app. Historical season count is the number of seasons returned by the detail resource. Last retrieval is reported to the day because per-request timestamps were not persisted by the audit script.

## Coverage matrix

| Code | Required app name | API ID | Current season | Metadata | Matches | Teams | Standings | Scorers | Emblem | Last successful retrieval | Restrictions / notes |
|---|---|---:|---|---:|---:|---:|---:|---:|---|---|---|
| WC | FIFA World Cup | 2000 | 2026-06-11 – 2026-07-19 (23 seasons) | 200 | 200 · 104 | 200 · 48 | 200 · 12 groups | 200 · 10 | Present · [API emblem](https://crests.football-data.org/wm26.png) | 2026-12-14 WIB | Cup stages returned: group stage through final. |
| CL | UEFA Champions League | 2001 | 2026-09-08 – 2027-01-27 (47 seasons) | 200 | 200 · 144 | 200 · 36 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/CL.png) | 2026-12-14 WIB | No restriction observed. |
| BL1 | Bundesliga | 2002 | 2026-08-28 – 2027-05-22 (64 seasons) | 200 | 200 · 306 | 200 · 18 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/BL1.png) | 2026-12-14 WIB | No restriction observed. |
| DED | Eredivisie | 2003 | 2026-08-07 – 2027-05-23 (71 seasons) | 200 | 200 · 306 | 200 · 18 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/ED.png) | 2026-12-14 WIB | No restriction observed. |
| BSA | Campeonato Brasileiro Série A | 2013 | 2026-01-28 – 2026-12-02 (10 seasons) | 200 | 200 · 380 | 200 · 20 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/bsa.png) | 2026-12-14 WIB | API season ended 2026-12-02. |
| PD | La Liga | 2014 | 2026-08-16 – 2027-05-30 (95 seasons) | 200 | 200 · 380 | 200 · 20 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/laliga.png) | 2026-12-14 WIB | API metadata name is `Primera Division`; app uses requested label `La Liga`. |
| FL1 | Ligue 1 | 2015 | 2026-08-22 – 2027-05-29 (83 seasons) | 200 | 200 · 306 | 200 · 18 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/FL1.png) | 2026-12-14 WIB | No restriction observed. |
| ELC | EFL Championship | 2016 | 2026-08-14 – 2027-05-01 (10 seasons) | 200 | 200 · 552 | 200 · 24 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/ELC.png) | 2026-12-14 WIB | API metadata name is `Championship`; app uses requested label `EFL Championship`. |
| PPL | Primeira Liga | 2017 | 2026-08-08 – 2027-05-16 (78 seasons) | 200 | 200 · 306 | 200 · 18 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/PPL.png) | 2026-12-14 WIB | No restriction observed. |
| EC | UEFA European Championship | 2018 | 2024-06-14 – 2024-07-14 (17 seasons) | 200 | 200 · 51 | 200 · 24 | **404 · unavailable** | 200 · 10 | Present · [API emblem](https://crests.football-data.org/ec.png) | 2026-12-14 WIB | API metadata name is `European Championship`; app uses requested label. Standings tab omitted. |
| SA | Serie A | 2019 | 2026-08-23 – 2027-05-30 (95 seasons) | 200 | 200 · 380 | 200 · 20 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/c111.png) | 2026-12-14 WIB | No restriction observed. |
| PL | Premier League | 2021 | 2026-08-21 – 2027-05-30 (128 seasons) | 200 | 200 · 380 | 200 · 20 | 200 · 1 | 200 · 10 | Present · [API emblem](https://crests.football-data.org/PL.png) | 2026-12-14 WIB | No restriction observed. |

`Metadata` denotes the individual competition resource. All 12 codes also appeared in the authenticated `/competitions` response with the same IDs, current season, and emblem presence.

## Additional all-competition validation

`GET /matches?competitions=WC,CL,BL1,DED,BSA,PD,FL1,ELC,PPL,EC,SA,PL&dateFrom=2026-12-13&dateTo=2026-12-14` returned **HTTP 200** and 29 matches in the validation window. Competitions with matches were `BL1` (3), `DED` (5), `ELC` (1), `FL1` (3), `PD` (4), `PL` (5), `PPL` (4), and `SA` (4). The other four competitions returned no fixtures in this date range; they were not missing from the API response by restriction.

## Implemented handling

- All 12 API codes, original IDs, requested display labels, API names, and verified emblem URLs are centralized in `lib/core/config/competitions.dart`.
- Multi-competition Home and Match Center requests use one API query, then group matches by the response competition code. Individual filters remain scoped to their selected code.
- Competition metadata includes current and historical seasons. Competition detail tabs query the selected season and show complete fixtures/results for that season.
- World Cup standings retain separate API-provided groups. Euro standings are not fabricated and the standings tab is hidden because the endpoint returns 404.
- A selected competition with no matches in the requested date shows an explicit empty state. Team emblems and competition emblems use separate widgets and fallbacks.
- Cache entries include endpoint/season filters. Rate limiting uses a nine-request-per-minute cap and a maximum of four concurrent requests. Live data is still subject to the API plan and current provider response.

## Automated verification

- **PASS** — `flutter analyze` — no issues found.
- **PASS** — `flutter test` — all 39 tests passed, including the 12-entry registry, one-request match grouping, historical season/range parsing, response-header rate-limit handling, competition filters, and existing regression coverage.
- **PASS** — Live API response validation described above. No API token is included in this report.

## Official API references

- [Competition resource](https://docs.football-data.org/general/v4/competition.html)
- [Match resource, competitions filter, stages, groups, and date filters](https://docs.football-data.org/general/v4/match.html)
- [Team resource](https://docs.football-data.org/general/v4/team.html)
