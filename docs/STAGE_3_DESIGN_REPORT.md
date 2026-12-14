# TOUCHLINE Stage 3 design report

## Direction

Mempertahankan football editorial dengan Warm Paper, Pitch Green, Signal Lime, Burnt Coral, dan Deep Ink. Headline tetap tegas, skor menjadi fokus, label data sekunder lebih tenang. Arial/system fallback dipertahankan karena aset Space Grotesk/DM Sans tidak tersedia di project; tidak ada font eksternal yang ditambahkan.

## Screen and component work

- **Home:** featured match tetap hero utama; urutan kompetisi, jadwal, mini standings dan ringkasan favorit diberi hierarchy editorial.
- **Match Center:** pemilih tanggal memperlihatkan tanggal aktif; competition chips dan segmented filters tetap mengubah query/filter data.
- **Match Detail:** score/status dan timeline API berada pada hierarchy yang lebih jelas; Hero berlanjut dari featured match.
- **Competition:** standings memakai DataTable horizontal dengan kolom MP/W/D/L/GD/PTS, crest dan nama klub; tidak menetapkan zona kualifikasi tanpa aturan API.
- **Favorites:** daftar klub/kompetisi dan jadwal terkait tetap tersinkron melalui persistent store; halaman Home menunjukkan ringkasannya.
- **Settings:** segmented theme control, cache invalidation, sumber data, dan versi aplikasi.
- Match list, press feedback, entrance/skeleton motion, dan last-updated label memakai komponen kecil yang dapat digunakan ulang.

## Files

`lib/main.dart`, `lib/shared/widgets/motion.dart`, `test/stage_two_test.dart`, `docs/STAGE_3_DESIGN_REPORT.md`, `docs/STAGE_3_ANIMATION_REPORT.md`, `docs/STAGE_3_VISUAL_QA_REPORT.md`.

Layout masih memerlukan inspeksi Android/iOS pada perangkat nyata. Design language dan dark/light theme memakai tema yang sama; pixel-level QA belum tersedia.
