# Domain .com/.tech dilayani VPS 81.27.101.10 (2026-12-22)

## Kenapa
Tunnel Cloudflare HP (b42e13de) tidak bisa dipakai dari VPS ini: port 7844 TCP ke edge
Cloudflare diblokir (`dial tcp 198.41.192.27:7844: i/o timeout`). Solusi: DNS A record
(proxied) langsung ke IP VPS + nginx terminasi TLS di VPS.

## DNS (semua proxied / orange cloud)
| Host | Type | Target |
|---|---|---|
| dnstoreid.com | A | 81.27.101.10 |
| www.dnstoreid.com | A | 81.27.101.10 |
| bot.dnstoreid.com | A | 81.27.101.10 |
| hermes.dnstoreid.com | A | 81.27.101.10 |
| rout.dnstoreid.com | A | 81.27.101.10 |
| mail.dnstoreid.com | A | 81.27.101.10 |
| *.dnstoreid.com | A | 81.27.101.10 |
| api.dnstoreid.tech | A | 81.27.101.10 |
| cmd/hp.dnstoreid.com | CNAME | b42e13de-...cfargotunnel.com (HP, masih) |

## TLS
- `/etc/letsencrypt/live/dnstoreid.com/` — dnstoreid.com, www, bot, api.dnstoreid.tech
- `/etc/letsencrypt/live/dnstoreid-extra/` — rout, mail, hermes .com
- Webroot: `/var/www/certbot` (ACME path served di semua server block HTTP)

## nginx
- `/etc/nginx/sites-enabled/dnstoreid.com` — webapp+bot (dnstoreid.com/www/bot) & API (api.dnstoreid.tech) -> 127.0.0.1:3000
- `/etc/nginx/sites-enabled/dnstoreid-extra.com` — rout->20128, hermes->9120 (Host header dipaksa `h.dnstoreid.app` karena Hermes dashboard menolak Host lain), mail->3220
- `/etc/nginx/sites-enabled/router.dnstoreid.app` — redirect ke https://dnstoreid.com

## App env (dns-api-store)
```
GATEWAY_BASE_URL=https://dnstoreid.com
WEBAPP_URL=https://dnstoreid.com
PUBLIC_BASE_URL=https://api.dnstoreid.tech
```
Telegram bot @dnstoreid_bot aktif, polling OK.

## Verifikasi
dnstoreid.com 200 · www 200 · bot 200 · api.dnstoreid.tech 200 (/v1/models 401 = normal, butuh key)
rout 307 · mail 302 · hermes 302 → /api/status 200 · router.dnstoreid.app 302 → dnstoreid.com
