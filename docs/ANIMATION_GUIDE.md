# Motion

TOUCHLINE memakai motion singkat, fungsional, dan mengikuti pengaturan **Reduce Motion** sistem. Efek tidak boleh menunda akses ke data atau menutupi kontrol.

## Penggunaan efek

| Efek | Lokasi | Tujuan |
|---|---|---|
| Stacked cards | Carousel pertandingan unggulan di Beranda | Memberi kedalaman seperti tumpukan kartu matchday tanpa memperberat perpindahan slide. |
| Number ticker | Skor pertandingan, skor akhir, poin klasemen, dan statistik W/D/L/GD | Membuat perubahan angka lebih mudah diikuti dengan angka tabular yang stabil. |
| Text scramble | Tagline editorial Beranda | Reveal satu kali yang singkat untuk memberi karakter pada identitas TOUCHLINE; tidak dipakai pada paragraf atau data. |
| Shared element / Hero | Kartu pertandingan ke detail laga; logo dan nama klub dari hasil pencarian atau daftar favorit ke detail klub | Mempertahankan konteks objek saat pengguna berpindah halaman. |
| Entrance / press motion | Baris konten dan kontrol interaktif | Memberi respons visual ringan tanpa gerakan berlebihan. |

## Timing dan perilaku

- Number ticker: 620 ms, ease-out cubic.
- Text scramble: 880 ms, satu kali saat elemen muncul atau teks berubah.
- Page transition dan perubahan score memakai kurva ease-in-out/ease-out yang singkat.
- Stacking layer bersifat dekoratif dan tidak menangkap gesture; swipe tetap ditangani PageView.
- Animasi carousel berhenti ketika aplikasi tidak aktif atau Reduce Motion dinyalakan.
- Saat Reduce Motion aktif, ticker langsung menampilkan nilai final, scramble langsung menampilkan teks asli, dan press/entrance motion tidak bergerak.

## Implementasi dan aksesibilitas

Komponen reusable berada di `lib/shared/widgets/motion.dart`: `StackedCards`, `NumberTicker`, `ScrambleText`, `EntranceMotion`, dan `PressMotion`.

Angka dan teks animasi mempertahankan label semantik final, sehingga screen reader tidak perlu membaca setiap frame animasi. Hero tag klub menggunakan ID klub; hasil pencarian klub dideduplikasi agar satu halaman tidak memiliki Hero tag duplikat.

## Pemeriksaan

Tes motion berada di `test/motion_effects_test.dart` dan mencakup nilai ticker, penyelesaian scramble, stacking deck, dan mode Reduce Motion. Sebelum rilis, lakukan pemeriksaan gesture dan shared-element pada Android serta Web, termasuk ketika Reduce Motion aktif.
