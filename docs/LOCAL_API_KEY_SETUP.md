# Konfigurasi lokal TOUCHLINE

`api_keys.local.json` hanya untuk Firebase client configuration dan URL publik Worker statistik. Firebase Web API key dan App IDs adalah identifier client, bukan kredensial provider. URL Worker bukan secret. Jangan masukkan token Football-Data.org, API-Football, atau SportMonks ke file ini atau ke Dart defines.

Salin `api_keys.example.json` menjadi `api_keys.local.json`, lalu isi Firebase client configuration dan URL Worker dari Firebase Console/Cloudflare. File lokal ini dikecualikan dari Git. Launcher web hanya meneruskan properti `TOUCHLINE_FIREBASE_*` dan URL Worker publik; properti provider lain diabaikan.

Jalankan `./run_touchline_web.ps1` untuk Chrome pada `localhost:80`. Jika URL Worker belum diisi, launcher menjalankan adapter Worker lokal di `127.0.0.1:8787`, membaca provider secrets langsung dari `api_keys.local.json`, dan menutupnya saat Flutter berhenti. File define sementara hanya memuat Firebase client configuration dan URL Worker; provider keys tidak diteruskan ke Flutter.

## Match statistics Worker

After deploying `cloudflare/stats-worker`, set `TOUCHLINE_STATS_WORKER_URL` in the ignored local JSON file to the Worker origin, for example `https://touchline-match-stats.<account>.workers.dev`. The app sends a Firebase ID token to `/stats/matches/{football-data-match-id}`. Do not put provider keys in Flutter configuration.

Worker secrets are added through Wrangler prompts (from `cloudflare/stats-worker`):

```powershell
npx wrangler secret put FOOTBALL_DATA_API_KEY
npx wrangler secret put API_FOOTBALL_API_KEY
npx wrangler secret put SPORTMONKS_API_KEY
```

Set the public Firebase project ID and exact app origins in `wrangler.toml` before deployment. Keep the Worker on the Free plan; its published limit is 100,000 requests/day and 10 ms CPU per invocation. Check Cloudflare usage before raising traffic or adding products.

## Provider API

Football-Data.org tetap menjadi Firebase Functions Secret untuk proxy Football-Data.org dan Arena. Statistik API-Football dan SportMonks dikonfigurasi hanya sebagai Cloudflare Worker Secrets:

```powershell
npx firebase-tools@latest functions:secrets:set FOOTBALL_DATA_API_KEY --project <firebase-project-id>
```

Masukkan nilai hanya pada prompt CLI. Jangan menambahkan secret ke command line, repository, log, JavaScript, APK, atau bundle Flutter Web. Callable `footballDataProxy` dan Arena memakai secrets Firebase setelah Functions dideploy. Statistik memakai Worker sesuai `docs/CLOUDFLARE_STATS_WORKER.md`.
