# Status migrasi HP (2026-12-21 22:30)

## Versi
- Hermes: v0.23.5 (2026.9.24) upstream a428f534 — sesuai permintaan
- 9router: 0.6.3 (npm latest) — native Termux, driver node:sqlite
- Bot: sumber = repo VPS commit 885826b (webapp.js 58112 B, hardening.js 5747 B, index.html 26220 B)

## Domain
- Webapp/bot utama: https://dnstoreid.com (apex + www + bot.dnstoreid.com)
- API base: https://api.dnstoreid.tech
- Subdomain: hermes/rout/mail/hp/cmd .dnstoreid.com
- Ingress tunnel: 9 hostname + catch-all 404; entri *.dnstoreid.app DIHAPUS (DNS juga)
- Provider Hermes: rt -> http://127.0.0.1:20128/v1, tk -> https://api.dnstoreid.tech/v1, ai -> api.amanai.sh, custom -> nzyystore.com

## Tombol bot (audit)
- 29 tombol web_app -> semua https://dnstoreid.com/?view=...
- 69 callback data, 36 handler, 4 keyboard; tidak ada yang menggantung
- Semua view diuji: store/profile/docs/tools/admin/monitor = 200

## Data
- Hermes state: 82 sesi / 58.833 pesan (sinkron VPS final-sync3)
- 9router usageHistory: 38.461 baris (delta +284 digabung)


## Cek menyeluruh 2026-12-21 22:50
- Hermes v0.23.5 · 9router 0.6.3 · proot dihapus (0 item)
- Proses: bot 1 · dnmail 1 · 9router 2 · cloudflared 1 · ttyd 1 · hp-agent 1 · gateway 1 · watchdog 1
- Lokal: 3000=200 3001=404 20128=307 9120=302 3220=200 7681=401 9000=403
- Publik: dnstoreid.com 200 · www 200 · api.dnstoreid.tech 200 · bot 200 · hermes 302 · rout 307 · mail 302 · hp 401 · cmd 403
- store.db: 36 tabel / 275.790 baris · users 72 · api_keys 31 · requests 12.968 · api_logs 2.013 · ledger 35.424 · entitlements 61 · invoices 17 · integrity ok
- 9router usageHistory 38.464 (terakhir 15:42Z) · hermes state 84 sesi / 58.836 pesan
- Perbaikan: dnmail domain app->com (env+server+public+launcher), sisa dnstoreid.app di HP = 0
- Optimasi: root_tune (phantom killer off, whitelist 3, min 825MHz) · net_tune (cubic, rmem 8MB, wifi power save off)
