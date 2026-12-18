> Historical report: its provider/Indonesia statements describe an earlier application revision and are superseded as of 2026-12-17. The active app has only Football-Data.org integration; do not use this document as current provider/runtime status.

# TOUCHLINE - Visual Regression Report

Status: **PASS / PARTIAL**

## PASS

- `flutter analyze`: no issues.
- `flutter test`: 57 tests pass.
- Existing Football-Data.org, API-Football, SportMonks, Liga 1, favorites, cache, authentication, and filter behavior remain in the source.
- GitHub Actions run `49533855165` passed after the visual overhaul commit.
- Barlow Condensed and IBM Plex Sans are bundled with SIL OFL license files.
- Web release and Android debug builds complete.

## PARTIAL

- Screenshot coverage is limited to desktop browser pages and existing narrow-widget tests.
- Match Detail, Search, light/dark browser screenshots, and physical device QA remain not verified.
