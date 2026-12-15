# TOUCHLINE

Pendamping sepak bola editorial berbahasa Indonesia untuk Android dan iOS. Data utama berasal dari Football-Data.org API v4, dengan pelengkap opsional API-Football dan SportMonks; aplikasi tidak menyisipkan skor atau klasemen contoh.

## Menjalankan

1. Pasang Flutter sesuai batas SDK pada `pubspec.yaml`.
2. Ambil dependensi: `flutter pub get`.
3. Salin `api_keys.example.json` menjadi `api_keys.local.json`, lalu isi key provider yang tersedia: `FOOTBALL_DATA_API_KEY`, `API_FOOTBALL_API_KEY`, dan/atau `SPORTMONKS_API_KEY`.
4. Untuk web lokal, hentikan run lama dengan `q`, lalu jalankan `.\run_touchline_web.ps1`. Jika token SportMonks diisi, script menyalakan proxy lokal sebelum Flutter.
5. Untuk Android, jalankan `flutter run --dart-define-from-file=api_keys.local.json`.
6. Bangun APK dengan `flutter build apk --dart-define-from-file=api_keys.local.json`.

Football-Data.org saat ini mengizinkan origin `http://localhost`. Gunakan hostname `localhost` dan port 80 untuk Flutter Web. SportMonks tidak mengizinkan browser membaca respons API lintas-origin, sehingga script menjalankan proxy lokal di `127.0.0.1:8765` dan membaca token dari file lokal. Untuk deployment publik, gunakan proxy backend HTTPS yang dikelola sendiri; proxy lokal hanya untuk development.

`api_keys.local.json` diabaikan oleh Git. File define hanya menyimpan konfigurasi lokal: Flutter memasukkan nilainya ke aplikasi saat build, sehingga key di web bundle atau APK tetap dapat diekstrak. Jangan commit atau publikasikan file lokal tersebut. Untuk distribusi production, pindahkan token ke backend proxy dan arahkan service data ke proxy tersebut.

## Fitur

- Beranda dengan pertandingan hari ini, pemilih kompetisi, dan cuplikan klasemen.
- Match center dengan tanggal, semua/kompetisi, serta filter Upcoming/Live/Finished.
- Explorer kompetisi untuk klasemen, jadwal, dan status akses top scorer.
- Favorit kompetisi dan klub yang tersimpan lintas sesi.
- Detail pertandingan berdasarkan ID API, termasuk timeline gol jika tersedia.
- Daftar klub, detail singkat klub, dan pencetak gol dengan fallback akses paket.
- Cache lokal persisten untuk data API dan fallback offline saat request gagal.
- Tema sistem, terang, dan gelap.
- Logo klub dari URL crest API dengan fallback.
- Akun Firebase Authentication (email/kata sandi, akses tamu anonim, dan upgrade tamu) setelah konfigurasi Firebase tersedia.

Kompetisi yang terintegrasi: FIFA World Cup (`WC`), UEFA Champions League (`CL`), Bundesliga (`BL1`), Eredivisie (`DED`), Campeonato Brasileiro Série A (`BSA`), La Liga (`PD`), Ligue 1 (`FL1`), EFL Championship (`ELC`), Primeira Liga (`PPL`), UEFA European Championship (`EC`), Serie A (`SA`), dan Premier League (`PL`). Selain itu, Liga 1 Indonesia (`ID1`) menggunakan provider tambahan dan tidak diperlakukan sebagai kompetisi Football-Data.org. Ketersediaan endpoint bergantung pada paket akun; paket gratis membatasi jumlah request. Kesalahan akses ditampilkan, bukan diganti data fiktif. Klasemen UEFA European Championship tidak tersedia pada paket yang diuji dan memang tidak dibuat-buat.

**Data provided by football-data.org, API-Football, and SportMonks.** Jadwal dan hasil menggabungkan respons provider yang dikonfigurasi. Klasemen, klub, dan pencetak gol tetap memakai Football-Data.org; Liga 1 Indonesia memakai metadata dan jadwal API-Football/SportMonks yang tersedia, sementara tab standings/teams/scorers disembunyikan karena integrasi tersebut belum dikonfirmasi oleh endpoint.

## Catatan cakupan

Service HTTP memakai `dart:io`; transport dapat diganti untuk pengujian. SharedPreferences menyimpan favorit dan snapshot cache beserta timestamp. Scorers dan Teams tetap mengikuti hak akses paket API. Tampilan waktu memakai zona waktu perangkat.

Dokumentasi: [API](docs/API_DOCUMENTATION.md), [arsitektur](docs/ARCHITECTURE.md), [sistem desain](docs/DESIGN_SYSTEM.md), [motion](docs/ANIMATION_GUIDE.md), [keamanan](docs/SECURITY.md), [Firebase Authentication](docs/FIREBASE_AUTH_SETUP.md), [testing](docs/TESTING_REPORT.md), dan [audit koreksi API](UAS_ARIZAL_API_AUDIT_CORRECTION_REPORT.md).

Font lokal dan lisensinya: [Font licenses](docs/FONT_LICENSES.md). Stage 4: [build](docs/STAGE_4_BUILD_REPORT.md), [device QA](docs/STAGE_4_DEVICE_QA_REPORT.md), [API validation](docs/STAGE_4_API_VALIDATION_REPORT.md), [security](docs/STAGE_4_SECURITY_REPORT.md).
