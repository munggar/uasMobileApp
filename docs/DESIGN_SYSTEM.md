# Sistem desain TOUCHLINE

TOUCHLINE memakai identitas **Midnight Stadium**: latar navy berlapis, data pertandingan yang padat dan mudah dipindai, angka skor tabular, serta lime yang terbatas pada seleksi dan sinyal penting.

## Palet

| Peran | Dark | Light |
| --- | --- | --- |
| Latar | `#0B1220` | `#F4F6F9` |
| Surface utama | `#111C2D` | `#FFFFFF` |
| Surface sekunder | `#172438` | `#E9EEF4` |
| Surface elevated | `#1D2B40` | `#FFFFFF` |
| Aksen utama | `#B8F34A` | `#7FAE22` |
| Aksen sekunder / sukses | `#64D8A5` | `#218A64` |
| Teks utama | `#F4F7FB` | `#142033` |
| Teks sekunder / muted | `#A5B3C6` / `#8291A6` | `#526176` / `#77869A` |
| Divider | `#26364D` | `#DCE3EC` |
| Error / peringatan | `#FF647C` / `#FFC857` | `#D83F57` / `#A66A00` |

Token dan `ColorScheme` didefinisikan di `lib/core/config/touchline_theme.dart`, lalu dipakai oleh kedua `ThemeData` aktif di `lib/main.dart`. Warna status dan komponen bersama mengambil token yang sama; tema sistem/terang/gelap tetap dikendalikan melalui pengaturan aplikasi.

## Tipografi dan tata letak

- **Barlow Condensed**: wordmark, judul layar, dan skor.
- **IBM Plex Sans**: kontrol, label, dan data.
- Beranda menempatkan pertandingan unggulan di atas daftar/kompetisi; skor dan waktu tetap menjadi elemen paling cepat dipindai.
- Pada layar sempit, konten tetap satu kolom dengan navigasi bawah; layar lebar membatasi lebar konten dan memakai rail.
- Status pertandingan tetap memiliki label tekstual, tidak hanya warna. Crest memakai placeholder yang mengikuti tema.
