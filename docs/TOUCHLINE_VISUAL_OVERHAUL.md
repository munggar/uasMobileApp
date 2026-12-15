# Catatan overhaul visual TOUCHLINE

## Temuan

`lib/main.dart` adalah entry point aktif. `MaterialApp` sudah memakai `TouchlineTheme.light/dark`, `ThemeMode`, dan callback pengaturan tema dengan benar; tidak ada definisi tema duplikat. Tampilan lama bukan akibat cache build: aplikasi yang dijalankan langsung dari entry point ini masih merender latar hijau gelap `#101A16` dan warna kertas/lime lama. Akar masalahnya adalah token aktif di `touchline_theme.dart` dan konstanta `Ball` masih memakai palet lama, lalu logo, navigasi, skor, label, dan layar lain menggunakannya secara eksplisit. Beberapa warna status juga ditulis langsung. Perubahan tipografi sebelumnya memang sudah aktif, tetapi identitas warna tidak pernah benar-benar diganti.

## Arah visual

| Peran | Dark | Light |
| --- | --- | --- |
| Canvas | `#0B1220` | `#F4F6F9` |
| Surface | `#111C2D` | `#FFFFFF` |
| Elevated / muted | `#1D2B40` / `#172438` | `#FFFFFF` / `#E9EEF4` |
| Aksen / sukses | `#B8F34A` / `#64D8A5` | `#7FAE22` / `#218A64` |
| Teks utama / sekunder | `#F4F7FB` / `#A5B3C6` | `#142033` / `#526176` |
| Garis / error / peringatan | `#26364D` / `#FF647C` / `#FFC857` | `#DCE3EC` / `#D83F57` / `#A66A00` |

Barlow Condensed tetap menjadi suara skor dan judul; IBM Plex Sans menangani data dan kontrol. Lime dibatasi untuk skor/seleksi, sedangkan kartu pertandingan memakai permukaan navy yang tenang. Garis tipis, angka tabular, dan hierarki kompetisi memberi karakter siaran sepak bola tanpa mengorbankan kepadatan informasi.

```text
Desktop:  [TOUCHLINE | tanggal]                 [Cari]
          [Liga/kompetisi] [Skor unggulan + rel aksen]
          [Waktu] [Lambang] Klub — SKOR — Klub [Status]
          [Klasemen / Jadwal / Klub / Pencetak gol]

Mobile:   [TOUCHLINE | tanggal]
          [Skor unggulan + rel aksen]
          [Pertandingan dan filter]
          [Beranda | Laga | Liga | Favorit | Setelan]
```

Kombinasi midnight dan lime memang lazim di produk olahraga; keunikannya dijaga dengan memakai lime hanya sebagai sinyal fungsional, bukan latar kartu/layar, lalu menonjolkan skor tabular dan pemisahan data yang ringkas.

## Kontrak motion

- Navigasi route: 260 ms masuk, 180 ms keluar; fade + geser horizontal halus 2.5%; aksi tidak menunggu animasi.
- Pergantian tab/filter dan skor: 180–220 ms, hanya saat nilai berubah; tidak menunda permintaan atau input.
- Tekan/favorit: umpan balik skala singkat dan perubahan ikon; Reduce Motion mematikan perpindahan/skala.
- Tema: transisi Material 240 ms; 0 ms saat Reduce Motion. Skeleton berhenti saat Reduce Motion dinyalakan.
- Semua motion memakai kurva/durasi bersama; jika animasi dinonaktifkan, konten dan kontrol tetap tersedia seketika.
