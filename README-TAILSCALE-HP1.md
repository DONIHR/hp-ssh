# HP 1 jadi server SSH — Jalur A (Tailscale) untuk Termius HP 2

> **PENTING — jangan pakai `install-hp1.sh` untuk Termius langsung.**
> Script itu jalur Cloudflare Tunnel + Ubuntu proot port 2222. Tunnel SSH
> tidak bisa dibuka langsung dari Termius sebagai host:port biasa — butuh
> `cloudflared access ssh` / ProxyCommand di sisi klien, atau terminal di
> browser. Kalau dijalankan lagi, kamu akan stuck lagi di error
> `container 'ubuntu' is busy`. File itu tetap ada di repo hanya sebagai
> arsip jalur Tunnel untuk laptop, bukan untuk Termius HP 2.

## Arsitektur Jalur A (yang benar untuk Termius)

```
HP 2 (Termius) -> IP Tailscale HP 1 (100.x.x.x) port 8022 -> HP 1 (Termux sshd)
```

Gratis, tanpa VPS sewaan, tanpa token Cloudflare, tanpa Ubuntu/proot
di langkah pertama. HP 1 dan HP 2 sama-sama install Tailscale dan login
akun yang sama.

## Langkah 1 — Tailscale di HP 1 dan HP 2

1. Install aplikasi **Tailscale** di HP 1 dan HP 2, login akun yang sama.
2. Di HP 1, buka aplikasi Tailscale dan catat IP-nya, bentuknya
   `100.x.x.x`. Itu hostname di Termius nanti.

## Langkah 2 — Jalankan installer di Termux HP 1

Di Termux HP 1 (dari F-Droid, bukan Play Store):

```bash
curl -L -o install-tailscale-hp1.sh https://raw.githubusercontent.com/DONIHR/hp-ssh/main/install-tailscale-hp1.sh
bash install-tailscale-hp1.sh
```

Script ini akan:
- `pkg install openssh termux-services`
- Meminta password Termux (`passwd`) — ini password login Termius nanti
- Menyalakan `sshd` di port **8022**, `sv-enable sshd`, dan membuat
  autostart `~/.termux/boot/start-sshd` (butuh aplikasi Termux:Boot)
- Aman dijalankan ulang: kalau `sshd` sudah jalan, script tidak gagal.

Catat hasil `whoami` di akhir script (biasanya `u0_a...`) — itu username
di Termius.

## Langkah 3 — Termius di HP 2

Buat Host baru di Termius:

| Field | Isi |
|---|---|
| Hostname / Address | IP Tailscale HP 1, contoh `100.x.x.x` |
| Port | `8022` |
| Username | hasil `whoami` di Termux HP 1 |
| Password | password Termux yang dibuat script |

**Bukan** `hp.dnstoreid.app` dan **bukan** port `2222` — itu hanya untuk
jalur VPS sewaan + reverse SSH, bukan Jalur A.

## Mau terminal Ubuntu?

Setelah konek di Termius (kamu masuk shell Termux), ketik:

```bash
proot-distro login ubuntu
```

Ubuntu yang sudah terinstall di HP 1 langsung bisa dipakai dari sesi SSH
yang sama — tidak perlu SSH port 2222, tidak perlu `start-vps.sh`, dan
tidak perlu Cloudflare Tunnel.

## Setelah restart HP 1

- Pastikan Tailscale aktif di HP 1.
- Buka Termux, atau biarkan Termux:Boot menjalankan `sshd` otomatis.
- Matikan optimasi baterai untuk Termux dan Tailscale, colok charger
  kalau HP 1 dipakai sebagai server terus-menerus.

## Keamanan — token Cloudflare lama

Token API Cloudflare yang sempat terkirim di chat belum terkonfirmasi
di-revoke. Revoke dulu di Cloudflare > My Profile > API Tokens, lalu
buat token baru hanya bila benar-benar dibutuhkan, dengan scope terbatas.
Jangan kirim token lewat chat dan jangan simpan di file teks.

## File di paket ini

- `install-tailscale-hp1.sh` — installer Jalur A, jalankan di Termux HP 1
- `README-TAILSCALE-HP1.md` — panduan ini
- `install-hp1.sh` / `README-HP1.md` — arsip jalur Tunnel (laptop saja),
  **bukan** untuk Termius langsung
