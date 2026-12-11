# Dnstore AI — HP 2 Client

Aplikasi Android untuk HP 2 (client). AI agent + terminal + monitoring + cloud browser + panel VPS untuk HP 1, dalam satu aplikasi.

- **Nama app:** Dnstore AI
- **Package:** `id.dnstore.aihp2`
- **Stack:** Kotlin + Jetpack Compose, minSdk 26, targetSdk 34
- **Desain:** Material 3 Expressive (2025/2026) — warna tonal tiga palet, kartu besar membulat 24dp, tombol pill, tipografi headline besar dan tebal, animasi spring / transisi tab yang halus, dark mode lengkap. Alur chat dibuat seperti aplikasi percakapan (bukan dashboard), dengan status berlapis dan avatar kustom — terinspirasi pola desain modern (termasuk pendekatan Meta/Muse yang mengutamakan percakapan), **tapi identitas, nama, logo, dan warna dibuat sendiri, bukan tiruan merek apa pun.**
- **Logo:** vektor sendiri — tumpukan server + spark (`res/drawable/ic_launcher.xml`, `ic_logo.xml`).

## Fitur lengkap

| Tab | Isi |
|---|---|
| Chat AI Agent | Kirim perintah teks, riwayat tersimpan lokal, jawaban streaming (SSE), tombol kirim/berhenti, salin jawaban, model picker |
| Provider AI | Base URL OpenAI-compatible (contoh `https://api.openrouter.ai/v1`), API Key (disimpan lokal terenkripsi), tombol **Tarik Model** (`GET {baseUrl}/models`), auto-refresh + tandai model baru, simpan provider + model |
| Terminal | SSH client ke HP 1 via sshj (0.41.2, `AndroidConfig`), preset Termux 8022 (`u0_a322`) dan Ubuntu 2222 (`doni`), log output scroll, tombol perintah cepat |
| Monitoring | Tes TCP SSH 8022 & 2222, cek HTTP `hp.dnstoreid.app`, `hermes-hp`, `rout-hp`, `cmd-hp`, statistik host via SSH (uptime, memori, disk), refresh manual + auto |
| Cloud Browser | WebView ke `https://hp.dnstoreid.app/` (ttyd) + shortcut hermes/rout/cmd, back/forward/reload, buka di browser luar |
| VPS | Panel kontrol HP 1 (status, Buka Termux, Jalankan Start VPS via Termux:API, Salin Perintah Termius) |
| Pengaturan | Provider, host HP 1 + password (terenkripsi lokal), tema sistem/gelap/terang, ukuran font, hapus riwayat, panduan Tailscale + Termius, tentang app |

## Cara build APK

### GitHub Actions (paling mudah — direkomendasikan)
1. Push proyek ini ke repo (mis. `DONIHR/dnstore-ai-hp2`), branch `main`.
2. Tab **Actions** → workflow **Build Debug APK** jalan otomatis.
3. Unduh artifact `dnstore-ai-debug-apk` → `app-debug.apk`, install di HP 2.

### Android Studio
Open folder proyek → tunggu Gradle sync → **Build > Build APK(s)**, atau `./gradlew assembleDebug` → `app/build/outputs/apk/debug/app-debug.apk`.

## Cara isi provider + tes pertama

1. Buka app → tab **Chat** → **Atur Provider AI**.
2. Isi **Base URL**, contoh: `https://api.openrouter.ai/v1`
3. Isi **API Key** provider kamu (didapat dari dashboard provider itu).
4. Ketuk **Simpan**, lalu **Tarik Model** — daftar model muncul, pilih satu (model baru ditandai **BARU**).
5. Kembali ke Chat, kirim perintah, misalnya: `halo, siapa kamu?`
6. Untuk Terminal/Monitoring: pastikan HP 1 dan HP 2 sama-sama login **Tailscale**, sshd HP 1 jalan di port 8022, lalu isi password SSH di **Pengaturan → Host HP 1**.

## Batasan jujur — baca dulu

- **App ini client.** Server tetap HP 1 lewat Tailscale. Tanpa Tailscale + sshd HP 1 yang jalan, Terminal dan Monitoring **tidak jalan**.
- **Tanpa API key provider sendiri, AI Agent tidak jalan.** Dnstore AI tidak punya server AI sendiri; jawaban datang dari provider yang kamu isi. Key hanya dikirim ke base URL yang kamu isi, tidak ke mana pun.
- **Kunci dan password hanya tersimpan di HP 2 ini** (EncryptedSharedPreferences). Tidak ada yang di-hardcode di kode — silakan cari: tidak ada `sk-`, password, atau token di source.
- **Tidak ada server Muse atau Meta di belakang app ini.**
- **Cloudflare Tunnel bukan SSH Termius.** `hp.dnstoreid.app` adalah terminal web (ttyd). Termius HP 2 tetap pakai IP Tailscale HP 1 port 8022.
- **Terminal bukan emulator PTY penuh.** Satu perintah = satu SSH exec channel; output ditampilkan di log. Untuk sesi interaktif penuh, pakai Termius atau terminal web.
- **Fingerprint host SSH:** build ini menerima host key apa pun pada koneksi pertama dan menampilkannya di log — untuk pengerasan, pin fingerprint yang tampil dan ganti `PromiscuousVerifier` di `SshRepository.kt` dengan pengecekan fingerprint.
- **Belum dikompilasi di VM ini** (tidak ada Java/Gradle di sini). Kompilasi pertama harus lewat GitHub Actions atau Android Studio; struktur, import, dan API Compose sudah dicek manual.

## Struktur proyek

```
app/src/main/java/id/dnstore/aihp2/
  MainActivity.kt            # bottom nav 6 tab + transisi + overlay Provider
  data/
    AppSettings.kt           # SharedPreferences + EncryptedSharedPreferences
    AiRepository.kt          # OpenAI-compatible /chat/completions (SSE) + /models
    SshRepository.kt         # sshj exec + probe
    MonitorRepository.kt     # TCP/HTTP sweep + statistik host via SSH
  ui/theme/                  # Color.kt, Theme.kt, Type.kt (M3 Expressive)
  ui/components/Common.kt    # GradientHeader, StatusCard, StatusDot, ShimmerBar
  ui/chat/                   # ChatScreen.kt + ChatViewModel.kt
  ui/provider/ProviderScreen.kt
  ui/terminal/               # TerminalScreen.kt + TerminalViewModel.kt
  ui/monitor/MonitorScreen.kt
  ui/browser/CloudBrowserScreen.kt
  ui/vps/VpsScreen.kt
  ui/settings/SettingsScreen.kt
```

## Riset desain (sumber)

- Material 3 Expressive (Android 16, 2025): frosted blur, tiga palet tonal, bentuk besar membulat, tipografi tebal, animasi spring — evolusi Material 3, bukan "Material 4".
- Pola percakapan AI modern: permukaan chat seperti aplikasi pesan, status berlapis (ringkas → proses → detail), UI generatif sesuai konteks — diterapkan sebagai alur sendiri, bukan tiruan.
- sshj: client SSH Java yang maintained, `AndroidConfig`, Apache-2.0; rilis terakhir yang dicek 0.41.2 (2026-10-12). Fallback bila bermasalah di perangkat: ConnectBot sshlib.
