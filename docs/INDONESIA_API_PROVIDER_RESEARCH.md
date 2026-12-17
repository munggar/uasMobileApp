# Penyedia API untuk Liga Indonesia

Tanggal riset: 17 Desember 2026

## Rekomendasi

Gunakan integrasi API-Football yang sudah tersedia di TOUCHLINE untuk jadwal Liga Indonesia. Penyedia ini secara resmi mencantumkan Liga 1, Liga 2, Liga Nusantara, Piala Indonesia, dan Piala Presiden. ID Liga 1 yang dipakai adapter aplikasi saat ini adalah `274`.

Paket gratis API-Football dibatasi 100 request per hari dan daftar musim yang tersedia bisa dibatasi. Situs harga resminya saat riset ini mencantumkan paket Pro US$16 per bulan dengan 7.500 request per hari. Jika perlu musim berjalan, verifikasi respons `GET /leagues?id=274&season=<tahun>` pada akun yang akan dipakai sebelum berlangganan. Periksa musim yang dikembalikan dan nilai coverage untuk fixtures, standings, teams, dan scorers; daftar kompetisi umum saja tidak menjamin semua data tersedia untuk setiap musim.

## Alternatif: SportMonks

Adapter fixture SportMonks juga sudah ada di aplikasi. SportMonks menyediakan pencari coverage per liga, tetapi detail liga tertentu mengharuskan pemeriksaan di Coverage Finder pada akun. Paket gratisnya hanya berisi dua liga Eropa; Indonesia perlu dipastikan masuk pilihan paket berbayar. Harga Starter yang tertera adalah €29 per bulan untuk memilih sampai lima liga. Jangan mengandalkan token gratis untuk Liga Indonesia sebelum dashboard akun mengonfirmasi coverage musim dan endpoint yang diperlukan.

## Keputusan integrasi

- Tidak menambah provider atau dependency baru: aplikasi sudah memiliki adapter API-Football dan SportMonks.
- API-Football menjadi pilihan paling langsung untuk Liga 1 karena cakupan Indonesia dan ID liga sudah tercatat dalam adapter.
- API-Football/SportMonks tetap opsional. Bila provider atau musim tidak mengembalikan data, UI harus menyampaikan error atau data kosong yang sebenarnya, bukan membuat jadwal atau klasemen contoh.
- Untuk Flutter Web publik, simpan token provider di backend proxy; jangan masukkan shared API key ke JavaScript hasil build.

## Sumber resmi

- [API-Football coverage](https://www.api-football.com/coverage) — daftar Liga Indonesia; coverage rinci dapat berbeda menurut musim atau fixture.
- [API-Football pricing](https://www.api-football.com/pricing) — kuota dan batas musim paket gratis serta paket berbayar.
- [API-Football documentation](https://www.api-football.com/documentation-v3) — endpoint leagues dan objek coverage.
- [SportMonks coverage finder](https://www.sportmonks.com/football-api/coverage/) — konfirmasi coverage per kompetisi dan jenis data.
- [SportMonks plans and pricing](https://www.sportmonks.com/football-api/plans-pricing/) — jumlah liga, kuota, dan harga.
