# TOUCHLINE - Screen Redesign Report

Status: **PARTIAL**

## Typography and Copy

- Replaced the dominant Space Grotesk/DM Sans treatment with Barlow Condensed/IBM Plex Sans.
- Replaced Italian decorative headings with Indonesian copy.
- Added centralized display, body, score, section, and label tokens.
- Match times and cache timestamps use explicit WIB display helpers.

## Screens Reviewed

- Dashboard: controlled dark/light editorial structure, but live/API screenshots depend on provider availability.
- Competition Explorer: existing standings structure remains visible; no unsupported League 1 tab is fabricated.
- Favorites: neutral empty state and editorial page title.
- Settings: simple information hierarchy for account and theme.
- Match Detail: responsive scoreboard and timeline code remain, with provider event availability preserved.
- Search: unified interface remains, with centralized font usage.

## Components Redesigned

- Featured empty state changed from a large green block to a neutral bordered state.
- Page titles use Barlow Condensed and restrained coral metadata.
- Match rows use tabular Barlow time labels.
- Match Detail score and team names use clearer sports hierarchy.
- Navigation rail threshold was moved to 720 px for compact mobile layouts.
