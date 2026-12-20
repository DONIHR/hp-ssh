# Migrasi VPS 81.27.101.10 -> HP (Android/Termux)
Target: Hermes 0.23.5, 9router versi terbaru (VPS: 0.6.1), bot/webapp, lainnya.
Status: mulai 2026-12-20

## Fase
- [ ] 0. Inventaris VPS (unit systemd, file, data) + HP
- [ ] 1. 9router HP -> versi terbaru, DB+config VPS
- [ ] 2. Hermes HP -> 0.23.5, state VPS
- [ ] 3. bot dns-api-store HP (src+data+env)
- [ ] 4. lainnya (dnmail/openclaw/nginx/hp-agent) + cloudflared publik
- [ ] 5. Verifikasi publik = VPS

## Progres
- Transfer: tarball di /var/www/dl/migrate/ -> HP curl dari https://dl.dnstoreid.app/migrate/
  - 9router-data.tgz (4.9M) SELESAI -> ~/.9router (DB VPS 32MB)
  - hermes-app-0.23.5.tgz (140M) diunduh HP
  - hermes-state.tgz (246M) belum
  - bot-dns-apikey.tgz (68M) belum
  - dnmail.tgz (1M) belum
- 9router HP: NATIVE Termux 0.6.3 (npm -g), driver node:sqlite, DB VPS, rout-hp 307. router.sh ditulis ulang (native, pty). Backup lama ~/.9router-proot-bak
- Hermes HP: paket APT Termux hermes-agent 0.23.6~canary (bukan git) -> rencana ganti isi app/ dengan source v0.23.5 dari VPS, pakai venv+tools bawaan
