# Migrasi produksi ke VPS baru (2026-12-22)

## Server
| Peran | IP | Spesifikasi |
|---|---|---|
| **Primary** | 165.227.222.94 (ubuntu-8c4c-nyc3-46) | 4 vCPU / 8 GB / 154 GB, Ubuntu 24.04 |
| **Standby** | 138.197.81.123 (ubuntu-8c4c-nyc3-74) | sama, data sudah disalin, service disabled |
| Kontrol/Hermes | 81.27.101.10 (VPS lama) | Hermes agent + 9router lokal |

SSH: `/root/.ssh/id_ed25519`, port **8080** (port 22 tidak bisa dari VPS lama — diblokir upstream).

## Kenapa perlu WS bridge
VPS lama hanya boleh outbound port 80/443/8080/7844-http? (terbukti 22/2222/7844 block).
Solusi: Cloudflare Worker `tcpjump` (WebSocket → cloudflare:sockets connect) +
`/root/.hermes/scripts/wsproxy.mjs` sebagai ProxyCommand SSH.
- Worker: https://tcpjump.donihariramadhan.workers.dev (key di `/root/.hermes/secrets/tcpjump-worker.key`)
- Dipakai sekali saat bootstrap; setelah sshd listen 8080, akses langsung.

## Yang dipindah ke primary
| Layanan | Port | systemd | Keterangan |
|---|---|---|---|
| dns-api-store (bot + webapp + gateway + listener) | 3000/3001 | dns-api-store.service | DB store.db 73 user / 34 key, `.env` ikut |
| DNMail webmail | 3220 (+25 SMTP) | dnmail.service | domain mail.dnstoreid.app |
| 9router | 20128 | 9router.service | /usr/lib/node_modules/9router + /root/.9router |
| nginx + LE | 80/443 | nginx | sites: dnstoreid.com, dnstoreid-extra.com, router.dnstoreid.app |

Sertifikat: copy dari VPS lama (`/etc/letsencrypt`), renew otomatis (webroot /var/www/certbot).

## DNS (Cloudflare, proxied)
dnstoreid.com, www, bot, rout, mail, *.dnstoreid.com, api.dnstoreid.tech → **165.227.222.94**
hermes.dnstoreid.com tetap → 81.27.101.10 (Hermes agent masih di VPS lama)
cmd/hp.dnstoreid.com tetap CNAME tunnel HP (mati sampai HP selesai flash)

## Failover
```
python3 /root/scripts/failover-dnstore.py status
python3 /root/scripts/failover-dnstore.py backup    # DNS -> 138.197.81.123
# lalu di standby: systemctl start dns-api-store dnmail 9router
python3 /root/scripts/failover-dnstore.py primary   # balik
```
Catatan: bot Telegram hanya boleh 1 poller → matikan service di server lain sebelum start.

## Verifikasi
dnstoreid.com 200 (title "DNS API Store") · www 200 · bot 200 · api.dnstoreid.tech 200 (/v1/models 401 normal)
rout 307 (9router login) · mail 302→login DNMail · /webapp/public 200 (paket tampil) · /health {"status":"ok"}
