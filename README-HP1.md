# HP 1 jadi VPS Ubuntu — diakses HP 2 via Termius

**Arsitektur yang dipakai:**
```
HP 2 (Termius) -> hp.dnstoreid.app -> Cloudflare Tunnel (relay) -> HP 1 (Termux + Ubuntu + SSH port 2222)
```

Relay-nya adalah Cloudflare Tunnel, bukan VPS tambahan dan bukan VM Muse. HP 1 konek keluar ke Cloudflare, jadi IP HP 1 berubah pun tidak masalah, dan HP 1 tetap bisa dijangkau walau di belakang NAT operator.

## Yang dibutuhkan

**HP 1 (server):**
- Android, install **Termux dari F-Droid** (jangan dari Play Store, versinya lama)
- Install **Termux:Boot dari F-Droid** (untuk auto-start setelah restart)
- Charger selalu tercolok, matikan optimasi baterai untuk Termux
- Akun Cloudflare, domain `dnstoreid.app` sudah di Cloudflare

**HP 2 (client):**
- Termius
- Termux dari F-Droid + `cloudflared` (untuk cara konek di bawah)

## Langkah 1 — Buat Tunnel di Cloudflare (sekali saja)

1. Buka [Cloudflare Zero Trust Dashboard](https://one.dash.cloudflare.com/) > **Networks > Tunnels > Create a tunnel**
2. Pilih **Cloudflared**, beri nama: `hp1`
3. Salin **Token** yang muncul (diawali `eyJ...`)
4. Masih di tunnel yang sama, **Add a Public Hostname**:
   - **Subdomain:** `hp`
   - **Domain:** `dnstoreid.app`
   - **Service Type:** `SSH`
   - **URL:** `localhost:2222`
   - Save
5. Jangan kirim token itu ke chat atau siapa pun. Tempel hanya di Termux HP 1 saat installer meminta.

> Token lama yang pernah terkirim di chat sebaiknya di-revoke di Cloudflare dan dibuat token / tunnel baru.

## Langkah 2 — Jalankan auto installer di HP 1

1. Kirim file `install-hp1.sh` ke HP 1 (USB / Telegram / file manager).
2. Di Termux HP 1:
   ```bash
   cd ~/Downloads
   # atau folder tempat file tersimpan
   bash install-hp1.sh
   ```
3. Ikuti pertanyaan di layar:
   - Username Ubuntu, contoh: `doni`
   - Password untuk user itu (ini password login Termius nanti)
   - Cloudflare Tunnel Token (tempel dari Langkah 1)
4. Script akan otomatis:
   - `pkg update`, install `proot-distro`, `openssh`, `curl`
   - Install Ubuntu di proot-distro
   - Di dalam Ubuntu: install `openssh-server`, buat user, set SSH port `2222`, `PermitRootLogin no`
   - Download `cloudflared` sesuai arsitektur HP (arm64/arm/amd64)
   - Buat `~/start-vps.sh` dan autostart Termux:Boot di `~/.termux/boot/start-vps`

## Langkah 3 — Nyalakan VPS-nya

Di Termux HP 1:
```bash
bash ~/start-vps.sh
```

Biarkan terminal ini tetap jalan. Jangan tutup Termux, jangan swipe dari recent apps. Jalankan `termux-wake-lock` sudah dilakukan otomatis oleh script.

Cek log: kalau muncul `Registered tunnel connection` / `Connection ... registered`, berarti Tunnel sudah konek ke Cloudflare.

**Setelah restart HP 1:** Termux:Boot akan menjalankan `start-vps.sh` otomatis. Kalau tidak jalan, buka Termux manual dan jalankan perintah di atas.

**Tes lokal di HP 1 (buka tab Termux baru):**
```bash
proot-distro login ubuntu
whoami
hostname
pwd
```

## Langkah 4 — HP 2 akses via Termius

Cloudflare Tunnel SSH butuh `cloudflared` di sisi client. Cara paling gampang di HP 2:

1. Di HP 2, install **Termux dari F-Droid**, lalu:
   ```bash
   pkg update -y && pkg install -y curl
   # sesuaikan arch, kebanyakan HP baru arm64:
   curl -L -o ~/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64
   chmod +x ~/cloudflared
   ```
2. Di Termux HP 2, jalankan dan biarkan jalan:
   ```bash
   ~/cloudflared access tcp --hostname hp.dnstoreid.app --url localhost:2222
   ```
3. Di **Termius HP 2**, buat Host baru:
   - **Address:** `127.0.0.1`
   - **Port:** `2222`
   - **Username:** username Ubuntu yang dibuat di HP 1 (contoh: `doni`)
   - **Password:** password yang dibuat di HP 1
   - Save, lalu Connect.

Kamu akan masuk ke terminal Ubuntu di HP 1, layaknya VPS. Bisa `sudo apt update`, install apa saja, dll.

> Alternatif di laptop: tambahkan ke `~/.ssh/config`:
> ```
> Host hp.dnstoreid.app
>   HostName hp.dnstoreid.app
>   User doni
>   ProxyCommand cloudflared access ssh --hostname %h
> ```
> lalu `ssh hp.dnstoreid.app`.

## Kalau tidak jalan — cek cepat

**Di HP 1:**
- `bash ~/start-vps.sh` — lihat apakah Tunnel `registered`?
- `proot-distro login ubuntu -- ps aux | grep sshd` — apakah sshd jalan?
- Cek di Cloudflare Dashboard > Tunnels > `hp1` — status harus **Healthy / Connected**
- Cek Public Hostname: `hp.dnstoreid.app` -> SSH -> `localhost:2222`

**Di HP 2:**
- Pastikan perintah `cloudflared access tcp` masih jalan di Termux HP 2, jangan ditutup.
- Pastikan Termius konek ke `127.0.0.1:2222`, bukan langsung ke `hp.dnstoreid.app:22`.
- Pastikan password/username sama dengan yang dibuat di installer.

**Umum:**
- HP 1 jangan sleep / hemat baterai: matikan optimasi baterai Termux, colok charger.
- Jangan pakai root untuk login SSH. Login pakai user biasa, lalu `sudo -i` kalau butuh root di Ubuntu.
- Kalau ganti password: masuk Ubuntu, `passwd`, lalu update password di Termius.

## File di paket ini

- `install-hp1.sh` — auto installer, jalankan di Termux HP 1
- `README-HP1.md` — panduan ini
- Setelah install, di HP 1 akan ada:
  - `~/start-vps.sh` — untuk menyalakan SSH + Tunnel
  - `~/.cloudflared-token` — token Tunnel, permission 600, hanya di HP 1
  - `~/.termux/boot/start-vps` — autostart setelah restart
