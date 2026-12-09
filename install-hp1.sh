#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
# AUTO INSTALLER - HP 1 jadi VPS Ubuntu
# Dijalankan di Termux HP 1 (bukan di proot, bukan di HP 2)
# Hasil akhir:
#  - Ubuntu jalan di proot-distro
#  - SSH Ubuntu di port 2222, user biasa (bukan root)
#  - Cloudflare Tunnel ke hp.dnstoreid.app -> ssh://localhost:2222
#  - HP 2 akses via Termius
#
# PENTING:
#  - Install Termux dari F-Droid, jangan dari Play Store (versi lama)
#  - Siapkan dulu Tunnel di Cloudflare Zero Trust:
#    Networks > Tunnels > Create tunnel (Cloudflared) > nama: hp1
#    Add Public Hostname: hp.dnstoreid.app
#    Service: SSH, URL: localhost:2222
#    Salin Token-nya, tempel HANYA di Termux HP 1 saat script meminta.
#    Jangan kirim token itu ke chat / orang lain.
# ============================================================
set -e

echo "=== HP 1 VPS Auto Installer ==="
echo "HP 1 = server, HP 2 = client Termius"
echo ""

# 1. Tanya username, password, token
read -p "Username Ubuntu (contoh: doni) [doni]: " VPS_USER
VPS_USER=${VPS_USER:-doni}

echo ""
echo "Buat password untuk user $VPS_USER (akan dipakai login Termius):"
read -s -p "Password: " VPS_PASS
echo ""
read -s -p "Ulangi password: " VPS_PASS2
echo ""
if [ "$VPS_PASS" != "$VPS_PASS2" ]; then
  echo "Password tidak sama. Jalankan ulang script."
  exit 1
fi
if [ -z "$VPS_PASS" ]; then
  echo "Password tidak boleh kosong."
  exit 1
fi

echo ""
echo "Tempel Cloudflare Tunnel Token (dari dashboard Cloudflare, diawali eyJ...):"
read -s -p "Tunnel Token: " CF_TOKEN
echo ""
if [ -z "$CF_TOKEN" ]; then
  echo "Token kosong. Buat dulu Tunnel di Cloudflare Zero Trust, lalu jalankan ulang."
  exit 1
fi

# Simpan token secara lokal di HP 1 saja, permission 600
echo "$CF_TOKEN" > "$HOME/.cloudflared-token"
chmod 600 "$HOME/.cloudflared-token"
# Hapus dari variabel shell history
unset CF_TOKEN

# 2. Update Termux dan install paket dasar
echo ""
echo "[1/6] Update Termux..."
pkg update -y
pkg upgrade -y
pkg install -y proot-distro openssh curl wget termux-tools

# 3. Install Ubuntu di proot
echo ""
echo "[2/6] Install Ubuntu (proot-distro)..."
if ! proot-distro list | grep -q "ubuntu"; then
  proot-distro install ubuntu
else
  echo "Ubuntu sudah terinstall, lanjut..."
fi

ROOTFS="$PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu"
if [ ! -d "$ROOTFS" ]; then
  echo "Gagal menemukan Ubuntu di $ROOTFS"
  exit 1
fi

# 4. Setup di dalam Ubuntu
echo ""
echo "[3/6] Setup SSH di dalam Ubuntu..."
cat > "$ROOTFS/root/setup-ubuntu.sh" <<EOS
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y openssh-server sudo curl wget nano htop git ca-certificates
mkdir -p /run/sshd

# Buat user kalau belum ada
if ! id -u "$VPS_USER" >/dev/null 2>&1; then
  useradd -m -s /bin/bash "$VPS_USER"
fi
echo "$VPS_USER:$VPS_PASS" | chpasswd
usermod -aG sudo "$VPS_USER"

# Konfigurasi SSH: port 2222, password boleh, root tidak boleh login
sed -i 's/^#*Port .*/Port 2222/' /etc/ssh/sshd_config || echo "Port 2222" >> /etc/ssh/sshd_config
grep -q "^Port 2222" /etc/ssh/sshd_config || echo "Port 2222" >> /etc/ssh/sshd_config
sed -i 's/^#*PasswordAuthentication .*/PasswordAuthentication yes/' /etc/ssh/sshd_config || true
grep -q "^PasswordAuthentication yes" /etc/ssh/sshd_config || echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config
sed -i 's/^#*PermitRootLogin .*/PermitRootLogin no/' /etc/ssh/sshd_config || true
grep -q "^PermitRootLogin no" /etc/ssh/sshd_config || echo "PermitRootLogin no" >> /etc/ssh/sshd_config

ssh-keygen -A || true
echo "Ubuntu setup selesai. User: $VPS_USER, SSH port: 2222"
EOS
chmod +x "$ROOTFS/root/setup-ubuntu.sh"
# proot-distro mengunci container kalau ada sesi login lain yang masih jalan
# (Error: container 'ubuntu' is busy). Matikan sesi lama dulu, lalu coba lagi.
echo "Menutup sesi login Ubuntu lama kalau ada..."
pkill -f "proot-distro.*ubuntu" 2>/dev/null || true
sleep 2
if ! proot-distro login ubuntu -- bash /root/setup-ubuntu.sh; then
  echo "Login pertama gagal (kemungkinan masih busy), coba matikan lagi dan ulangi..."
  pkill -9 -f proot 2>/dev/null || true
  sleep 2
  proot-distro login ubuntu -- bash /root/setup-ubuntu.sh
fi
rm -f "$ROOTFS/root/setup-ubuntu.sh"

# 5. Install cloudflared di Termux
echo ""
echo "[4/6] Install cloudflared..."
ARCH=$(uname -m)
case "$ARCH" in
  aarch64|arm64)
    CF_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64"
    ;;
  armv7l|armv8l|arm)
    CF_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm"
    ;;
  x86_64)
    CF_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64"
    ;;
  *)
    echo "Arsitektur tidak dikenal: $ARCH. Download manual cloudflared dari github.com/cloudflare/cloudflared"
    exit 1
    ;;
esac

curl -L -o "$HOME/cloudflared" "$CF_URL"
chmod +x "$HOME/cloudflared"
"$HOME/cloudflared" --version || true

# 6. Buat script start-vps.sh
echo ""
echo "[5/6] Buat start-vps.sh..."
cat > "$HOME/start-vps.sh" <<'EOS'
#!/data/data/com.termux/files/usr/bin/bash
# Jalankan ini setiap HP 1 restart, atau pasang di Termux:Boot
termux-wake-lock
echo "Menyalakan SSH Ubuntu di port 2222..."
proot-distro login ubuntu -- /usr/sbin/sshd || true
sleep 2
echo "Menyalakan Cloudflare Tunnel hp.dnstoreid.app..."
echo "Biarkan terminal ini tetap jalan. Jangan tutup Termux."
TOKEN=$(cat "$HOME/.cloudflared-token")
exec "$HOME/cloudflared" tunnel run --token "$TOKEN"
EOS
chmod +x "$HOME/start-vps.sh"

# 7. Termux:Boot autostart (kalau Termux:Boot terinstall)
mkdir -p "$HOME/.termux/boot"
cat > "$HOME/.termux/boot/start-vps" <<'EOS'
#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock
sleep 5
bash "$HOME/start-vps.sh"
EOS
chmod +x "$HOME/.termux/boot/start-vps" 2>/dev/null || true

echo ""
echo "[6/6] Selesai!"
echo ""
echo "=== LANGKAH SELANJUTNYA ==="
echo "1. Di HP 1, jalankan:  bash ~/start-vps.sh"
echo "   Biarkan Termux tetap jalan. Jangan tutup / jangan swipe."
echo "2. Matikan optimasi baterai untuk Termux & Termux:Boot,"
echo "   colok charger, dan pastikan data/WiFi HP 1 tetap on."
echo "3. Di HP 2, ikuti README-HP1.md bagian 'HP 2 - Termius'."
echo "   Termius konek ke 127.0.0.1:2222 setelah cloudflared jalan di HP 2,"
echo "   dengan username: $VPS_USER"
echo ""
echo "Tes cepat dari HP 1 (buka Termux baru):"
echo "  proot-distro login ubuntu"
echo "  lalu: whoami, hostname, apt list --installed | head"
