# Arsitektur

- `core/config`: konfigurasi liga tunggal.
- `data/models`: model API defensif dan pemetaan status pertandingan.
- `data/services`: transport API yang dapat diinjeksi, cache persisten, deduplikasi, dan kebijakan retry.
- `features/favorites/favorite_store.dart`: ChangeNotifier mengelola state klub dan kompetisi favorit.
- `main.dart`: theme, shell navigasi, route detail, halaman, dan komponen presentasi.

Alur: widget → `FootballApi` → `ApiTransport` → Football-Data.org → model typed → widget. `LocalStore` menggunakan SharedPreferences untuk favorit, cache payload/timestamp, dan status route terbatas. API key memiliki batas jelas untuk diganti adapter proxy server. Proyek tidak membawa Riverpod/router; navigasi memakai Navigator dan state ringan memakai ChangeNotifier.
