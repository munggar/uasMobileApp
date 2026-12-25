# Keamanan

## Supabase Authentication dan database

- TOUCHLINE memakai Supabase Auth untuk email/kata sandi dan sesi tamu anonim.
- Publishable key di aplikasi klien memang bersifat publik. Akses data dilindungi Row Level Security (RLS).
- Jangan pernah memasukkan Supabase secret key, service_role key, database password, atau kredensial SMTP ke aplikasi Flutter, compile-time define, assets, atau repository.
- Tabel profiles, favorite_competitions, dan favorite_teams mengaktifkan RLS. Policy membatasi akses berdasarkan auth.uid() terhadap id atau user_id milik sesi aktif.
- Metadata nama tampilan dapat diedit pengguna. Jangan gunakan user_metadata sebagai dasar keputusan otorisasi.
- Sesi tamu disimpan pada perangkat yang membuatnya. Pengguna perlu menghubungkan email untuk mempertahankan identitas dan sinkronisasi lintas perangkat.

## Token penyedia data sepak bola

- API key Football-Data.org, API-Football, dan SportMonks adalah kredensial layanan, bukan rahasia yang dapat disimpan aman di Flutter.
- Compile-time define, file lokal, obfuscation, assets, dan APK/Web bundle tidak menyembunyikan key dari pengguna yang mengunduh aplikasi.
- Gunakan api_keys.local.json hanya untuk pengembangan lokal. File tersebut dikecualikan dari Git.
- Audit sebelumnya menemukan token Football-Data.org pernah diterbitkan dalam riwayat GitHub. Rotasikan token yang bersangkutan melalui dashboard provider; perubahan source code tidak merotasi kredensial dan tidak menulis ulang riwayat Git.

## Desain proxy backend untuk deployment publik

Flutter app -- HTTPS + Supabase access token --> TOUCHLINE API proxy
                                                | verifies Supabase JWT
                                                | applies endpoint allowlist and per-user/IP quota
                                                | adds server-only football provider token
                                                v
                                        Football data providers

Recommended controls:

1. Simpan key provider di secret manager sisi server; jangan pernah kembalikan key ke klien atau catat authorization header ke log.
2. Verifikasi token Supabase di server dan terapkan allowlist endpoint serta kuota per pengguna/IP.
3. Terapkan caching singkat, monitoring kuota upstream, retry terbatas, dan circuit breaker.
4. Kembalikan status/error yang disanitasi. Jangan mengganti kegagalan API dengan skor, jadwal, klub, atau klasemen fiktif.
5. Batasi CORS ke origin aplikasi produksi dan gunakan HTTPS.

Repository ini belum menyertakan proxy data sepak bola production. Rancangan di atas adalah rencana deployment, bukan kontrol production yang sudah aktif.

## Email verification

- Pendaftaran email memakai template Supabase Auth Confirm signup.
- Upgrade akun tamu ke email memakai template Change email address.
- Template HTML TOUCHLINE tersedia di folder email_templates.
- Project TOUCHLINE berada di organisasi Free dan dibuat setelah 3 Juni 2026. Supabase membatasi perubahan template Auth untuk project Free baru yang masih memakai layanan email bawaan. Custom SMTP, Send Email Hook, atau paket berbayar diperlukan sebelum template HTML branded dapat diaktifkan.
- Simpan kredensial SMTP hanya di konfigurasi terlindungi Supabase. Jangan commit ke repository.
