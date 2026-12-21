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
