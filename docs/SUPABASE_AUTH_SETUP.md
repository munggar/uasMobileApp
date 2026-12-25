# TOUCHLINE — Supabase Authentication

TOUCHLINE menggunakan Supabase Auth menggantikan Firebase Authentication. Flutter memakai rilis stabil `supabase_flutter: ^2.18.6` dan Material UI mandiri `material_ui: ^1.14.0`. Minimum toolchain proyek adalah Flutter 3.50.1 dan Dart 3.13.4. Proyek ini menggunakan Android Gradle Plugin 9.3.1, Gradle 9.5.0, dan Kotlin Gradle Plugin 2.4.20. Alur aplikasi mendukung email/kata sandi, konfirmasi email, sesi tamu anonim, upgrade tamu ke email, profil, dan sinkronisasi favorit.

## Project Supabase

- Nama: touchline
- Project ref: qtsthbrhlacyzxvujqxa
- URL: https://qtsthbrhlacyzxvujqxa.supabase.co

## Pengaturan dashboard yang wajib

Pada Authentication → Sign In / Providers:

1. Aktifkan provider Email.
2. Aktifkan Email + Password.
3. Aktifkan Allow anonymous sign-ins agar tombol tamu membuat sesi Supabase.
4. Biarkan Confirm email aktif agar pendaftaran email memerlukan verifikasi.

Pada Authentication → URL Configuration:

- Set Site URL ke origin web production TOUCHLINE.
- Tambahkan touchline://login-callback ke Additional Redirect URLs.
- Tambahkan origin web production dan origin development lokal, misalnya http://localhost:xxxx.
- Flutter Web mengembalikan konfirmasi ke origin halaman yang aktif. Android/iOS menggunakan touchline://login-callback.

Manifest Android dan URL type iOS di repository mendaftarkan scheme touchline. Supabase Flutter menangani callback autentikasi dan menyimpan sesi.

## Menyiapkan Flutter

Salin api_keys.example.json menjadi api_keys.local.json. File contoh berisi URL project dan publishable key TOUCHLINE. Isi juga key penyedia data sepak bola sesuai kebutuhan.

Jalankan:

- flutter pub get
- flutter run -d chrome --dart-define-from-file=api_keys.local.json
- flutter run -d <android-device> --dart-define-from-file=api_keys.local.json
- flutter build apk --release --dart-define-from-file=api_keys.local.json

Supabase publishable key memang boleh ada di aplikasi klien dan harus dipasangkan dengan RLS. Jangan pernah memakai Supabase secret key atau service_role key pada Flutter.

## Alur pendaftaran

- Akun email baru memanggil Supabase Auth signUp. Saat Confirm email aktif, sesi belum diberikan sampai pengguna membuka link konfirmasi.
- Pengguna tamu yang memilih Daftar diproses dengan updateUser(email). Ini menghubungkan email pada UID tamu yang sama sehingga data cloud tetap terikat ke identitas tersebut. Setelah email dikonfirmasi, pengguna kembali ke aplikasi dan menetapkan password.
- Pengguna yang masuk ke akun email yang sudah ada memakai signInWithPassword.
- Keluar dari aplikasi mengakhiri sesi Supabase. Cache pertandingan tetap disimpan, sedangkan favorit akun sebelumnya dibersihkan dari cache lokal.
- Favorit lokal lama digabung ke cloud satu kali per UID Supabase. Cache lokal mencatat pemilik UID agar favorit milik akun sebelumnya tidak dibagikan ke akun lain. Operasi tambah/hapus disimpan dalam antrean lokal per UID dan dapat dicoba ulang setelah koneksi pulih. Saat berganti akun, cache akun sebelumnya dibersihkan sebelum daftar akun aktif dimuat.

## Migrasi dari Firebase

Firebase UID dan Supabase UID adalah dua identitas berbeda. Repository ini tidak dapat mengambil daftar pengguna Firebase atau password hash tanpa akses Firebase Admin/export. Karena itu pengguna lama perlu mendaftar ulang di Supabase atau dipindahkan melalui proses admin terpisah yang aman dan diikuti reset password. Jangan mencoba memindahkan password plaintext dari aplikasi.

## Template email

Dua template branded disimpan di repository:

- Confirm signup: email_templates/touchline_supabase_confirmation.html
- Change email address: email_templates/touchline_email_change.html

Untuk memasangnya, buka Authentication → Email Templates, lalu pilih template yang cocok. Gunakan subject dari docs/EMAIL_TEMPLATE_SETUP.md dan paste seluruh isi HTML. Jangan mengubah variabel {{ .ConfirmationURL }}. Template signup menggunakan {{ .Email }}, sementara template email-change menggunakan {{ .NewEmail }}.

PENTING — batasan paket Free: project ini berada di organisasi Free dan dibuat 25 Desember 2026. Supabase tidak mengizinkan project Free yang dibuat sejak 3 Juni 2026 untuk mengubah template Auth ketika masih menggunakan layanan email bawaan. Untuk mengaktifkan HTML branded, konfigurasi custom SMTP, Send Email Hook, atau gunakan paket berbayar terlebih dahulu. Sampai itu dilakukan, signup tetap menggunakan email default Supabase yang aktif. Jangan menaruh password SMTP di repository.

## Database

Folder supabase/migrations menyimpan skema yang sudah diterapkan ke project.

- profiles: satu baris per pengguna Auth; trigger membuat dan memperbarui row setelah insert/update pengguna.
- favorite_competitions: kode kompetisi yang disimpan tiap user.
- favorite_teams: id tim serta metadata crest/nama yang disimpan tiap user.
- Index tunggal pada `user_id` dihapus karena unique index `(user_id, competition_code)` dan `(user_id, team_id)` sudah mendukung filter berdasarkan user_id.

Semua tabel mengaktifkan RLS. Policy menggunakan auth.uid() terhadap id atau user_id. Anonymous Auth juga mendapat role PostgreSQL authenticated, sehingga kebijakan tetap membatasi baris ke UID sesi tersebut.

## Reset password

Pada halaman Akun, pengguna dapat meminta email reset melalui tombol **Lupa kata sandi?**. Setelah tautan dibuka, Supabase mengirim event `passwordRecovery`; halaman Akun menampilkan form untuk menetapkan kata sandi baru (minimal 8 karakter). Pastikan callback `touchline://login-callback` atau origin web juga terdaftar sebagai redirect URL.

## Checklist uji setelah konfigurasi dashboard

1. Daftar akun baru dan periksa email Confirm signup.
2. Konfirmasi melalui link di perangkat yang sama dan pastikan callback kembali ke aplikasi/web TOUCHLINE.
3. Periksa profil pada Account page dan tabel profiles.
4. Buat sesi tamu, favoritkan klub serta kompetisi, upgrade dengan email, konfirmasi, dan buat password. Pastikan UID dan favorit tidak berubah.
5. Keluar lalu masuk kembali. Pastikan profil dan favorit dimuat dari Supabase.
6. Masuk dengan akun yang sama pada perangkat kedua. Pastikan data yang sama tampil.
7. Uji dua akun berbeda dan pastikan RLS mencegah akses silang.
