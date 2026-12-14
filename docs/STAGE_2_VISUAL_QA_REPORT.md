# Stage 2 visual QA

Palet warm paper, pitch green, signal lime, burnt coral, deep ink, serta dark background dipertahankan. Match detail memakai bidang hijau dan skor besar; crest mempertahankan fallback. Navigasi bawah dan ChoiceChip tetap kontrol Material native. Match detail memakai Hero dari featured match, sedangkan detail dari baris daftar memakai transisi native Navigator. Pull-to-refresh memaksa pemuatan ulang jadwal.

Label waktu update kini menggunakan waktu cache/respons aktual, zona waktu perangkat, dan label Cache lokal. Label ditampilkan pada jadwal/klasemen Home, Match Center, tab kompetisi, serta detail pertandingan setelah data pernah berhasil dimuat.

Validasi yang dapat dibuktikan: analyzer bersih dan widget test menavigasikan row ke detail. `flutter devices` tidak menemukan emulator Android. Inspeksi emulator, ukuran layar kecil, text scale, dark mode visual, overflow, reduce motion, dan frame rate belum dilakukan. Build debug tertahan ketika Gradle wrapper mengunduh distribusi 9.3.1; APK belum dihasilkan. Belum mengklaim pixel-level visual QA.
