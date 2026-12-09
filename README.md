# hp-ssh — HP Android kamu jadi server yang bisa di-SSH

Ubah HP Android (Termux) menjadi mesin yang bisa kamu akses dari mana saja,
layaknya VPS:

```bash
ssh root@hp.dnstoreid.app -p 2202
```

Di dalamnya ada **Ubuntu** (versi mengikuti yang dipasang `proot-distro`)
lengkap dengan `git` dan `gh` (GitHub CLI), jadi kamu bisa bikin repo baru dan
upload file langsung dari HP.

```
HP lain / laptop              VPS (relay)              HP kamu (Termux)
┌──────────────┐            ┌────────────┐           ┌───────────────────┐
│ ssh root@    │ ──TCP────► │ sshd :2202 │ ─tunnel─► │ sshd :8022        │
│ hp.dnstore  │  port 2202 │  (relay)   │  keluar   │ Ubuntu (proot)    │
│ id.app       │            │            │           │ git · gh · files  │
└──────────────┘            └────────────┘           └───────────────────┘
```

HP-mu ada di balik NAT operator, jadi ia yang "menelepon keluar" ke VPS.
Karena itu tidak perlu port forwarding di router dan tidak perlu IP publik.

## Yang dibutuhkan

- Android 7+ dengan **Termux** (dari [F-Droid](https://f-droid.org/packages/com.termux/), **bukan** dari Play Store)
- **Termux:Boot** (F-Droid) — agar service nyala sendiri setelah HP reboot
- Ruang kosong ±2.5 GB
- Koneksi internet (WiFi disarankan saat instalasi)

## Instalasi

Cukup **satu berkas**. Buka Termux, lalu:

```bash
pkg install curl -y
curl -sL https://raw.githubusercontent.com/DONIHR/hp-ssh/main/setup.sh -o setup.sh
grep -m1 VERSION= setup.sh     # pastikan versi terbaru
bash setup.sh
```

Kalau `raw.githubusercontent.com` diblokir operator, pakai `wget`:

```bash
wget -qO setup.sh https://raw.githubusercontent.com/DONIHR/hp-ssh/main/setup.sh
bash setup.sh
```

Skrip ini **idempoten dan mendeteksi sendiri** apa yang sudah ada:

| Kondisi | Yang dilakukan |
|---|---|
| Belum ada Ubuntu | pasang Ubuntu (±400 MB) |
| Ubuntu sudah ada | dilewati |
| OpenSSH sudah ada | dilewati |
| `sshd_hp.conf` belum ada | ditulis |
| Kunci tunnel belum ada | dibuatkan baru |
| Dijalankan 2× atau lebih | tidak menggandakan apa pun |

Jadi kalau pernah gagal di tengah jalan, cukup jalankan ulang — ia melanjutkan
dari titik yang kurang, tanpa mengunduh ulang Ubuntu.

Letak rootfs dideteksi otomatis: `containers/<nama>/rootfs` (proot-distro baru)
atau `installed-rootfs/<nama>` (lama). Kalau keduanya ada, dipilih yang
benar-benar berisi Ubuntu + sshd.

## Kalau gagal

Skrip akan **menampilkan diagnosa otomatis**: versi, paket, kesehatan `curl`,
layout rootfs beserta isinya, keluaran `sshd -t`, dan log terakhir.

Kirim seluruh teks itu ke admin — tidak perlu menjalankan skrip lain.

## Isi repo

| File | Kegunaan |
|---|---|
| `setup.sh` | installer + perbaikan + diagnosa (satu berkas) |
| `fix-curl.sh` | perbaiki `curl` Termux bila error "cannot locate symbol" |

Di akhir, skrip menampilkan **public key** milik HP-mu. Kirim baris itu ke
admin relay (VPS) untuk dipasang. Setelah dipasang, jalankan:

```bash
bash ~/.hp-ssh/start.sh
bash ~/.hp-ssh/test.sh      # harus muncul "✔ BERHASIL"
```

## Perintah sehari-hari

| Perintah | Fungsi |
|---|---|
| `bash ~/.hp-ssh/status.sh` | cek sshd + status tunnel (jujur, bukan status palsu) |
| `bash ~/.hp-ssh/start.sh` | nyalakan service |
| `bash ~/.hp-ssh/stop.sh` | matikan service |
| `bash ~/.hp-ssh/test.sh` | uji login dari luar lewat domain |
| `bash ~/.hp-ssh/pubkey.sh` | tampilkan public key lagi |

## Bikin repo baru dari HP

Masuk SSH dulu (`ssh root@hp.dnstoreid.app -p 2202`), lalu di dalam Ubuntu:

```bash
gh auth login          # pilih HTTPS, tempel Personal Access Token
mkdir proyek && cd proyek
git init
echo "# proyek" > README.md
git add . && git commit -m "awal"
gh repo create proyek --public --source=. --push
```

## Kalau `curl` error "cannot locate symbol"

Gejala:

```
CANNOT LINK EXECUTABLE "curl": cannot locate symbol
"SSL_set_quic_tls_early_data_enabled" referenced by ".../libcurl.so"
```

Artinya `libcurl` sudah versi baru tapi `openssl` di Termux masih lama, jadi
libcurl mencari simbol SSL yang belum ada. Ini **bukan** kesalahan skrip.

Perbaikan (satu kali, butuh internet):

```bash
apt update
apt install --reinstall openssl
curl --version | head -1
```

Kalau `apt` ikut bermasalah, pakai jalur manual:

```bash
cd /tmp
apt download openssl
apt install --reinstall ./openssl_*_aarch64.deb
```

`apt` sendiri tidak terpengaruh karena memakai GnuTLS, bukan libcurl — jadi
perbaikan ini selalu bisa dijalankan.

## Hal penting

**Root di sini bukan root Android.** Kamu dapat `uid=0` di dalam Ubuntu (proot),
tapi `su` tetap tidak ada dan storage sistem Android tidak bisa diakses. Ini
batasan Android, bukan batasan skrip.

**HP harus tetap menyala & online.** Supaya tidak dibunuh Android:

- pasang **Termux:Boot**, buka sekali saja
- Setelan → Aplikasi → Termux → Baterai → **Tanpa batasan**
- layar mati tidak masalah selama wake-lock aktif

**Ganti password saat pertama masuk.** Password awal `root` hanya untuk
bootstrap:

```bash
passwd root
```

## Struktur repo

```
setup.sh      installer (aman dijalankan berulang)
README.md     dokumen ini
```

Skrip ini **tidak memuat kunci atau token apa pun**. Kunci tunnel dibuat di HP,
dan token GitHub hanya kamu tempel manual saat `gh auth login`.

## Lisensi

MIT
