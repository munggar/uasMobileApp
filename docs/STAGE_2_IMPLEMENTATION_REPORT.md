# Stage 2 implementation report

## Diselesaikan

- Klub dan kompetisi favorit disimpan persisten; perubahan tersinkron ke halaman Favorites.
- Baris pertandingan serta featured match membuka detail dengan ID API; metadata dan timeline hanya menggunakan respons API.
- Endpoint teams dan scorers terhubung ke tab Kompetisi; detail tim memakai field yang benar-benar tersedia.
- Snapshot cache lokal memuat timestamp, TTL berdasarkan jenis data, fallback saat offline, invalidasi refresh, dan tidak mengganti snapshot dengan daftar kosong.
- Respons 403 untuk teams/scorers dicatat secara lokal dan menghentikan request berulang.
- Transport dapat diinjeksi untuk test; transisi tab, selector native, Hero detail, dan refresh memberi motion singkat.

## File utama

`lib/data/models/football.dart`, `lib/data/services/football_api.dart`, `lib/data/services/local_store.dart`, `lib/features/favorites/favorite_store.dart`, `lib/main.dart`, `test/stage_two_test.dart`, `pubspec.yaml`.

## Hasil validasi

- `flutter analyze`: PASS, no issues.
- `flutter test`: PASS, 14 tests.
- `flutter pub get`: PASS pada pengulangan; dependency resolution selesai tanpa konflik.
- Mock Teams 200/cache dan Scorers 403 telah diuji.
- Live API belum diuji: token tidak tersedia di environment. Akses paket live belum dapat ditentukan.
- Android SDK dan JDK 21 terdeteksi; tidak ada emulator Android.
- APK build BLOCKED pada download Gradle wrapper 9.3.1 (224 MB redirect ke GitHub release asset; `.part` tidak bertambah saat percobaan). Belum ada file APK.

## Belum selesai

Tidak ada jaminan bahwa akun API mengizinkan endpoint teams/scorers sampai diuji dengan tokennya. Last Updated ditampilkan setelah ada snapshot sukses/cached; tidak semua subpanel sudah diuji secara visual. Audit emulator/layar kecil belum dilakukan. Live API tetap NOT VERIFIED karena API key tidak tersedia.
