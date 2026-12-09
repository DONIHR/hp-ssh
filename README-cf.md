# HP jadi VPS (terminal web) via Cloudflare Tunnel

Akses HP (Termux/proot Ubuntu) dari browser mana saja lewat domain Cloudflare kamu. Tanpa relay VPS sendiri, tanpa IP publik.

## Syarat
- HP Android + Termux (F-Droid). Opsional: Termux:Boot (autostart).
- Akun Cloudflare + domain sudah di Cloudflare.
- HP pengakses cukup browser (tidak perlu install app).

## Siapkan tunnel (sekali, di dashboard Cloudflare)
1. Zero Trust → Networks → Tunnels → Create tunnel → `Cloudflared`.
2. Nama bebas → simpan.
3. Copy **token** (satu string panjang). Jangan bagikan/token jangan masuk repo.
4. Tab Public Hostname → Add:
   - Subdomain/domain: `hp.domainmu.com` (pilih)
   - Service: `HTTP` → `127.0.0.1:7681`
5. Save.

## Pasang di HP (Termux)
```sh
pkg update -y && pkg install -y curl
curl -sL https://<HOST-KAMU>/setup.sh -o setup.sh
grep -m1 VERSION= setup.sh
bash setup.sh
```
Installer akan minta: token tunnel (disimpan lokal 600) dan password login terminal web.

## Pakai
- Buka `https://hp.domainmu.com` di browser → login user `hp` + password yang kamu set.
- Shell yang terbuka = Ubuntu (proot) di HP.
- Ganti password: jalankan `~/hp-vps/pass.sh` di Termux.

## Perintah
```sh
~/hp-vps/start.sh    # jalankan
~/hp-vps/stop.sh     # hentikan
~/hp-vps/status.sh   # status
~/hp-vps/pass.sh     # ganti password web
```

## Catatan
- HP harus nyala + online. Aktifkan wakelock & matikan optimasi baterai Termux. Pasang Termux:Boot untuk autostart.
- Ini terminal web (HTTP lewat Cloudflare), bukan SSH murni Termius.
- Token disimpan lokal `~/hp-vps/tunnel.token` (chmod 600). Jangan commit.
