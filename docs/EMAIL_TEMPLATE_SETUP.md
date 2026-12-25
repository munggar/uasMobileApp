# TOUCHLINE email templates

Template email TOUCHLINE memakai identitas warna hijau lapangan, aksen lime, framing stadion, dan bahasa matchday.

| Template Supabase Auth | File HTML | Subject |
|---|---|---|
| Confirm signup | email_templates/touchline_supabase_confirmation.html | Konfirmasi akun TOUCHLINE — saatnya masuk ke lapangan |
| Change email address | email_templates/touchline_email_change.html | Satu langkah lagi untuk menghubungkan akun TOUCHLINE |

## Instalasi

1. Buka project touchline di Supabase Dashboard.
2. Masuk ke Authentication → Email Templates.
3. Pilih Confirm signup, masukkan subject di atas, lalu paste isi lengkap template signup.
4. Pilih Change email address, masukkan subject di atas, lalu paste isi lengkap template email-change.
5. Simpan dan tes melalui pendaftaran akun sungguhan serta alur upgrade akun tamu.

Jangan hapus atau ubah nama variabel {{ .ConfirmationURL }}. Supabase Auth menggantinya dengan URL verifikasi sekali pakai. Template signup memakai {{ .Email }}, sedangkan email-change memakai {{ .NewEmail }}.

## Batasan email Supabase Free dan aktivasi produksi

Project TOUCHLINE dibuat pada 25 Desember 2026. Sejak 3 Juni 2026, project Free baru tidak dapat mengubah template Auth jika memakai SMTP bawaan Supabase. Setelah custom SMTP dikonfigurasi, template HTML dapat disimpan dan digunakan tanpa harus upgrade paket. Send Email Hook juga dapat dipakai untuk alur pengiriman email khusus.

SMTP bawaan Supabase hanya untuk eksplorasi dan uji coba: saat dokumentasi ini diperiksa, batas pengirimannya 2 pesan per jam dan hanya ke alamat email anggota organisasi project. Untuk mengirim konfirmasi pendaftaran kepada pengguna umum, custom SMTP wajib disiapkan. Pilih provider (misalnya Resend, Postmark, SendGrid, Brevo, atau AWS SES), verifikasi domain pengirim, lalu masukkan host, port, username, password SMTP dan alamat From melalui Authentication → SMTP Settings. Setelah itu paste template di atas ke Authentication → Email Templates.

Simpan kredensial SMTP hanya di konfigurasi terlindungi Supabase. Jangan commit SMTP password, secret key, atau service_role key.
