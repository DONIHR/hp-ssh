#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
# JALUR A - TAILSCALE: HP 1 jadi server SSH untuk Termius HP 2
# Dijalankan di Termux HP 1 (bukan di proot, bukan di HP 2)
# Hasil akhir:
#  - SSH Termux jalan di port 8022 (bawaan Termux, tanpa Ubuntu)
#  - HP 2 konek lewat Termius ke IP Tailscale HP 1 (100.x.x.x)
#  - Tidak butuh Cloudflare Tunnel, tidak butuh token, tidak
#    butuh install Ubuntu / proot-distro.
#
# Syarat sebelum jalanin script ini:
#  - Termux dari F-Droid (bukan Play Store)
#  - Install aplikasi Tailscale di HP 1 DAN HP 2, login akun
#    yang sama di keduanya, lalu catat IP Tailscale HP 1
#    yang tampil di aplikasi Tailscale (100.x.x.x).
# ============================================================
set -e

echo "=== HP 1 - Setup SSH untuk Tailscale (Jalur A) ==="
echo "HP 1 = server, HP 2 = client Termius via Tailscale"
echo ""

# 1. Update Termux dan install SSH + termux-services
echo "[1/3] Install openssh + termux-services..."
pkg update -y
pkg install -y openssh termux-services

# 2. Buat password Termux (ini password login Termius nanti)
echo ""
echo "[2/3] Buat password Termux."
echo "Password ini dipakai untuk login di Termius HP 2."
passwd

# 3. Nyalakan sshd dan buat autostart saat HP reboot
echo ""
echo "[3/3] Menyalakan sshd (port 8022)..."
# Buat host key dulu kalau belum ada, kalau tidak sshd diam-diam gagal.
ssh-keygen -A 2>/dev/null || true
# Idempotent: kalau sshd sudah jalan, jangan gagal (set -e) — lanjut saja.
sshd 2>&1 || echo "sshd sudah jalan, atau port 8022 sudah dipakai — lanjut."
sleep 1
pgrep -a sshd || echo "PERINGATAN: sshd tidak terlihat di pgrep, cek manual dengan: sshd"
# sv-enable sering gagal dengan "unable to change to service directory"
# kalau direktori service belum ada — jangan sampai itu membunuh script (set -e).
mkdir -p "$PREFIX/var/service" 2>/dev/null || true
sv-enable sshd 2>&1 || echo "sv-enable gagal (tidak fatal) — autostart lewat Termux:Boot di bawah tetap dibuat."

# Autostart sshd setelah restart (butuh aplikasi Termux:Boot dari F-Droid)
mkdir -p "$HOME/.termux/boot"
cat > "$HOME/.termux/boot/start-sshd" <<'EOS'
#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock
sshd 2>/dev/null || true
EOS
chmod +x "$HOME/.termux/boot/start-sshd" 2>/dev/null || true
echo "Autostart sshd dibuat di ~/.termux/boot/start-sshd (butuh Termux:Boot)."

echo ""
echo "=== SELESAI ==="
echo "Username Termux HP 1 (pakai ini di Termius):"
whoami
echo ""
echo "Port SSH Termux: 8022"
echo "Hostname di Termius: IP Tailscale HP 1 (lihat di aplikasi"
echo "Tailscale HP 1, bentuknya 100.x.x.x) — BUKAN hp.dnstoreid.app"
echo ""
echo "Tes dari HP 1 sendiri (opsional):"
echo "  ssh -p 8022 \$(whoami)@127.0.0.1"
echo ""
echo "Kalau HP restart, buka Termux lalu jalankan: sshd"
echo "Atau install Termux:Boot supaya sshd jalan otomatis."
echo ""
echo "Mau terminal Ubuntu (bukan cuma Termux)? Setelah konek di Termius,"
echo "ketik di sesi SSH itu:  proot-distro login ubuntu"
echo "Ubuntu yang sudah terinstall di HP 1 bisa dipakai dari situ —"
echo "tidak perlu SSH port 2222 dan tidak perlu Cloudflare Tunnel."
