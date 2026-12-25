# Template email konfirmasi TOUCHLINE

Template premium tersedia di:

- `email_templates/touchline_supabase_confirmation.html`

Desain mengambil identitas TOUCHLINE dari `lib/core/config/touchline_theme.dart` dan `docs/DESIGN_SYSTEM.md`:

- Pitch Green: `#153D32`
- Signal Lime: `#C7E36A`
- Warm Paper: `#F2F0E8`
- Burnt Coral: `#D96B46`
- Deep Ink: `#1C2621`

Arah visual: dark stadium tunnel, pitch markings, matchday badge, football motif, lime confirmation CTA, dan editorial fixture/score/standings strip. Layout menggunakan tabel dan inline styles untuk kompatibilitas email. Tidak ada gambar eksternal atau dependensi aset jaringan. Placeholder Supabase `{{ .ConfirmationURL }}` dan `{{ .Email }}` dipertahankan.

## Prasyarat sebelum pemasangan

Supabase mengumumkan bahwa project pada **Free plan** yang dibuat pada atau setelah **3 Juni 2026** tidak dapat mengubah email templates ketika masih menggunakan built-in email service. Project baru membutuhkan salah satu dari:

1. Custom SMTP/email sender yang dikonfigurasi pada project.
2. Send Email Auth Hook dengan email provider yang dikelola sendiri.
3. Upgrade project ke plan berbayar yang mengizinkan template kustom.

Lihat [Supabase Email Templates](https://supabase.com/docs/guides/auth/auth-email-templates) untuk entitlement yang berlaku saat pemasangan.

## Memasang pada Supabase

Setelah prasyarat di atas dipenuhi:

1. Buka Supabase Dashboard untuk project TOUCHLINE yang menjadi tujuan.
2. Masuk ke **Authentication → Email Templates → Confirm signup**.
3. Ubah subject menjadi `SATU LANGKAH LAGI — Konfirmasi akun TOUCHLINE ⚽`.
4. Salin seluruh isi HTML dari file ini ke kolom body/HTML template.
5. Simpan, lalu kirim email uji melalui alur signup project tersebut.
6. Pastikan Site URL dan URL redirect aplikasi sudah diizinkan di konfigurasi URL Auth.

Jangan menghapus atau mengganti `{{ .ConfirmationURL }}`. Tautan dibuat oleh Supabase dan harus tetap menjadi tujuan tombol serta tautan cadangan. Jangan menyalin token atau URL konfirmasi sungguhan ke source control.

## Status integrasi repo

**Template belum terhubung ke alur autentikasi aplikasi Flutter saat ini.**

Audit source menunjukkan:

- Aplikasi TOUCHLINE memakai package `firebase_auth` dan `firebase_core`.
- Registrasi dilakukan melalui Firebase `createUserWithEmailAndPassword`; upgrade akun tamu memakai `linkWithCredential`.
- `docs/FIREBASE_AUTH_SETUP.md` menyatakan email verification belum diimplementasikan.
- Email pada screenshot dikirim oleh `Supabase Auth <noreply@mail.app.supabase.io>`, bukan Firebase.

Memasang template ini pada Supabase tidak mengubah email yang dikirim Firebase dan tidak membuat aplikasi otomatis mengirim email Supabase. Sebelum migrasi provider, tentukan provider final, desain pemetaan identitas, dan strategi sesi. Jangan mengoperasikan Firebase dan Supabase sebagai dua sistem akun paralel tanpa desain tersebut; login, akun tamu, dan upgrade UID yang ada harus tetap terjaga.

## Catatan migrasi project Supabase

Pada koneksi organisasi saat audit, project `touchline` adalah project baru dan belum memiliki tabel public, migration, atau Edge Function. Project lain yang terlihat bernama `skillbridge-ai` dan berisi schema aplikasi karier (profil, career goals, skill assessments, roadmaps, opportunities, applications, dan AI conversations). Schema/data tersebut tidak otomatis cocok untuk TOUCHLINE dan tidak boleh dicampurkan tanpa konfirmasi bahwa project sumber memang benar.

## Pemeriksaan sebelum produksi

- Uji tampilan pada Gmail web/mobile dan setidaknya satu klien email lain.
- Pastikan tombol dan tautan cadangan membuka redirect aplikasi yang benar.
- Pastikan email yang tidak diminta dapat diabaikan tanpa tindakan lebih lanjut.
- Jangan mengklaim pemasangan atau pengiriman sukses sebelum uji email nyata diterima.
