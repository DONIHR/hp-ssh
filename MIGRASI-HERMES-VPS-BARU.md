# Hermes + semua data pindah ke 165.227.222.94 (2026-12-22)

## Yang dipindah
| Item | Cara | Catatan |
|---|---|---|
| Hermes agent (`/root/.hermes` 5,6 GB) | rsync, exclude `cache/`, `state.sync*.db` | tools/python/node/ffmpeg/chromium ikut (self-contained) |
| Unit `hermes-gateway.service`, `openclaw-gateway.service` | `/root/.config/systemd/user/` + `loginctl enable-linger root` | jalan sebagai user unit root |
| OpenClaw (`/root/.openclaw` + `/usr/lib/node_modules/openclaw`) | rsync | lock lama harus di-recover: `openclaw gateway recover-lock --confirm <hash>` |
| Bot/webapp, dnmail, 9router | sudah dipindah lebih dulu | — |
| cloudbrowser (Chromium+Xvfb+x11vnc+noVNC) | `/opt/cloud-browser` + `/root/.cache/ms-playwright` | butuh `novnc x11vnc xvfb x11-utils websockify` + lib chromium, dan hapus `profile/Singleton*` |
| cloudupload, sshws, diag-receiver | `/opt/cloud-upload`, `/opt/sshws` + unit | — |
| nginx semua vhost (.app + .com) | rsync `sites-enabled` dengan `-L` (symlink di-dereference!) | snippet `/etc/nginx/snippets` ikut |
| TLS | `/etc/letsencrypt` + `/etc/ssl/{certs,private}/cloudflare-origin-listen.dnstoreid.app.*` | |
| data lain | `/root/uploads`, `/var/www/dl`, `/root/mustofa`, `/root/go`, blender, apk, dns-store-backups | rsync background |

## DNS dipindah ke 165.227.222.94
`.app`: browser, claw, dl, h, listen, mail, post, rout, router, up
`.com`: hermes
(sebelumnya: dnstoreid.com, www, bot, rout, mail, *.dnstoreid.com, api.dnstoreid.tech)

## Jebakan yang ditemukan
1. **rsync `/root/` menimpa `/root/.ssh/authorized_keys`** → kunci akses hilang. Selalu `--exclude '.ssh/'`.
2. rsync `sites-enabled` tanpa `-L` menghasilkan symlink menggantung → nginx gagal `open() ... failed`.
3. Chromium playwright menolak start: `SingletonLock` dari mesin lama → hapus `profile/Singleton*`.
4. `/opt/cloud-browser/web/*` symlink ke `/usr/share/novnc` → wajib `apt install novnc`.
5. OpenClaw menolak start karena SQLite owner lease dari PID lama → `recover-lock --confirm`.
6. Port 22 dari VPS lama diblokir ISP → akses pakai port 8080 (key) atau Worker `tcpjump` + `wsproxy.mjs`.

## Finalisasi
`/root/scripts/switch-hermes-final.sh` (di VPS lama) — mematikan gateway lama, rsync state terakhir, restart semua di VPS baru.
Chat sesi berjalan akan terputus saat langkah itu; lanjutkan di https://h.dnstoreid.app.

## Verifikasi (2026-12-22)
dnstoreid.com 200 · api.dnstoreid.tech 401(normal) · rout.app/.com 307 · mail 302 · claw 200 · h 302 · hermes/api/status 200 · dl 200 · listen/health 200 · browser 401(basic auth)
VPS baru: hermes-gateway active (9120), openclaw 18789, cloudbrowser CDP 9222 + noVNC 6080, dnmail 3220, 9router 20128, sshws 10022, cloudupload 8090.
VPS lama: hanya Hermes gateway (sesi chat ini) + nginx + ssh; semua produksi lain dimatikan.
