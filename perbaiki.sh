#!/data/data/com.termux/files/usr/bin/bash
# ══════════════════════════════════════════════════════════════════════
#  perbaiki.sh — tulis ulang konfigurasi sshd di rootfs Ubuntu yang SUDAH ada
#
#  Dipakai kalau setup.sh gagal di langkah "konfigurasi sshd" tapi Ubuntu
#  sudah terpasang. Tidak mengunduh/memasang ulang apa pun — hanya:
#    1. deteksi lokasi rootfs yang benar
#    2. tulis /etc/ssh/sshd_hp.conf
#    3. pastikan privsep user sshd ada
#    4. verifikasi dengan sshd -t
#
#  Pakai:  bash perbaiki.sh
# ══════════════════════════════════════════════════════════════════════
set -u

DISTRO="ubuntu"
LOCAL_PORT="8022"
ROOT_PASS="root"

if [ -t 1 ]; then
  OK=$'\033[1;32m'; ER=$'\033[1;31m'; IN=$'\033[1;36m'; WR=$'\033[1;33m'; EN=$'\033[0m'
else
  OK=""; ER=""; IN=""; WR=""; EN=""
fi
ok(){   printf '%s  ✔%s %s\n' "$OK" "$EN" "$*"; }
info(){ printf '%s  →%s %s\n' "$IN" "$EN" "$*"; }
warn(){ printf '%s  !%s %s\n' "$WR" "$EN" "$*"; }
err(){  printf '%s  ✘%s %s\n' "$ER" "$EN" "$*"; }
die(){  err "$*"; exit 1; }

[ -d "/data/data/com.termux" ] || die "Jalankan ini di Termux."
command -v proot-distro >/dev/null 2>&1 || die "proot-distro tidak ada. Jalankan setup.sh dulu."

# ── 1. deteksi rootfs: pilih yang benar-benar berisi Ubuntu + sshd ──
base="$PREFIX/var/lib/proot-distro"
baru="$base/containers/$DISTRO/rootfs"
lama="$base/installed-rootfs/$DISTRO"

RD=""
for c in "$baru" "$lama"; do
  if [ -f "$c/etc/os-release" ] && [ -x "$c/usr/sbin/sshd" ]; then RD="$c"; break; fi
done
# kalau tak ada yang lengkap, pakai yang punya os-release
if [ -z "$RD" ]; then
  for c in "$baru" "$lama"; do
    [ -f "$c/etc/os-release" ] && { RD="$c"; break; }
  done
fi
[ -n "$RD" ] || die "rootfs Ubuntu tidak ditemukan di containers/ maupun installed-rootfs/"

info "rootfs: $RD"
if [ -f "$RD/etc/os-release" ]; then
  info "sistem: $(grep -m1 '^PRETTY_NAME=' "$RD/etc/os-release" | cut -d'"' -f2)"
fi
[ -x "$RD/usr/sbin/sshd" ] || die "openssh-server belum terpasang di rootfs ini. Jalankan setup.sh."
echo

# ── 2. tulis konfigurasi sshd ──
info "menyiapkan direktori…"
mkdir -p "$RD/etc/ssh" "$RD/run/sshd" "$RD/var/run/sshd" || die "tidak bisa menulis ke $RD"

info "menulis sshd_hp.conf…"
cat > "$RD/etc/ssh/sshd_hp.conf" <<CONF || die "gagal menulis konfigurasi"
Port $LOCAL_PORT
ListenAddress 127.0.0.1
HostKey /etc/ssh/ssh_host_ed25519_key
HostKey /etc/ssh/ssh_host_rsa_key
PidFile /run/sshd_hp.pid
PermitRootLogin yes
PasswordAuthentication yes
KbdInteractiveAuthentication no
UsePAM no
AllowUsers root
PermitEmptyPasswords no
MaxAuthTries 4
MaxStartups 10:30:60
LoginGraceTime 25
ClientAliveInterval 30
ClientAliveCountMax 3
TCPKeepAlive yes
UseDNS no
PrintMotd no
PrintLastLog no
X11Forwarding no
AllowAgentForwarding no
AllowTcpForwarding yes
PermitTunnel no
Subsystem sftp internal-sftp
LogLevel INFO
CONF

[ -s "$RD/etc/ssh/sshd_hp.conf" ] || die "berkas konfigurasi kosong setelah ditulis"
ok "sshd_hp.conf: $(wc -c < "$RD/etc/ssh/sshd_hp.conf") bytes"
echo

# ── 3. host keys ──
if [ ! -f "$RD/etc/ssh/ssh_host_ed25519_key" ]; then
  info "membuat host key…"
  proot-distro login "$DISTRO" -- /usr/bin/ssh-keygen -A >/dev/null 2>&1 || \
    warn "ssh-keygen -A gagal (mungkin sudah ada key)"
fi
ok "host key siap"
echo

# ── 4. privsep user ──
if ! grep -q '^sshd:' "$RD/etc/passwd" 2>/dev/null; then
  info "menambahkan privsep user sshd…"
  grep -q '^sshd:' "$RD/etc/group" 2>/dev/null || echo 'sshd:x:74:' >> "$RD/etc/group"
  echo 'sshd:x:74:74:Privilege-sep SSH:/run/sshd:/usr/sbin/nologin' >> "$RD/etc/passwd"
fi
ok "privsep user sshd ada"
echo

# ── 5. password root ──
info "mengatur password root…"
if proot-distro login "$DISTRO" -- /bin/bash -lc "echo 'root:$ROOT_PASS' | chpasswd" >/dev/null 2>&1; then
  ok "password root disetel dengan chpasswd"
else
  warn "chpasswd gagal, menulis hash langsung ke /etc/shadow…"
  hash=$(proot-distro login "$DISTRO" -- /bin/bash -lc "openssl passwd -6 '$ROOT_PASS'" 2>/dev/null | tr -d '\r' | tail -1)
  [ -n "$hash" ] || die "gagal membuat hash password"
  awk -v h="$hash" 'BEGIN{FS=OFS=":"} $1=="root"{$2=h} {print}' \
    "$RD/etc/shadow" > "$RD/etc/shadow.tmp" && mv "$RD/etc/shadow.tmp" "$RD/etc/shadow"
  chmod 640 "$RD/etc/shadow"
  ok "password root ditulis ke /etc/shadow"
fi
echo

# ── 6. verifikasi ──
info "memverifikasi konfigurasi dengan sshd -t…"
out=$(proot-distro login "$DISTRO" -- /usr/sbin/sshd -t -f /etc/ssh/sshd_hp.conf 2>&1)
rc=$?
if [ "$rc" -ne 0 ] || [ -n "$out" ]; then
  warn "---- keluaran sshd -t ----"
  printf '%s\n' "$out" | sed 's/^/     /'
  die "konfigurasi masih belum valid"
fi
ok "konfigurasi VALID"
echo

cat <<EOF
  ╔══════════════════════════════════════════════════════╗
  ║  SELESAI — konfigurasi sshd sudah benar              ║
  ╚══════════════════════════════════════════════════════╝

  Nyalakan service:

      bash ~/.hp-ssh/start.sh
      bash ~/.hp-ssh/status.sh

  Lalu dari HP lain / laptop:

      ssh root@hp.dnstoreid.app -p 2202

EOF
