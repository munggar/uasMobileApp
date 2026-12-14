# Menjalankan TOUCHLINE dengan API key lokal

TOUCHLINE membaca `FOOTBALL_DATA_API_KEY` saat build/run melalui Dart define. Karena itu, menjalankan ulang Chrome tanpa argumen define menghasilkan pesan “Tambahkan API key”, walaupun key pernah dipakai di sesi sebelumnya. Browser lama juga harus ditutup atau di-refresh setelah proses baru berjalan.

## Konfigurasi lokal

Proyek menyediakan `api_keys.local.json` dan sudah mengecualikannya dari Git melalui `.gitignore`. File lokal itu tidak boleh di-commit atau dikirim. Jika perlu membuatnya kembali, isinya harus berbentuk JSON dengan nama properti yang persis sama dengan Dart define:

```json
{
  "FOOTBALL_DATA_API_KEY": "0db70d7eafee483a87634f9caff71808"
}
```

Jangan menaruh key di `lib/`, `pubspec.yaml`, `launch.json`, atau script PowerShell.

## Cara menjalankan yang persisten

Hentikan proses Flutter lama terlebih dahulu, lalu dari PowerShell di folder proyek jalankan:

```powershell
.\run_touchline_web.ps1
```

Script itu selalu memanggil Flutter dengan `--dart-define-from-file=api_keys.local.json` dan port 80. Alternatifnya, di VS Code pilih konfigurasi **TOUCHLINE Web (local API key)** pada panel Run and Debug lalu tekan F5. Konfigurasi ada di `.vscode/launch.json` dan hanya menyimpan nama file, bukan isi key.

Perintah manual ekuivalen:

```powershell
flutter run -d chrome --web-port=80 --dart-define-from-file=api_keys.local.json
```

Sesudah run berhasil, buka atau refresh `http://localhost`. Jika pesan key masih muncul, pastikan proses lama sudah berhenti dan periksa bahwa file lokal berisi properti bernama `FOOTBALL_DATA_API_KEY`; lalu jalankan ulang script di atas. Hot reload pada proses yang dibuat tanpa Dart define tidak dapat menambahkan key.

## Batas keamanan

Cara ini menyimpan konfigurasi untuk workflow lokal dan menghindari pengetikan ulang. Ini bukan penyimpanan rahasia untuk aplikasi publik: key yang dipakai Flutter Web masuk ke bundle JavaScript yang dikirim ke browser. Untuk deployment publik, pindahkan key ke backend/proxy server dan jangan gunakan file lokal ini sebagai konfigurasi deployment.
