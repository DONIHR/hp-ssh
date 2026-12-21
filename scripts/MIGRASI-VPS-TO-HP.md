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

## SELESAI (inti) 2026-12-21 01:30 WIB
- 9router HP: NATIVE Termux 0.6.3 (latest; VPS 0.6.1), driver node:sqlite, DB+auth+jwt+machine-id+dashboard-password dari VPS. rout-hp 307, chat 200. router.sh native+pty. Backup: ~/.9router-proot-bak, ~/.9router (proot lama)
- Hermes HP: v0.23.5 (dari 0.23.6~canary APT). app/ diganti source v0.23.5 VPS (backup app.bak-canary). state VPS: state.db(+wal) 454M, sessions 57M, skills 98M, attachments, uploads, memories, cron, kanban, plugins, secrets, .env, .dashboard-password. public_url -> hermes-hp. webapp dibangun ulang (dist-webapp). gateway 302. Backup ~/.hermes-bak-canary
- Bot dns-api-store: src/public/data (store.db 55M) + .env VPS; node_modules lama dipakai ulang; node_modules 3000/3001 200; bot-hp 200. DISABLE_BOT=true (cegah 409 dgn VPS). Backup ~/bot-bak-vps
- dnmail: file+database (137 mail, 26 alamat) pindah; 3220 200; SMTP_PORT=2525 (port 25 mustahil non-root). Hostname baru mail-hp.dnstoreid.app (tunnel b42e13de ingress + CNAME) -> 200
- Push: DONIHR/hp-ssh 2f28176

## BELUM / KEPUTUSAN USER
- openclaw (claw.dnstoreid.app, 18789, ~/.openclaw 953M) belum
- dl statik (/var/www/dl -> dl.dnstoreid.app) belum
- listen.dnstoreid.app (3001 endpoints), browser (noVNC 6080), post (18080), up (10022) belum
- Bot Telegram HP masih DISABLE_BOT=true; aktifkan saat cutover berhenti bot VPS

## Sandbox Altare (SKIP atas permintaan user)
- us-pdx01.altare.global:25795 root / host 1ba4c419950b, akses dari VPS lewat WARP SOCKS usque 127.0.0.1:1081 (egress VPS blokir 25795)
- proot sandbox, altare-sshd shell-only; -L dan -R ditolak; hanya port 25795 masuk; egress 443/22 OK
- kuota cgroup 1.25 vCPU / 4 GiB (nproc 32 = host, load host 17-21) -> tidak untuk build/sweep
- password di /root/.hermes/secrets/altare-sandbox.pass (600)

## Migrasi domain 2026-12-21
- Tunnel HP + DNS baru: bot.dnstoreid.com(3000), hermes.dnstoreid.com(9120), rout.dnstoreid.com(20128), mail.dnstoreid.com(3220), hp.dnstoreid.com(7681), cmd.dnstoreid.com(9000), dnstoreid.tech + www(3000)
- Bot/webapp base URL -> https://dnstoreid.tech (env WEBAPP_URL/GATEWAY_BASE_URL + fallback di src/bot.js; backup bot.js.bak-domain)
- Hermes public_url -> https://hermes.dnstoreid.com
- Banner webapp (dismiss X, localStorage dns_domain_banner_v1) di public/index.html
- Pengumuman Telegram: @g_dnstoreid + @dnstoreid_channel (ok)
- VPS: dns-api-store stop+disable; nginx router/listen.dnstoreid.app -> 302 https://dnstoreid.tech (backup /root/nginx-backup-migrate)
- HP bot: DISABLE_BOT=false -> polling aktif

## Final sync + bersih-bersih 2026-12-21
- sqlite .backup state.db (464M, 82 sesi / 58.256 pesan) -> HP: state.db diganti, cwd sesi /root->$HOME, gateway restart, lokal 302
- Bersih: proot ubuntu (2.3G), .hermes-bak-canary (1.5G), app.bak-canary (1.4G), bot-bak-vps (178M), tarball migrasi (0.5G), .hermes/cache (0.8G), pre-final-bak (464M) => disk 21G->14G terpakai (37G sisa)
- Tuning bot: probe katalog 1j->6j (CATALOG_PROBE_HOURS), speed check 2m->10m (SPEED_CHECK_MS)
- Semua lokal 200/302/307; publik dnstoreid.tech/bot/hermes/rout/mail/hp/cmd OK
- VPS hermes-gateway.service (systemd --user) dijadwalkan stop+disable
