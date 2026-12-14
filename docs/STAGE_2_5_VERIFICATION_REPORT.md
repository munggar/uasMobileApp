# Stage 2.5 verification report

## Status

| Check | Status | Evidence |
|---|---|---|
| HTTP 401 | PASS | Pesan invalid token teruji; token uji tidak muncul pada pesan/log. |
| HTTP 403 | PASS | Scorers tersimpan sebagai restricted dan tidak mengirim request kedua. |
| HTTP 429 | PASS | Retry diblokir; request berikutnya tidak menambah transport request. |
| Timeout | PASS | Retry terbatas tiga kali. |
| Offline | PASS | SocketException menghasilkan ApiFailure tanpa retry. |
| Empty body | PASS | Menghasilkan pesan respons tidak terbaca, satu request. |
| Malformed JSON | PASS | Menghasilkan pesan respons tidak terbaca, satu request. |
| Cache fallback | PASS | Snapshot cache expired tetap dipakai ketika transport offline. |
| Last Updated | NOT VERIFIED | Timestamp snapshot, zona lokal, dan label cached/fresh sudah ditambahkan di code untuk halaman terkait, tetapi belum ada widget test per halaman atau visual QA emulator. |
| `flutter pub get` | PASS | `Got dependencies!`, no conflict. Peringatan symlink awal tidak terulang. |
| `flutter analyze` | PASS | `No issues found!`. |
| `flutter test` | PASS | 14 tests passed. |
| Android SDK/JDK | PASS | SDK 36.1.0 dan Android Studio JBR OpenJDK 21 terdeteksi oleh `flutter doctor -v`. |
| Emulator | BLOCKED | `flutter emulators`: no emulator sources; devices hanya Windows, Chrome, Edge. |
| API key/live API | NOT VERIFIED | Tidak ada nama environment variable token yang terkonfigurasi; tidak melakukan request live. |
| APK debug | BLOCKED | Verbose log berhenti di `Downloading https://services.gradle.org/distributions/gradle-9.3.1-all.zip`. URL redirect dan HEAD berhasil, tetapi Gradle wrapper `.part` tidak bertambah; tidak ada error konfigurasi/kompatibilitas yang terbukti dan tidak ada APK. |

## Gradle configuration audit

Project menggunakan Gradle wrapper 9.3.1, Android Gradle Plugin 9.1.0, Kotlin Android plugin 2.4.0, JDK 21, dan Android SDK 36.1.0. Belum ada bukti bahwa versi-versi ini yang menyebabkan stall: Gradle belum mulai menjalankan task konfigurasi karena distribusinya belum selesai diunduh. Konfigurasi tidak diubah secara spekulatif.

## Windows symlink note

Peringatan awal meminta Developer Mode untuk symlink plugin. Pengulangan `flutter pub get` kemudian sukses. Jika muncul lagi, aktifkan **Settings → System → For developers → Developer Mode**, tutup terminal, lalu jalankan `flutter pub get` dari root project.

## Remaining

- Lengkapi unduhan wrapper Gradle agar build menghasilkan APK; setelah itu catat lokasi dan ukuran artifact.
- Jalankan aplikasi pada emulator/Android device untuk visual QA light/dark, small screen, overflow, dan motion.
- Uji live endpoints setelah API key disediakan; status saat ini NOT VERIFIED.
