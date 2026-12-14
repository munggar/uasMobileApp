# Testing report

`flutter analyze`: lulus tanpa temuan. `flutter test`: lulus (14 test) meliputi konfigurasi liga, model pertandingan/klasemen/tim/scorer, persistensi favorit, cache lintas instance dan kedaluwarsa, 401, 403, 429, timeout bounded retries, offline, empty/malformed body, stale-cache fallback, serta navigasi detail pertandingan.

`flutter pub get` lulus pada pengulangan setelah proses pertama menampilkan peringatan symlink Windows. Jika peringatan symlink muncul kembali, aktifkan Windows Developer Mode melalui Settings > System > For developers > Developer Mode, lalu jalankan `flutter pub get` lagi. Transport API diuji dengan mock: tim 200 dan scorers 403. Tidak ada API key di environment, jadi live standings/matches/teams/scorers belum diuji. Emulator tidak tersedia. Build Android masih tertahan pada pengunduhan distribusi Gradle.
