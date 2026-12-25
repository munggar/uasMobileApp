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

## Batasan Supabase Free

Project TOUCHLINE berada di organisasi Free dan dibuat pada 25 Desember 2026. Supabase saat ini membatasi pengubahan template Auth untuk project Free yang dibuat sejak 3 Juni 2026 selama memakai built-in email service. Untuk memakai template custom, siapkan custom SMTP, Send Email Hook, atau upgrade paket.

Simpan kredensial SMTP hanya di konfigurasi terlindungi Supabase. Jangan commit SMTP password, secret key, atau service_role key.
