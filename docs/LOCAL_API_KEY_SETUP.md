# Menjalankan TOUCHLINE dengan API key lokal

TOUCHLINE membaca API key saat build/run melalui Dart define. Football-Data.org tetap sumber utama; API-Football dan SportMonks menjadi sumber pelengkap opsional. Karena nilai dimasukkan saat build/run, menjalankan ulang Chrome tanpa argumen define tidak memakai key dari sesi sebelumnya. Browser lama juga harus ditutup atau di-refresh setelah proses baru berjalan.

## Konfigurasi lokal

Proyek menyediakan `api_keys.local.json` dan sudah mengecualikannya dari Git melalui `.gitignore`. File lokal itu tidak boleh di-commit atau dikirim. Jika perlu membuatnya kembali, isinya harus berbentuk JSON dengan nama properti yang persis sama dengan Dart define:

```json
{
  "FOOTBALL_DATA_API_KEY": "YOUR_FOOTBALL_DATA_API_KEY",
  "API_FOOTBALL_API_KEY": "YOUR_API_FOOTBALL_API_KEY",
  "SPORTMONKS_API_KEY": "YOUR_SPORTMONKS_API_KEY"
}
```

`API_FOOTBALL_API_KEY` berasal dari API-Football. `SPORTMONKS_API_KEY` adalah token SportMonks dari portal MySportmonks (`my.sportmonks.com`); token dikirim ke API resmi `api.sportmonks.com`. Nama domain `mysportsmonk.com` tidak dapat diverifikasi saat integrasi, jadi implementasi ini mengasumsikan yang dimaksud adalah SportMonks. Jika key berasal dari layanan lain, jangan gunakan sebelum endpoint dan format autentikasinya dipastikan.

Never paste a real provider token into documentation or source control. A token-shaped value was found in an earlier tracked revision of this guide; treat it as exposed and rotate it with Football-Data.org before further use.

Jangan menaruh key di `lib/`, `pubspec.yaml`, `launch.json`, atau script PowerShell. Simpan permanen untuk workflow lokal hanya di `api_keys.local.json`; file tersebut sudah dikecualikan dari Git.

## Cara menjalankan yang persisten

Hentikan proses Flutter lama terlebih dahulu, lalu dari PowerShell di folder proyek jalankan:

```powershell
.\run_touchline_web.ps1
```

Jika token SportMonks diisi, script menjalankan proxy lokal di `127.0.0.1:8765`, lalu memanggil Flutter dengan port 80. Proxy membaca token hanya di proses lokal dan tidak memasukkannya ke bundle web atau request browser. Tanpa token SportMonks, script tetap dapat menjalankan aplikasi dan hanya melewati provider itu. Proxy lokal menyelesaikan CORS untuk development; ini bukan backend untuk deployment publik.

Untuk menjalankan secara manual, jalankan proxy pada terminal pertama:

```powershell
dart tool\sportmonks_proxy.dart api_keys.local.json
```

Lalu jalankan Flutter pada terminal kedua:

```powershell
flutter run -d chrome --web-hostname=localhost --web-port=80 --dart-define=SPORTMONKS_PROXY_URL=http://127.0.0.1:8765/sportmonks --dart-define-from-file=api_keys.local.json
```

Jika menggunakan konfigurasi F5, jalankan proxy secara manual terlebih dahulu bila token SportMonks diisi. Sesudah run berhasil, buka atau refresh `http://localhost`. Jika data Liga 1 atau pelengkapan data tambahan tidak muncul, periksa nama properti dan akses paket untuk provider terkait. Key Football-Data.org tetap diperlukan untuk fitur sumber utama. Hot reload pada proses yang dibuat tanpa Dart define tidak dapat menambahkan key.

## Batas keamanan

Cara ini menyimpan konfigurasi untuk workflow lokal dan menghindari pengetikan ulang. Token SportMonks dibaca server proxy lokal dan tidak dikirim ke browser; key provider lain yang dikompilasi ke Flutter Web tetap dapat diekstrak. Untuk deployment publik, pindahkan semua shared key ke backend/proxy HTTPS dan jangan gunakan file lokal ini sebagai konfigurasi deployment.
