# TOUCHLINE — Visual QA Report

**Date:** 2026-12-13  
**Status:** PARTIAL

## Browser evidence

- Built and served the Flutter Web release output locally. The local server returned HTTP 200 for `/`, `flutter_bootstrap.js`, `main.dart.js`, bundled fonts, and icon assets.
- Inspected Home, Search, and Settings at the in-app browser's narrow viewport (approximately 318 × 495 CSS pixels).
- Inspected Settings in both light and dark themes. The initial horizontal theme selector wrapped labels; it was changed to vertical segments below 380 px and rechecked.
- The Home state showed the existing API-key configuration message. It did not show mock/live football fixtures.
- Search categories and layout were visually inspected. Mocked API widget tests—not the browser screenshot—provide data-result evidence.
- The Shell widget test exercises compact widths of 320 and 390 logical px and a wide 1440 px layout, checking for Flutter render exceptions.

## Findings fixed during QA

1. Home masthead overflowed by 87 px at a 390 px viewport because the wordmark and full matchday label were laid out in one fixed row. It now stacks the date label on narrow widths and keeps the Search action visible.
2. The Settings theme labels wrapped at narrow width. The selector now uses vertical segments under 380 px.
3. Standings no longer require horizontal scrolling on phone layouts; all requested statistics are displayed in a compact two-row entry.

## Results and limitations

| Area | Status | Evidence / limitation |
| --- | --- | --- |
| Narrow Web Home, missing-key state | PASS | Rendered release Web output; real configuration error remains visible. |
| Narrow Search screen | PASS | Rendered at the same browser viewport; result flows are verified by mocked widget tests. |
| Narrow Settings, dark theme | PASS | Screenshot inspected after vertical-selector fix. |
| Narrow Settings, light theme | PASS | Screenshot inspected after selecting light mode. |
| Responsive shell widget sizes | PASS | Test at 320, 390, and 1440 logical px; no render exceptions. |
| Populated API-powered screen screenshots | NOT VERIFIED | No API key was supplied to this build; no live data was fabricated. |
| Android phone/tablet and emulator | BLOCKED | No emulator/device was available. |
| Landscape, large text, RTL, keyboard/focus, measured contrast | NOT VERIFIED | No device/accessibility lab pass was run. |
| `flutter run -d chrome --web-port 80` debug session | BLOCKED | Chrome debug service failed with `AppConnectionException`; Flutter then reported a missing incremental dill. Static release output loaded and rendered successfully. |

This report is limited to the browser screenshots and deterministic widget viewports listed above; it is not a claim of Android visual acceptance.

## 2026-12-15 visual identity pass

Status: **PARTIAL**

- Barlow Condensed and IBM Plex Sans loaded successfully in the Flutter Web release build.
- Desktop browser screenshots inspected: Dashboard, Competition Explorer, Favorites, and Settings.
- The redesigned featured empty state uses neutral surfaces instead of a large green block.
- Navigation and major headlines preserve the warm-paper/pitch-green/lime/coral identity.
- Navigation rail now switches to bottom navigation below 720 CSS pixels; desktop retains the rail.
- A WIB fixture filtering fix was required and verified by 57 widget/unit tests.
- Match Detail, populated Search, populated Match Center, and physical compact viewport screenshots remain NOT VERIFIED.
- The browser automation session could not switch from 1024 CSS px to a requested 390 px viewport, so the captured 390 px image is not claimed as a real mobile layout verification.
