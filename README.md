# TOUCHLINE

Pendamping sepak bola editorial berbahasa Indonesia untuk Android dan iOS. Data berasal dari Football-Data.org API v4; aplikasi tidak menyisipkan skor atau klasemen contoh.

## Menjalankan

1. Pasang Flutter sesuai batas SDK pada `pubspec.yaml`.
2. Ambil dependensi: `flutter pub get`.
3. Salin `api_keys.example.json` menjadi `api_keys.local.json`, lalu isi `FOOTBALL_DATA_API_KEY` di file lokal itu.
4. Untuk web lokal, hentikan run lama dengan `q`, lalu jalankan: `flutter run -d chrome --web-hostname=localhost --web-port=80 --dart-define-from-file=api_keys.local.json`.
5. Untuk Android, jalankan `flutter run --dart-define-from-file=api_keys.local.json`.
6. Bangun APK dengan `flutter build apk --dart-define-from-file=api_keys.local.json`.

Football-Data.org saat ini mengizinkan origin `http://localhost`. Gunakan hostname `localhost` dan port 80 untuk Flutter Web; jangan gunakan `127.0.0.1` atau port dev lain karena origin browser akan berbeda dan preflight dapat diblokir CORS. Untuk deployment publik, simpan shared API key di backend proxy, bukan di bundle Flutter Web.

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

Kompetisi: Premier League, La Liga, Serie A, Bundesliga, Ligue 1, dan UEFA Champions League. Kode API dipakai secara internal saja. Ketersediaan endpoint bergantung pada paket akun; paket gratis membatasi jumlah request. Kesalahan akses ditampilkan, bukan diganti data fiktif.

## Catatan cakupan

Service HTTP memakai `dart:io`; transport dapat diganti untuk pengujian. SharedPreferences menyimpan favorit dan snapshot cache beserta timestamp. Scorers dan Teams tetap mengikuti hak akses paket API. Tampilan waktu memakai zona waktu perangkat.

Dokumentasi: [API](docs/API_DOCUMENTATION.md), [arsitektur](docs/ARCHITECTURE.md), [sistem desain](docs/DESIGN_SYSTEM.md), [motion](docs/ANIMATION_GUIDE.md), [keamanan](docs/SECURITY.md), [testing](docs/TESTING_REPORT.md).

Font lokal dan lisensinya: [Font licenses](docs/FONT_LICENSES.md). Stage 4: [build](docs/STAGE_4_BUILD_REPORT.md), [device QA](docs/STAGE_4_DEVICE_QA_REPORT.md), [API validation](docs/STAGE_4_API_VALIDATION_REPORT.md), [security](docs/STAGE_4_SECURITY_REPORT.md).
