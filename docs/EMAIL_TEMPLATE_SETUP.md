# Template email konfirmasi TOUCHLINE

Template HTML tersedia di:

- `email_templates/touchline_supabase_confirmation.html`

Desain memakai token visual TOUCHLINE dari `lib/core/config/touchline_theme.dart` dan `docs/DESIGN_SYSTEM.md`:

- Warm paper: `#F2F0E8`
- Pitch green: `#153D32`
- Signal lime: `#C7E36A`
- Burnt coral: `#D96B46`
- Deep ink: `#1C2621`

Layout menggunakan tabel dan inline styles agar lebih tahan terhadap variasi renderer email. Tidak ada gambar eksternal atau dependensi aset jaringan. CTA dan tautan cadangan memakai placeholder Supabase `{{ .ConfirmationURL }}`; alamat penerima memakai `{{ .Email }}`.

## Memasang pada Supabase

Template ini hanya untuk **Supabase Auth**:

1. Buka Supabase Dashboard untuk project yang memang mengirim email pada screenshot.
2. Masuk ke **Authentication → Email Templates → Confirm signup**.
3. Ubah subject menjadi `Satu langkah lagi untuk bergabung dengan TOUCHLINE ⚽`.
4. Salin seluruh isi file HTML di atas ke kolom body/HTML template.
5. Simpan, lalu lakukan pendaftaran uji ke alamat email yang dapat kamu akses.
6. Pastikan URL redirect aplikasi sudah diizinkan pada pengaturan URL Supabase Auth. Sesuaikan juga Site URL dengan environment aplikasi.

Jangan menghapus atau mengganti placeholder `{{ .ConfirmationURL }}`. Tautan tersebut dibuat oleh Supabase dan harus tetap menjadi tujuan tombol serta tautan cadangan. Jangan menyalin token atau URL konfirmasi sungguhan ke source control.

## Status integrasi pada repo ini

**Template belum terhubung ke alur autentikasi aplikasi saat ini.**

Audit source menunjukkan:

- Aplikasi TOUCHLINE memakai package `firebase_auth` dan `firebase_core`.
- Registrasi dilakukan melalui Firebase `createUserWithEmailAndPassword`; upgrade akun tamu memakai `linkWithCredential`.
- `docs/FIREBASE_AUTH_SETUP.md` menyatakan bahwa email verification belum diimplementasikan.
- Pengirim email pada screenshot adalah `Supabase Auth <noreply@mail.app.supabase.io>`, bukan Firebase.

Karena provider berbeda, memasang template ini di Supabase tidak akan mengubah email yang dikirim oleh Firebase dan tidak membuat aplikasi TOUCHLINE otomatis mengirim email Supabase. Template ini cocok bila email screenshot berasal dari project Supabase terpisah atau jika autentikasi aplikasi nantinya memang diarahkan ke Supabase.

Untuk mengaktifkan verifikasi email langsung pada TOUCHLINE, tentukan lebih dulu provider autentikasi yang akan dipakai. Jangan menjalankan Firebase dan Supabase sebagai dua sistem akun paralel tanpa desain migrasi, pemetaan identitas, dan aturan sesi yang jelas. Perubahan provider tidak dilakukan dalam pekerjaan template ini agar login, akun tamu, dan upgrade UID yang sudah ada tidak rusak.

## Pemeriksaan sebelum produksi

- Uji tampilan pada Gmail web/mobile dan setidaknya satu klien email lain.
- Pastikan tombol dan tautan cadangan mengarah ke halaman aplikasi yang benar.
- Pastikan nama produk, bahasa, subject, dan URL redirect sesuai environment.
- Pastikan email yang tidak diminta dapat diabaikan tanpa tindakan lebih lanjut.
