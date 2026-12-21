# Stabilitas HP (SM-G965F / star2lte, Exynos 9820)

## Kondisi saat ini
- ROM: **GSI** (Android 12, SQ3A.220705.004) di atas **vendor Samsung One UI 3 / Android 10** (G965FXXSHFUJ2, 2022-08-22)
- Treble: true, dynamic partition: tidak ada -> **bukan GSI "phhusson"**; ini GSI vendor-era-2022
- Kernel: `4.9.325-ルミン` (custom, dibangun 2022-08-22, sama dgn vendor build)
- Bootloader: `locked=1`, verifiedboot=green (reported), `sys.oem_unlock_allowed=1`
- Root: Magisk 30.7 (zygisk=0), su via debug_ramdisk
- Launcher: Pixel Launcher (crash), sekarang diganti **Rootless Nexus Launcher 3.9.1** (F-Droid, `amirz.rootless.nexuslauncher`) -> crash gone

## Bug yang ditemukan & diperbaiki (2026-12-22)
1. **SystemUI crash-loop 132x** -> `SecurityException: Package android does not belong to 10305` di `NavigationBarController.createNavigationBar`.
   Penyebab: RRO pihak ketiga yang tidak cocok dgn vendor Samsung 10.
   - `com.iron.pitchblacksystem` + `.systemui` + `.settings` (PitchBlack)
   - `com.krypton.overlay.systemui.navbar.gestural`
   - `com.tenx.systemui.wifibar_d`
   Semua dimatikan (`cmd overlay disable`) + persistent via `/data/adb/service.d/99-disable-bad-overlays.sh`.
2. **NFC crash-loop**: `Fatal signal 6 (SIGABRT) ... JNI FatalError called: enableInternal` tiap ~90 dtk -> `pm disable-user com.android.nfc`
3. **Launcher crash**: `Resources$NotFoundException: Resource ID #0xf0300f3` (butuh overlay Pixel) -> ganti ke Rootless Nexus Launcher, disable `nexuslauncher.overlay` + `.custom.overlay`
4. `set-home-activity` eksplisit -> `amirz.rootless.nexuslauncher`

## Opsi upgrade kernel/ROM (perlu keputusan user)
| Opsi | Kernel | Risiko |
|---|---|---|
| A. Tetap GSI vendor 10 | 4.9.325 (sekarang) | crash overlay sudah dibersihkan; tampilan masih OneUI 3 |
| B. LineageOS 23.2 star2lte (krazey) | 4.9.337 | perlu flash ROM zip via TWRP/Odin; install ulang Magisk, GApps |
| C. LineageOS 24.0 star2lte (krazey, Android 17) | 4.9.337 | sama, lebih baru tapi belum matures |
| D. xxKSU/SUSFS boot.img custom (patch security patch) | 4.9.337 | hanya ganti boot.img, murah & reversibel |

URLs terverifikasi (HTTP 200):
- https://images.krazey.de/23.2/lineage-23.2-20260912-unofficial-star2lte.zip (1.09 GB, md5 ade11b998bf761a857a06a21507c41e3)
- https://images.krazey.de/23.2/lineage-23.2-20260912-recovery-star2lte.img (md5 f26d952878f7620f08c4c02a49380a85)
- https://images.krazey.de/24.0/lineage-24.0-20261215-unofficial-star2lte.zip (1.15 GB)

Download sudah diuji: HP bisa unduh via curl (F-Droid + krazey reachable).
