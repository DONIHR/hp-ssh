# Flash LineageOS 24.0 (Android 17) di Samsung S9+ Exynos (star2lte)

## Status per 2026-12-22
Semua file sudah SIAP di HP (/storage/emulated/0/Download/):

| File | Ukuran | MD5 | Sumber |
|---|---|---|---|
| lineage-24.0-star2lte.zip | 1.150.907.673 | 11ef9fcddad7102608979ccdb428a2ec | images.krazey.de/24.0 |
| recovery-los24.img | 54.767.632 | 0627054f52f4230e40a0fd0317c891f2 | images.krazey.de/24.0 |
| twrp-star2lte.img | 67.368.960 | ddbd04c8b93e2f82970827f057badb37 | github Skyshadow2020/star2lte-twrp (recovery-samsung-final.img) |
| Magisk-v30.7.zip | 11.613.864 | - | sudah ada di Download |

Juga di VPS (`/var/www/dl/hp/`): los24-system.img, los24-vendor.img, los24-boot.img ( hasil sdat2img dari zip, untuk flash manual).

RECOVERY SUDAH DITULIS ke partisi RECOVERY HP (TWRP aktif, sudah reboot ke recovery).
TFTP/HTTP tidak aktif di TWRP -> HP harus dioperasikan manual dari layar.

## Backup (sudah di-upload ke VPS /root/uploads/ + up.dnstoreid.app)
- bot-src.tgz (src+public bot), dnmail-src.tgz, bin-scripts.tgz, hp-agent.tgz, termux-etc.tgz
- store.db (65 MB, DB bot/webapp), 9router-db.tgz, hermes-full.tgz (356 MB)
- rec-stock.img (recovery lama), efs-backup/efs.tar.gz (Knox EFS)

## Langkah manual di HP (TWRP)
1. TWRP > Advanced > Wipe Format Data (wipe semua; FBE unencrypted jadi aman)
2. TWRP > Install > pilih `lineage-24.0-star2lte.zip` -> swipe/slide untuk install
   - atau: install manual los24-system.img (System), los24-vendor.img (Vendor), los24-boot.img (Boot)
3. TWRP > Install > `Magisk-v30.7.zip` (patch boot -> root kembali)
4. Reboot > System
5. Setelah boot: Termux + Termux:Boot terinstall ulang (data di-wipe), file `.termux/boot/hp-boot.sh`
   dan `~/.hermes` perlu restore dari backup.

## Catatan penting
- Bootloader reported locked=1 tapi tidak ada partisi VBMETA => flash via TWRP tetap bisa,
  asal tetap patch boot dengan Magisk (jangan boot tanpa Magisk).
- Kernel LOS 4.9.337 (Exynos 9820) + Samsung vendor 10 (vendor blob ikut ter-flash dari zip).
- Root HP hilang setelah wipe -> perlu reinstall Magisk APK dari Play/F-Droid (Magisk-v31.1.apk ada di /var/www/dl/hp/).
