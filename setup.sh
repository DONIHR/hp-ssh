#!/data/data/com.termux/files/usr/bin/bash
# ══════════════════════════════════════════════════════════════════════════
#  HP-SSH v2.0  ·  Android (Termux) jadi server yang bisa diakses via domain
#
#      ssh root@hp.dnstoreid.app -p 2202
#
#  Termasuk: Ubuntu 24.04 (proot) + OpenSSH + reverse tunnel ke VPS
#            git + GitHub CLI (gh) siap dipakai dari HP
#
#  Aman dijalankan berkali-kali. Tidak memuat rahasia apa pun.
#  Pakai: bash setup.sh
# ══════════════════════════════════════════════════════════════════════════
set -u

VERSION="3.3"
DOMAIN="hp.dnstoreid.app"
VPS_HOST="81.27.101.10"
VPS_USER="hptunnel"
REMOTE_PORT="2202"
LOCAL_PORT="8022"
ROOT_PASS="root"
DISTRO="ubuntu"
BASE="$HOME/.hp-ssh"
LOG="$BASE/hp.log"

if [ -t 1 ]; then
  OK=$'\033[1;32m'; ER=$'\033[1;31m'; IN=$'\033[1;36m'
  WR=$'\033[1;33m'; DM=$'\033[2m';    EN=$'\033[0m'
else
  OK=""; ER=""; IN=""; WR=""; DM=""; EN=""
fi
ok(){   printf '%s  ✔%s %s\n' "$OK" "$EN" "$*"; }
info(){ printf '%s  →%s %s\n' "$IN" "$EN" "$*"; }
warn(){ printf '%s  !%s %s\n' "$WR" "$EN" "$*"; }
err(){  printf '%s  ✘%s %s\n' "$ER" "$EN" "$*"; }
die(){
  err "$*"
  # tampilkan diagnosa supaya user cukup kirim satu layar, tanpa skrip tambahan
  if [ "${_DIAG_DONE:-0}" = "0" ]; then
    _DIAG_DONE=1
    command -v diagnosa >/dev/null 2>&1 && diagnosa
  fi
  exit 1
}

banner(){
  printf '\n%s' "$IN"
  cat <<'EOF'
  ┌──────────────────────────────────────────────────┐
  │   HP-SSH · Android sebagai remote server         │
  │   ssh root@hp.dnstoreid.app -p 2202              │
  └──────────────────────────────────────────────────┘
EOF
  printf '%s\n' "$EN"
}

# Diagnosa otomatis: dipanggil saat gagal, supaya user tidak perlu skrip lain.
diagnosa(){
  printf '\n%s' "$WR"
  echo "─────────── DIAGNOSA OTOMATIS ───────────"
  printf '%s' "$EN"
  echo "  versi skrip : $VERSION"
  echo "  arsitektur  : $(uname -m)"
  echo "  Termux      : $([ -d /data/data/com.termux ] && echo ya || echo TIDAK)"
  echo "  termux-prefix: $PREFIX"
  echo
  echo "  ── paket ──"
  for p in openssh proot-distro autossh sshpass curl git; do
    v=$(dpkg -s "$p" 2>/dev/null | awk '/^Version:/{print $2}')
    printf '    %-14s %s\n' "$p" "${v:-TIDAK ADA}"
  done
  echo "    proot-distro versi: $(proot-distro --version 2>/dev/null | head -1)"
  echo
  echo "  ── curl ──"
  curl --version >/dev/null 2>&1 && echo "    ✔ $(curl --version | head -1)" \
    || echo "    ✘ RUSAK: $(curl --version 2>&1 | head -1)"
  echo
  echo "  ── layout rootfs ──"
  local b="$PREFIX/var/lib/proot-distro"
  echo "    base: $b"
  for p in "$b/containers/$DISTRO/rootfs" "$b/installed-rootfs/$DISTRO"; do
    if [ -d "$p" ]; then
      printf '    ADA  %s\n' "$p"
      printf '         os-release: %s\n' "$(grep -m1 PRETTY_NAME "$p/etc/os-release" 2>/dev/null | cut -d'"' -f2 || echo '-')"
      printf '         sshd       : %s\n' "$([ -x "$p/usr/sbin/sshd" ] && echo ada || echo TIDAK)"
      printf '         sshd_hp.conf: %s\n' "$([ -f "$p/etc/ssh/sshd_hp.conf" ] && echo "$(wc -c < "$p/etc/ssh/sshd_hp.conf") bytes" || echo TIDAK ADA)"
    else
      printf '    --   %s (tidak ada)\n' "$p"
    fi
  done
  echo
  echo "  ── sshd -t (kalau bisa) ──"
  proot-distro login "$DISTRO" -- /usr/sbin/sshd -t -f /etc/ssh/sshd_hp.conf 2>&1 | head -5 | sed 's/^/    /' || echo "    (tidak bisa dijalankan)"
  echo
  echo "  ── log terakhir ──"
  tail -8 "$LOG" 2>/dev/null | sed 's/^/    /' || echo "    (kosong)"
  echo "─────────────────────────────────────────"
  echo "  Kirim seluruh teks di atas ke admin."
  echo
}

# ──────────────────────────── 1. prasyarat ────────────────────────────

# Ruang bebas dalam MB. Beberapa perangkat/ROM membuat `df -P` gagal atau
# memberi kolom kosong, jadi coba beberapa cara sebelum menyerah.
# Mengembalikan string kosong bila semua cara gagal (JANGAN dianggap 0).
free_space_mb(){
  local v=""
  # cara 1: df -Pm (POSIX, paling umum)
  v=$(df -Pm "${HOME:-/data/data/com.termux/files/home}" 2>/dev/null | awk 'NR==2{print $4}')
  case "$v" in ''|*[!0-9]*) v="" ;; *) printf '%s' "$v"; return 0 ;; esac
  # cara 2: df tanpa -P (busybox/toybox kadang menolak -P)
  v=$(df -m "$HOME" 2>/dev/null | awk 'NR==2{print $4}')
  case "$v" in ''|*[!0-9]*) v="" ;; *) printf '%s' "$v"; return 0 ;; esac
  # cara 3: df -k lalu konversi (paling banyak didukung)
  v=$(df -k "$HOME" 2>/dev/null | awk 'NR==2{print $4}')
  case "$v" in
    ''|*[!0-9]*) v="" ;;
    *) printf '%s' "$((v / 1024))"; return 0 ;;
  esac
  # cara 4: statfs lewat /proc (Linux: blok tersedia * ukuran blok)
  if [ -r /proc/mounts ]; then
    v=$(df "${HOME:-/}" 2>/dev/null | awk 'NR==2{print $4}')
    case "$v" in
      ''|*[!0-9]*) v="" ;;
      *) printf '%s' "$((v / 1024))"; return 0 ;;   # df default = KB
    esac
  fi
  printf ''   # gagal terukur — pemanggil harus memperlakukan ini khusus
}

preflight(){
  banner
  case "$(uname -m)" in
    aarch64|arm64|x86_64|i686|armv7l|arm) : ;;
    *) die "Arsitektur $(uname -m) tidak didukung." ;;
  esac
  [ -d "/data/data/com.termux" ] || die "Ini bukan Termux. Jalankan dari aplikasi Termux."

  local free_mb
  free_mb=$(free_space_mb)
  if [ -n "$free_mb" ]; then
    info "arsitektur $(uname -m) · sisa ruang ${free_mb} MB · skrip v$VERSION"
  else
    info "arsitektur $(uname -m) · sisa ruang tidak terdeteksi · skrip v$VERSION"
  fi

  # Kosong BUKAN berarti penyimpanan penuh. Hanya berhenti bila angkanya
  # benar-benar terbaca DAN memang kurang; kalau tidak terukur, lanjut saja
  # dan biarkan kegagalan nyata (bila ada) muncul saat instalasi.
  case "${free_mb:-}" in
    ''|*[!0-9]*)
      warn "ruang bebas tidak terdeteksi (df tidak memberi angka) — lanjut tanpa cek"
      ;;
    *)
      if [ "$free_mb" -lt 2500 ]; then
        die "Butuh ±2.5 GB bebas, tersedia ${free_mb} MB. Kosongkan penyimpanan dulu."
      fi
      ;;
  esac

  mkdir -p "$BASE" "$HOME/.termux/boot"
  chmod 700 "$BASE"
  ok "prasyarat lolos"
}

# ─────────────────────────── 2. paket Termux ──────────────────────────
install_pkg(){
  info "memperbarui indeks paket Termux…"
  yes | pkg update -y >/dev/null 2>&1 || true
  local need=() p
  for p in openssh proot-distro autossh sshpass curl git gh; do
    dpkg -s "$p" >/dev/null 2>&1 || need+=("$p")
  done
  if [ ${#need[@]} -gt 0 ]; then
    info "memasang: ${need[*]}"
    yes | pkg install -y "${need[@]}" >/dev/null 2>&1 \
      || die "gagal: pkg install ${need[*]}"
  fi
  for p in proot-distro ssh autossh sshpass curl git gh; do
    command -v "$p" >/dev/null 2>&1 || die "'$p' tidak ada setelah instalasi."
  done
  ok "paket Termux lengkap (termasuk git + gh)"
}

# ──────────────────── 3. Ubuntu + OpenSSH di dalamnya ─────────────────

# Lokasi rootfs bergantung versi proot-distro:
#   baru (2026+):  $PREFIX/var/lib/proot-distro/containers/<nama>/rootfs
#   lama        :  $PREFIX/var/lib/proot-distro/installed-rootfs/<nama>
# Salah tebak = konfigurasi ditulis ke tempat yang tidak dibaca sshd.
rootfs_dir(){
  local base="$PREFIX/var/lib/proot-distro"
  local baru="$base/containers/$DISTRO/rootfs"
  local lama="$base/installed-rootfs/$DISTRO"

  # Kalau keduanya ada (sisa skrip lama), pilih yang benar-benar berisi Ubuntu.
  # containers/ bisa ada tapi kosong; installed-rootfs/ bisa sisa setengah jadi.
  if [ -d "$baru" ] && [ -d "$lama" ]; then
    if [ -f "$baru/etc/os-release" ] && [ -x "$baru/usr/sbin/sshd" ]; then
      printf '%s' "$baru"; return 0
    fi
    if [ -f "$lama/etc/os-release" ] && [ -x "$lama/usr/sbin/sshd" ]; then
      printf '%s' "$lama"; return 0
    fi
    if [ -f "$baru/etc/os-release" ]; then printf '%s' "$baru"; return 0; fi
    if [ -f "$lama/etc/os-release" ]; then printf '%s' "$lama"; return 0; fi
    printf '%s' "$baru"; return 0
  fi

  if [ -d "$baru" ]; then printf '%s' "$baru"; return 0; fi
  if [ -d "$lama" ]; then printf '%s' "$lama"; return 0; fi
  # belum terpasang: tebak dari ada/tidaknya direktori containers
  if [ -d "$base/containers" ]; then printf '%s' "$baru"; else printf '%s' "$lama"; fi
}

setup_distro(){
  local rd
  rd="$(rootfs_dir)"

  # ── TAHAP: apakah Ubuntu sudah terpasang? ──
  if [ ! -d "$rd" ] || [ ! -f "$rd/etc/os-release" ]; then
    info "memasang Ubuntu… (±400 MB, sebaiknya WiFi)"
    proot-distro install "$DISTRO" >/dev/null 2>&1 || die "proot-distro gagal memasang Ubuntu."
    rd="$(rootfs_dir)"   # lokasi bisa berubah setelah install
  else
    info "Ubuntu sudah terpasang, dilewati"
  fi
  if [ ! -d "$rd" ] || [ ! -f "$rd/etc/os-release" ]; then
    die "rootfs tidak ditemukan setelah instalasi (dicek: containers/ dan installed-rootfs/)"
  fi
  ok "rootfs: $rd"

  # ── TAHAP: apakah OpenSSH sudah ada? ──
  if [ -x "$rd/usr/sbin/sshd" ] && [ -f "$rd/etc/ssh/sshd_config" ]; then
    info "OpenSSH sudah terpasang, dilewati"
  else
    info "memasang OpenSSH + git di dalam Ubuntu…"
    proot-distro login "$DISTRO" -- /bin/bash -lc '
    export DEBIAN_FRONTEND=noninteractive TMPDIR=/tmp
    printf "#!/bin/sh\nexit 101\n" > /usr/sbin/policy-rc.d
    chmod +x /usr/sbin/policy-rc.d
    # /etc/ssh WAJIB ada sebelum konfigurasi ditulis, dan /run/sshd untuk privsep.
    # JANGAN pakai /var/run/sshd — di Ubuntu baru /var/run adalah symlink ke /run.
    mkdir -p /etc/ssh /run/sshd /var/log

    if ! dpkg -s openssh-server >/dev/null 2>&1; then
      apt-get update -qq >/dev/null 2>&1 || true
      mkdir -p /etc/ssh /run/sshd
      apt-get install -y --no-install-recommends openssh-server passwd \
        >/dev/null 2>&1 || true
    fi

    if ! dpkg -s openssh-server 2>/dev/null | grep -q "^Status: install ok installed"; then
      mkdir -p /run/sshd
      if ! id sshd >/dev/null 2>&1; then
        groupadd -f -g 74 sshd 2>/dev/null || true
        useradd -g sshd -u 74 -s /usr/sbin/nologin -d /run/sshd sshd 2>/dev/null || true
      fi
      dpkg --configure -a >/dev/null 2>&1 || true
      /var/lib/dpkg/info/openssh-server.postinst configure >/dev/null 2>&1 || true
    fi

    # privsep user sshd wajib ada walau postinst dikira berhasil
    mkdir -p /run/sshd
    if ! id sshd >/dev/null 2>&1; then
      groupadd -f -g 74 sshd 2>/dev/null || true
      useradd -g sshd -u 74 -s /usr/sbin/nologin -d /run/sshd sshd 2>/dev/null || true
    fi

    [ -x /usr/sbin/sshd ]       || { echo "GAGAL: /usr/sbin/sshd tidak ada";  exit 1; }
    [ -f /etc/ssh/sshd_config ]  || { echo "GAGAL: sshd_config tidak ada";    exit 1; }
    ssh-keygen -A >/dev/null 2>&1 || true

    # git + curl supaya bisa bikin repo dari dalam SSH
    apt-get install -y --no-install-recommends git curl ca-certificates >/dev/null 2>&1 || true

    # GitHub CLI: versi apt Ubuntu terlalu tua, ambil .deb resmi (amd64/arm64)
    if ! command -v gh >/dev/null 2>&1; then
      AGH=$(dpkg --print-architecture)
      GHV=$(curl -fsSL --max-time 20 https://api.github.com/repos/cli/cli/releases/latest 2>/dev/null \
            | grep -oP "\"tag_name\": \"v\K[0-9.]+" | head -1)
      [ -n "$GHV" ] || GHV="2.106.1"
      if curl -fsSL --max-time 120 -o /tmp/gh.deb \
           "https://github.com/cli/cli/releases/download/v${GHV}/gh_${GHV}_linux_${AGH}.deb" 2>/dev/null; then
        dpkg -i /tmp/gh.deb >/dev/null 2>&1 || apt-get install -yf >/dev/null 2>&1 || true
        rm -f /tmp/gh.deb
      fi
    fi
    command -v gh >/dev/null 2>&1 && echo "GH: $(gh --version | head -1)" || echo "GH: tidak tersedia (opsional)"

    echo "OK: $(/usr/sbin/sshd -V 2>&1 | head -1)"
  ' >"$BASE/ubuntu-setup.log" 2>&1 || true

  if grep -q "^OK:" "$BASE/ubuntu-setup.log" 2>/dev/null; then
    ok "OpenSSH $(sed -n 's/^OK: //p' "$BASE/ubuntu-setup.log" | head -1)"
  else
    warn "---- log Ubuntu ----"
    tail -15 "$BASE/ubuntu-setup.log" 2>/dev/null | sed 's/^/     /'
    die "OpenSSH gagal disiapkan (log: $BASE/ubuntu-setup.log)"
  fi
  fi
}

# ─────────────────── 4. konfigurasi sshd + password root ──────────────
configure_sshd(){
  local rd
  rd="$(rootfs_dir)"
  # /etc/ssh harus ada SEBELUM penulisan konfigurasi — di rootfs yang belum
  # pernah memasang openssh-server, direktori ini belum ada.
  #
  # PENTING: di Ubuntu baru /var/run adalah SYMLINK ke /run. Membuat
  # "$rd/var/run/sshd" gagal ("File exists") karena menulis di atas symlink.
  # Jadi cukup buat target aslinya: $rd/run/sshd.
  mkdir -p "$rd/etc/ssh" "$rd/run/sshd" 2>/dev/null
  [ -d "$rd/etc/ssh" ] || die "tidak bisa menulis ke rootfs: $rd/etc/ssh"
  [ -d "$rd/run/sshd" ] || mkdir -p "$rd/run" 2>/dev/null
  [ -d "$rd/run/sshd" ] || die "tidak bisa membuat $rd/run/sshd"

  # beri tahu versi Ubuntu yang benar-benar terpasang (bisa 24.04 atau lebih baru)
  if [ -r "$rd/etc/os-release" ]; then
    info "rootfs: $(grep -m1 '^PRETTY_NAME=' "$rd/etc/os-release" | cut -d'"' -f2)"
  fi

  cat > "$rd/etc/ssh/sshd_hp.conf" <<CONF || die "gagal menulis sshd_hp.conf"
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

  # pastikan benar-benar tertulis, bukan berkas kosong
  if [ ! -s "$rd/etc/ssh/sshd_hp.conf" ]; then
    die "sshd_hp.conf kosong setelah ditulis: $rd/etc/ssh/sshd_hp.conf"
  fi

  # Password root: chpasswd bisa gagal bila modul PAM belum lengkap
  # (terjadi di Ubuntu baru saat rootfs belum punya libpam-modules).
  # Fallback: tulis hash langsung ke /etc/shadow.
  if ! proot-distro login "$DISTRO" -- /bin/bash -lc "echo 'root:$ROOT_PASS' | chpasswd" 2>/dev/null; then
    warn "chpasswd gagal, menulis hash langsung ke /etc/shadow…"
    local hash
    hash=$(proot-distro login "$DISTRO" -- /bin/bash -lc "openssl passwd -6 '$ROOT_PASS' 2>/dev/null || python3 -c \"import crypt;print(crypt.crypt('$ROOT_PASS','\\\$6\\\$' + __import__('os').urandom(8).hex()))\" 2>/dev/null" 2>/dev/null | tr -d '\r' | tail -1)
    if [ -n "$hash" ]; then
      printf 'root:%s\n' "$hash" > "$rd/etc/shadow.new"
      awk -v h="root:$hash" 'BEGIN{split(h,a,":"); got=a[2]} $0 ~ /^root:/{split($0,b,":"); print "root:" got ":" b[3] ":" b[4] ":" b[5] ":" b[6] ":" b[7] ":" b[8] ":" b[9]; next} {print}' \
        "$rd/etc/shadow" > "$rd/etc/shadow.tmp" && mv "$rd/etc/shadow.tmp" "$rd/etc/shadow"
      chmod 640 "$rd/etc/shadow"
      rm -f "$rd/etc/shadow.new"
      ok "password root ditulis langsung ke /etc/shadow"
    else
      die "gagal mengatur password root (chpasswd dan hash manual gagal)"
    fi
  fi

  local sshdt
  sshdt=$(proot-distro login "$DISTRO" -- /usr/sbin/sshd -t -f /etc/ssh/sshd_hp.conf 2>&1)
  if [ -n "$sshdt" ] || ! proot-distro login "$DISTRO" -- /usr/sbin/sshd -t -f /etc/ssh/sshd_hp.conf >/dev/null 2>&1; then
    warn "---- pesan sshd -t ----"
    printf '%s\n' "$sshdt" | sed 's/^/     /'
    die "konfigurasi sshd tidak valid"
  fi

  ok "sshd: 127.0.0.1:$LOCAL_PORT · user root · password aktif"
}

# ────────────── 5. kunci tunnel — DIBUAT DI HP, BUKAN DIUNDUH ─────────
setup_key(){
  local k="$BASE/tunnel_key"
  if [ -f "$k" ] && grep -q "PRIVATE KEY" "$k" 2>/dev/null; then
    info "kunci tunnel sudah ada, dipakai ulang"
  else
    info "membuat kunci tunnel baru di HP ini…"
    rm -f "$k" "$k.pub"
    ssh-keygen -t ed25519 -N "" -C "hp-termux-tunnel-$(date +%Y%m%d)" -f "$k" >/dev/null 2>&1 \
      || die "gagal membuat kunci tunnel"
    chmod 600 "$k"
    ok "kunci dibuat: $k"
  fi

  PUB="$(cat "$k.pub" 2>/dev/null)"
  [ -n "$PUB" ] || die "public key tidak terbaca"

  # Mode password sementara: kalau relay mengizinkan password untuk akun tunnel,
  # tulis kredensial ke berkas 600 supaya start.sh bisa memakainya.
  if [ -n "${TUNNEL_PASS:-}" ]; then
    printf '%s' "$TUNNEL_PASS" > "$BASE/tunnel_pass"
    chmod 600 "$BASE/tunnel_pass"
    ok "mode password tunnel aktif (berkas: $BASE/tunnel_pass)"
  fi

  printf '\n%s' "$IN"
  cat <<'PUBEOF'
  ┌──────────────────────────────────────────────────────────────┐
  │  PUBLIC KEY HP INI — kirim ke admin VPS (sekali saja)        │
  └──────────────────────────────────────────────────────────────┘
PUBEOF
  printf '%s\n\n' "$EN"
  printf '%s\n\n' "$PUB"
  printf '%s' "$DM"
  echo "  Salin baris di atas, kirim ke saya. Setelah dipasang di relay,"
  echo "  jalankan:  bash $BASE/start.sh"
  printf '%s\n' "$EN"
}

# ────────────────────── 6. script operasional ─────────────────────────
write_scripts(){

read -r -d '' LIB_PROC <<'LIBPROC'
# ── bantu proses (tanpa pgrep/pkill, aman di Termux) ──
cmd_of(){
  local c="" a
  [ -r "/proc/$1/cmdline" ] || return 0
  while IFS= read -r -d '' a; do c="$c$a "; done < "/proc/$1/cmdline" 2>/dev/null
  printf '%s' "${c% }"
}
pid_matches(){
  local pf="$1" pat="$2" p
  [ -f "$pf" ] || return 1
  p=$(cat "$pf" 2>/dev/null)
  [ -n "$p" ] && [ -d "/proc/$p" ] || return 1
  case "$(cmd_of "$p")" in *"$pat"*) return 0 ;; esac
  return 1
}
pid_alive(){ [ -f "$1" ] && local p=$(cat "$1" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
descendants(){
  local p="$1" c f
  f="/proc/$p/task/$p/children"
  [ -r "$f" ] || return 0
  for c in $(cat "$f" 2>/dev/null); do
    descendants "$c"
    printf '%s\n' "$c"
  done
}
kill_tree(){
  local p="$1" c
  [ -n "$p" ] && [ -d "/proc/$p" ] || return 0
  for c in $(descendants "$p"); do kill -9 "$c" 2>/dev/null; done
  kill -9 "$p" 2>/dev/null
}
port_open(){
  (exec 3<>/dev/tcp/127.0.0.1/"$1") >/dev/null 2>&1 && { exec 3<&- 3>&-; return 0; }
  return 1
}
# Apakah relay benar-benar meneruskan ke sshd HP? Baca banner SSH di port relay.
relay_live(){
  local host="$1" port="$2" banner=""
  { exec 3<>"/dev/tcp/$host/$port"; } 2>/dev/null || { exec 3<&- 3>&- 2>/dev/null; return 1; }
  IFS= read -r -t 8 -u 3 banner 2>/dev/null
  { exec 3<&- 3>&-; } 2>/dev/null
  case "$banner" in SSH-*) return 0 ;; esac
  return 1
}
ts(){ date '+%Y-%m-%d %H:%M:%S'; }
say(){ printf '%s %s\n' "$(ts)" "$*" >> "$LOG"; }
LIBPROC

# ---------- start.sh ----------
  cat > "$BASE/start.sh" <<'START'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/.hp-ssh"; LOG="$BASE/hp.log"
DISTRO="ubuntu"; LOCAL_PORT="8022"
VPS_HOST="81.27.101.10"; VPS_USER="hptunnel"; REMOTE_PORT="2202"
# Password tunnel (mode sementara) dibaca dari berkas izin 600, bukan ditanam.
if [ -s "$BASE/tunnel_pass" ]; then
  TUNNEL_PASS="$(cat "$BASE/tunnel_pass")"
else
  TUNNEL_PASS=""
fi
SSHD_PID="$BASE/sshd.pid"; TUNL_PID="$BASE/tunnel.pid"
mkdir -p "$BASE"; chmod 700 "$BASE"
#__LIBPROC__

command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock

# ── 1. sshd di dalam Ubuntu ──
# deteksi lokasi rootfs (layout proot-distro baru vs lama)
PRD="$PREFIX/var/lib/proot-distro"
if [ -d "$PRD/containers/$DISTRO/rootfs" ]; then
  ROOTFS="$PRD/containers/$DISTRO/rootfs"
else
  ROOTFS="$PRD/installed-rootfs/$DISTRO"
fi
L2S=""
if command -v proot >/dev/null 2>&1 && proot --help 2>&1 | grep -q -- "--link2symlink"; then
  L2S="--link2symlink"
fi
run_sshd(){
  if [ "$1" = "proot" ] && command -v proot >/dev/null 2>&1; then
    # HOME dikosongkan: kalau tidak, proot mem-bind $HOME host ke /root guest
    # sehingga isi /root milik Ubuntu tertutup oleh home Termux.
    env -u HOME proot $L2S -0 -r "$ROOTFS" \
      -b /dev -b /proc -b /sys -b /dev/urandom:/dev/random \
      -w /root \
      /usr/bin/env -i HOME=/root TERM=xterm \
        PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
      /usr/sbin/sshd -D -f /etc/ssh/sshd_hp.conf
  else
    env -u HOME proot-distro login "$DISTRO" -- /usr/sbin/sshd -D -f /etc/ssh/sshd_hp.conf
  fi
}

if port_open "$LOCAL_PORT"; then
  say "sshd sudah mendengarkan :$LOCAL_PORT"
else
  if pid_alive "$SSHD_PID"; then kill_tree "$(cat "$SSHD_PID")"; rm -f "$SSHD_PID"; fi
  run_sshd distro >>"$LOG" 2>&1 &
  echo $! > "$SSHD_PID"
  say "sshd dijalankan (pid $!)"
  for i in $(seq 1 20); do port_open "$LOCAL_PORT" && break; sleep 1; done
  if ! port_open "$LOCAL_PORT"; then
    say "cara pertama gagal, mencoba proot langsung…"
    kill_tree "$(cat "$SSHD_PID" 2>/dev/null)" 2>/dev/null; rm -f "$SSHD_PID"
    run_sshd proot >>"$LOG" 2>&1 &
    echo $! > "$SSHD_PID"
    for i in $(seq 1 20); do port_open "$LOCAL_PORT" && break; sleep 1; done
  fi
fi

if port_open "$LOCAL_PORT"; then
  say "sshd siap di 127.0.0.1:$LOCAL_PORT"
else
  say "GAGAL: sshd tidak membuka port $LOCAL_PORT"
  rm -f "$SSHD_PID"
  exit 1
fi

# ── 2. reverse tunnel ke VPS ──
if pid_matches "$TUNL_PID" "autossh"; then
  say "tunnel sudah jalan (pid $(cat "$TUNL_PID"))"
else
  rm -f "$TUNL_PID"
  export AUTOSSH_GATETIME=0
  export AUTOSSH_LOGLEVEL=1
  # sshpass: autossh/ssh tidak bisa mengetik password sendiri.
  # TUNNEL_PASS diisi hanya bila relay memakai mode password sementara.
  if [ -n "${TUNNEL_PASS:-}" ] && command -v sshpass >/dev/null 2>&1; then
    export SSHPASS="$TUNNEL_PASS"
    autossh -M 0 -N \
      -o "ServerAliveInterval=20" \
      -o "ServerAliveCountMax=3" \
      -o "ExitOnForwardFailure=yes" \
      -o "TCPKeepAlive=yes" \
      -o "ConnectTimeout=15" \
      -o "StrictHostKeyChecking=accept-new" \
      -o "UserKnownHostsFile=$BASE/known_hosts" \
      -o "PreferredAuthentications=password" \
      -o "PubkeyAuthentication=no" \
      -o "NumberOfPasswordPrompts=1" \
      -R "0.0.0.0:$REMOTE_PORT:127.0.0.1:$LOCAL_PORT" \
      "$VPS_USER@$VPS_HOST" >>"$LOG" 2>&1 < /dev/null &
  elif [ -f "$BASE/tunnel_key" ]; then
    autossh -M 0 -N \
      -o "ServerAliveInterval=20" \
      -o "ServerAliveCountMax=3" \
      -o "ExitOnForwardFailure=yes" \
      -o "TCPKeepAlive=yes" \
      -o "ConnectTimeout=15" \
      -o "StrictHostKeyChecking=accept-new" \
      -o "UserKnownHostsFile=$BASE/known_hosts" \
      -o "PreferredAuthentications=publickey" \
      -o "PasswordAuthentication=no" \
      -o "IdentitiesOnly=yes" \
      -o "BatchMode=yes" \
      -i "$BASE/tunnel_key" \
      -R "0.0.0.0:$REMOTE_PORT:127.0.0.1:$LOCAL_PORT" \
      "$VPS_USER@$VPS_HOST" >>"$LOG" 2>&1 < /dev/null &
  else
    say "GAGAL: tidak ada kunci tunnel dan tidak ada password"
    exit 1
  fi
  echo $! > "$TUNL_PID"
  say "tunnel dijalankan (pid $!) → $VPS_USER@$VPS_HOST:$REMOTE_PORT"
  # tunggu sampai relay benar-benar meneruskan ke sshd HP ini
  for i in $(seq 1 20); do
    relay_live "$VPS_HOST" "$REMOTE_PORT" && break
    sleep 2
  done
fi

if relay_live "$VPS_HOST" "$REMOTE_PORT"; then
  say "tunnel aktif (terverifikasi lewat relay)"
else
  say "GAGAL: relay belum meneruskan ke HP ini."
  say "  Kemungkinan: public key belum dipasang admin VPS."
  say "  Kirim isi file ini: $BASE/tunnel_key.pub"
  exit 1
fi
START

# ---------- stop.sh ----------
  cat > "$BASE/stop.sh" <<'STOP'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/.hp-ssh"; LOG="$BASE/hp.log"
SSHD_PID="$BASE/sshd.pid"; TUNL_PID="$BASE/tunnel.pid"
#__LIBPROC__

n=0
if pid_alive "$TUNL_PID"; then kill_tree "$(cat "$TUNL_PID")"; n=$((n+1)); say "tunnel dihentikan"; fi
rm -f "$TUNL_PID"
if pid_alive "$SSHD_PID"; then kill_tree "$(cat "$SSHD_PID")"; n=$((n+1)); say "sshd dihentikan"; fi
rm -f "$SSHD_PID"
for d in /proc/[0-9]*; do
  p=${d#/proc/}
  [ "$p" = "$$" ] && continue
  case "$(cmd_of "$p")" in
    *sshd_hp.conf*) kill -9 "$p" 2>/dev/null && n=$((n+1)) ;;
  esac
done
command -v termux-wake-unlock >/dev/null 2>&1 && termux-wake-unlock
printf '  ✔ service dihentikan (%s proses)\n' "$n"
STOP

# ---------- status.sh ----------
  cat > "$BASE/status.sh" <<'STAT'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/.hp-ssh"; LOG="$BASE/hp.log"
SSHD_PID="$BASE/sshd.pid"; TUNL_PID="$BASE/tunnel.pid"
#__LIBPROC__

printf '  sshd (Ubuntu:8022) : '
if port_open 8022; then printf '\033[1;32mHIDUP\033[0m\n'
else printf '\033[1;31mMATI\033[0m\n'; fi

printf '  tunnel (VPS:2202)  : '
if relay_live "81.27.101.10" 2202 2>/dev/null; then
  printf '\033[1;32mTERHUBUNG\033[0m (bisa di-SSH dari luar)\n'
elif pid_matches "$TUNL_PID" "autossh"; then
  printf '\033[1;33mPROSES ADA, RELAY MENOLAK\033[0m — public key belum dipasang?\n'
else
  printf '\033[1;31mMATI\033[0m\n'
fi

printf '  kunci relay        : '
if [ -f "$BASE/tunnel_key.pub" ]; then echo "ada ($BASE/tunnel_key.pub)"; else echo "belum dibuat"; fi

echo "  ── 10 baris log terakhir ──"
tail -10 "$LOG" 2>/dev/null | sed 's/^/    /'
STAT

# ---------- test.sh ----------
  cat > "$BASE/test.sh" <<'TEST'
#!/data/data/com.termux/files/usr/bin/bash
DOMAIN="hp.dnstoreid.app"; PORT="2202"; PASS="root"
printf '  menguji  ssh root@%s -p %s …\n' "$DOMAIN" "$PORT"
out=$(sshpass -p "$PASS" ssh -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null -o ConnectTimeout=20 \
        -o PreferredAuthentications=password -o PubkeyAuthentication=no \
        -p "$PORT" "root@$DOMAIN" \
        'printf "OK|%s|%s\n" "$(id -un)" "$(head -1 /etc/os-release | cut -d\" -f2)"' 2>&1)
case "$out" in
  *"OK|root|"*) printf '  \033[1;32m✔ BERHASIL\033[0m — %s\n' "$out" ;;
  *)            printf '  \033[1;31m✘ GAGAL\033[0m\n     %s\n' "$out" ;;
esac
TEST

# ---------- pubkey.sh ----------
  cat > "$BASE/pubkey.sh" <<'PUBK'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/.hp-ssh"
if [ -f "$BASE/tunnel_key.pub" ]; then
  cat "$BASE/tunnel_key.pub"
else
  echo "belum ada kunci — jalankan dulu: bash $BASE/../.hp-ssh/start.sh" >&2
  exit 1
fi
PUBK

# ---------- boot.sh ----------
  cat > "$BASE/boot.sh" <<'BOOT'
#!/data/data/com.termux/files/usr/bin/bash
sleep 25
bash "$HOME/.hp-ssh/start.sh"
BOOT

  local f tmp
  for f in start stop status; do
    tmp="$BASE/.$f.tmp"
    LIBPROC="$LIB_PROC" awk '{ if ($0 == "#__LIBPROC__") print ENVIRON["LIBPROC"]; else print }' \
      "$BASE/$f.sh" > "$tmp" && mv "$tmp" "$BASE/$f.sh"
  done

  chmod +x "$BASE/start.sh" "$BASE/stop.sh" "$BASE/status.sh" \
           "$BASE/test.sh"  "$BASE/pubkey.sh" "$BASE/boot.sh"
  ln -sf "$BASE/boot.sh" "$HOME/.termux/boot/hp-ssh.sh"

  ok "script: start · stop · status · test · pubkey · boot"
}

# ────────────────────── 7. nyalakan sekarang ──────────────────────────
start_now(){
  info "menjalankan service…"
  if bash "$BASE/start.sh"; then
    ok "service aktif"
  else
    warn "service belum bisa start — ini normal bila kunci belum"
    warn "dipasang di relay oleh admin VPS."
    warn "setelah dipasang, jalankan:  bash $BASE/start.sh"
  fi
}

# ────────────────────────── 8. ringkasan ──────────────────────────────
summary(){
  local boot_status="belum terpasang"
  [ -d "/data/data/com.termux.boot" ] && boot_status="terdeteksi ✔"
  local pubtxt=""
  [ -f "$BASE/tunnel_key.pub" ] && pubtxt="$(cat "$BASE/tunnel_key.pub")"

  cat <<EOF

  ╔══════════════════════════════════════════════════════╗
  ║  LANGKAH TERAKHIR                                     ║
  ╚══════════════════════════════════════════════════════╝

  1) Kirim public key ini ke admin VPS (cukup sekali):

$pubtxt

  2) Setelah admin memasangnya, nyalakan:

      bash $BASE/start.sh
      bash $BASE/test.sh      # pastikan berhasil

  3) Dari HP lain / laptop:

      ssh root@$DOMAIN -p $REMOTE_PORT
      password: $ROOT_PASS
      (langsung ganti: passwd root)

  ── Bikin repo baru + upload ke GitHub (dari dalam SSH) ──

      gh auth login          # pilih HTTPS, tempel Personal Access Token
      mkdir proyek && cd proyek
      git init
      echo "# proyek" > README.md
      git add . && git commit -m "awal"
      gh repo create proyek --private --source=. --push

  Di HP ini:

      bash $BASE/status.sh   cek status
      bash $BASE/pubkey.sh   tampilkan public key lagi
      bash $BASE/stop.sh     matikan

  ⚠ Agar tetap hidup:
   • App Termux:Boot → $boot_status  (F-Droid, buka sekali)
   • Setelan → Aplikasi → Termux → Baterai → "Tanpa batasan"
   • HP harus menyala & online

EOF
}

# ────────────────── 0. bersihkan sisa instalasi lama ──────────────────
# Dijalankan paling awal supaya setup.sh selalu mulai dari kondisi bersih:
# proses lama dimatikan, PID basi dibuang, dan rootfs duplikat dihapus.
BERSIH_ROOTFS="${BERSIH_ROOTFS:-1}"   # 1 = hapus rootfs duplikat (hemat ~400 MB)
bersihkan(){
  local rd_containers="$PREFIX/var/lib/proot-distro/containers/$DISTRO/rootfs"
  local rd_lama="$PREFIX/var/lib/proot-distro/installed-rootfs/$DISTRO"
  local n=0

  # ── 1. matikan proses HP-SSH yang masih jalan ──
  # HANYA proses milik HP-SSH: pola cmdline harus memuat penanda kita.
  # Jangan pakai pola lebar seperti "autossh" saja — bisa mematikan tunnel lain.
  local p c
  for p in $(pids_of_marker "sshd_hp.conf") $(pids_of_marker "hp-ssh/tunnel_key") \
           $(pids_of_marker "hptunnel@"); do
    [ -n "$p" ] || continue
    c="$(cmd_of_proc "$p")"
    case "$c" in
      *"/usr/sbin/sshd -D -f /etc/ssh/sshd_hp.conf"*|*"hp-ssh/tunnel_key"*|*"hptunnel@81.27.101.10"*)
        kill -9 "$p" 2>/dev/null && n=$((n+1)) ;;
    esac
  done
  [ "$n" -gt 0 ] && info "menghentikan $n proses lama"

  # ── 2. buang PID file basi ──
  rm -f "$BASE/sshd.pid" "$BASE/tunnel.pid" 2>/dev/null
  ok "PID file lama dibersihkan"

  # ── 3. hapus rootfs duplikat: dua layout ada, sisakan yang berisi Ubuntu ──
  if [ "$BERSIH_ROOTFS" = "1" ] && [ -d "$rd_containers" ] && [ -d "$rd_lama" ]; then
    local buang=""
    # simpan yang punya sshd; buang yang tidak
    if [ -x "$rd_containers/usr/sbin/sshd" ] && [ ! -e "$rd_lama/usr/sbin/sshd" ]; then
      buang="$rd_lama"
    elif [ -x "$rd_lama/usr/sbin/sshd" ] && [ ! -e "$rd_containers/usr/sbin/sshd" ]; then
      buang="$rd_containers"
    elif [ -f "$rd_containers/etc/os-release" ] && [ ! -f "$rd_lama/etc/os-release" ]; then
      buang="$rd_lama"
    elif [ -f "$rd_lama/etc/os-release" ] && [ ! -f "$rd_containers/etc/os-release" ]; then
      buang="$rd_containers"
    fi
    if [ -n "$buang" ]; then
      local sz
      sz=$(du -sm "$buang" 2>/dev/null | awk '{print $1}')
      info "menghapus rootfs duplikat (${sz:-?} MB): $buang"
      rm -rf "$buang" && ok "rootfs duplikat dihapus, hemat ${sz:-?} MB"
    fi
  fi

  # ── 4. hapus berkas kerja sementara dari percobaan sebelumnya ──
  rm -f "$BASE"/ubuntu-setup.log.bak* "$BASE"/*.tmp 2>/dev/null
  rm -rf /tmp/hp-ssh-* /tmp/openssl-fix.* 2>/dev/null
  ok "sisa berkas sementara dibersihkan"
}

# helper minimal (dipakai sebelum LIB_PROC ditulis ke start.sh)
cmd_of_proc(){  local c="" a
  [ -r "/proc/$1/cmdline" ] || return 0
  while IFS= read -r -d '' a; do c="$c$a "; done < "/proc/$1/cmdline" 2>/dev/null
  printf '%s' "${c% }"
}
pids_of_marker(){
  local pat="$1" d pid
  for d in /proc/[0-9]*; do
    pid=${d#/proc/}
    [ "$pid" = "$$" ] && continue
    [ -r "$d/cmdline" ] || continue
    case "$(cmd_of_proc "$pid")" in
      *"$pat"*) printf '%s\n' "$pid" ;;
    esac
  done
}

# Hapus TOTAL: rootfs Ubuntu, kunci, skrip, log — lalu mulai dari nol.
# Dipakai lewat: bash setup.sh --bersih-total
bersih_total(){
  warn "MODE BERSIH TOTAL — semua data HP-SSH akan dihapus"
  local prd="$PREFIX/var/lib/proot-distro"

  # konfirmasi bila interaktif
  if [ -t 0 ]; then
    printf '  Lanjutkan? Semua rootfs Ubuntu + kunci akan hilang. [y/N] '
    read -r jwb
    case "$jwb" in
      y|Y) : ;;
      *) err "dibatalkan"; exit 1 ;;
    esac
  fi

  info "menghapus rootfs Ubuntu…"
  rm -rf "$prd/containers/$DISTRO" "$prd/installed-rootfs/$DISTRO" 2>/dev/null
  ok "rootfs dihapus"

  info "menghapus kunci & konfigurasi HP-SSH…"
  rm -rf "$BASE" 2>/dev/null
  rm -f "$HOME/.termux/boot/hp-ssh.sh" 2>/dev/null
  ok "kunci, password tunnel, dan skrip dihapus"

  info "membersihkan cache proot-distro…"
  rm -rf "$prd/cache/oci_layers" "$prd/cache/oci_manifests" 2>/dev/null
  ok "cache dibersihkan"

  echo
  info "kondisi sekarang bersih — melanjutkan pemasangan dari nol"
  echo
}

main(){
  # ── opsi baris perintah ──
  case "${1:-}" in
    --bersih-total|--clean)
      BERSIH_TOTAL=1 ;;
    --no-bersih)
      BERSIH_ROOTFS=0 ;;
    -h|--help)
      cat <<'HELP'
  Pakai: bash setup.sh [opsi]

    (tanpa opsi)     pasang / perbaiki, hapus duplikat rootfs
    --no-bersih      jangan hapus rootfs duplikat
    --bersih-total   hapus SEMUA (rootfs, kunci, script) lalu pasang dari nol
    --help           tampilkan bantuan ini

  Contoh:
    bash setup.sh                 # perbaikan biasa
    bash setup.sh --bersih-total  # mulai dari nol
HELP
      exit 0 ;;
  esac

  preflight
  bersihkan
  if [ "${BERSIH_TOTAL:-0}" = "1" ]; then
    bersih_total
  fi
  install_pkg
  setup_distro
  configure_sshd
  setup_key
  write_scripts
  start_now
  summary
}
main "$@"
