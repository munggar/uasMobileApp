# Motion TOUCHLINE

`lib/shared/widgets/motion.dart` adalah sumber tunggal durasi, kurva, transisi route, dan umpan balik tekan.

- Route baru memakai fade + slide halus (260 ms masuk, 180 ms keluar); match card mempertahankan Hero.
- Perpindahan tab (210 ms), filter/section (180 ms), skor (180 ms), dan favorit (180 ms) merespons perubahan state tanpa menunda aksi atau permintaan data.
- Tekan memakai skala ringan selama 110 ms. Skeleton shimmer berhenti saat Reduce Motion aktif; route, tab, filter, tekan, dan pergantian tema menjadi langsung tanpa perpindahan/skala.
- Dialog, date picker, dan bottom sheet memakai transisi native Flutter dengan bentuk/permukaan dari tema.
- Indikator dan status tetap tersedia tanpa animasi; animasi tidak menjadi satu-satunya cara menyampaikan perubahan.
