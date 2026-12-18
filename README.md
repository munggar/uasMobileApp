# TOUCHLINE

Aplikasi pendamping sepak bola berbahasa Indonesia. Seluruh data sepak bola diambil dari Football-Data.org API v4 dan tidak digantikan data pertandingan buatan.

## Menjalankan aplikasi

1. Pasang Flutter stable dan Android Studio/SDK.
2. Simpan Firebase client configuration dalam `api_keys.local.json` (file ini diabaikan Git). Jangan masukkan provider API keys ke konfigurasi Flutter:

   ```json
   {
     "TOUCHLINE_FIREBASE_API_KEY": "FIREBASE_CLIENT_API_KEY"
   }
   ```

3. Jalankan `flutter pub get`, lalu gunakan `run_touchline_web.ps1` untuk Chrome. Launcher hanya meneruskan Firebase client configuration; Football-Data.org dan API-Football harus disimpan sebagai Firebase Functions Secrets mengikuti [panduan konfigurasi lokal](docs/LOCAL_API_KEY_SETUP.md).

Seluruh akses API provider berjalan melalui Firebase callable proxy. Jangan mengirim shared provider keys ke bundle Flutter Web/APK.

## Kompetisi

Aplikasi mencakup 12 kompetisi: FIFA World Cup (`WC`), UEFA Champions League (`CL`), Bundesliga (`BL1`), Eredivisie (`DED`), Campeonato Brasileiro Serie A (`BSA`), La Liga (`PD`), Ligue 1 (`FL1`), EFL Championship (`ELC`), Primeira Liga (`PPL`), UEFA European Championship (`EC`), Serie A (`SA`), dan Premier League (`PL`). Cakupan endpoint mengikuti hak akses akun Football-Data.org; jika endpoint dibatasi, aplikasi menampilkan kegagalan dan tidak membuat data pengganti. Klasemen untuk kompetisi tanpa endpoint klasemen tidak dibuat.

**Data provided by football-data.org.**

## Arena dan Firebase

Arena menggunakan Firebase Authentication (Email/Password dan Anonymous) serta Cloud Firestore untuk identitas dan data permainan. Dashboard menyediakan pilihan hasil selesai kemarin dan jadwal besok tanpa halaman riwayat pertandingan terpisah. Arena membatasi Score Predictor pada laga hari ini dan kuis hanya dapat dimulai setelah pengguna memilih klub favorit; pertanyaan bersumber dari hasil klub di API. Lihat [panduan konfigurasi Firebase](docs/ARENA_FIREBASE_SETUP.md). Check-in, skor/reward, pembelian item, etalase, dan leaderboard global tetap memerlukan Cloud Functions serta secret server yang siap. Jangan menaruh credential Firebase Admin atau Football-Data.org di aplikasi klien.

## Validasi

Jalankan `flutter analyze` dan `flutter test`. Logika poin server dapat diuji dari folder `functions` dengan `npm test`. Lihat `TOUCHLINE_FINAL_REDESIGN_REPORT.md` dan laporan audit Stage 2.5/Stage 4/Stage 5 untuk status keterbatasan dan QA.
