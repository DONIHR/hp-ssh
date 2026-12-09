#!/data/data/com.termux/files/usr/bin/bash
# ══════════════════════════════════════════════════════════════════════════
#  hp-webssh — terminal HP lewat BROWSER, tanpa relay VPS, tanpa SSH client
#
#      https://hp-web.dnstoreid.app
#
#  Cara kerja:
#      HP menjalankan ttyd (terminal di port lokal)
#      HP menjalankan cloudflared (menerobos keluar, tanpa IP publik)
#      Cloudflare meneruskan domain -> ttyd di HP
#
#  Tidak butuh: IP publik, port forwarding, VPS relay, Termius, kunci SSH.
#  Buka dari HP lain / laptop / warnet: cukup browser + password.
#
#  Pakai:  bash setup-webssh.sh
#          bash setup-webssh.sh --bersih-total
# ══════════════════════════════════════════════════════════════════════════
set -u

VERSION="1.0"
HOSTNAME_WEB="hp-web.dnstoreid.app"     # domain yang meneruskan ke HP
LOCAL_PORT="7681"                        # port ttyd di HP
WEB_USER="root"
WEB_PASS="root"                          # ganti setelah bisa masuk!
DISTRO="ubuntu"
BASE="$HOME/.hp-web"
LOG="$BASE/web.log"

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
die(){  err "$*"; exit 1; }

banner(){
  printf '\n%s' "$IN"
  cat <<EOF
  ┌──────────────────────────────────────────────────┐
  │  HP-WEBSSH — terminal lewat browser               │
  │  https://$HOSTNAME_WEB
  └──────────────────────────────────────────────────┘
EOF
  printf '%s\n' "$EN"
}

preflight(){
  banner
  [ -d "/data/data/com.termux" ] || die "Jalankan di Termux."
  case "$(uname -m)" in
    aarch64|arm64|x86_64) : ;;
    *) die "Arsitektur $(uname -m) belum didukung." ;;
  esac
  mkdir -p "$BASE"; chmod 700 "$BASE"
  info "arsitektur $(uname -m) · skrip v$VERSION"
  ok "prasyarat lolos"
}

install_pkg(){
  info "memperbarui indeks paket Termux…"
  yes | pkg update -y >/dev/null 2>&1 || true
  local need=() p
  for p in ttyd cloudflared proot-distro; do
    dpkg -s "$p" >/dev/null 2>&1 || need+=("$p")
  done
  if [ ${#need[@]} -gt 0 ]; then
    info "memasang: ${need[*]}"
    yes | pkg install -y "${need[@]}" >/dev/null 2>&1 \
      || die "gagal memasang ${need[*]}"
  fi
  for p in ttyd cloudflared; do
    command -v "$p" >/dev/null 2>&1 || die "'$p' tidak ada setelah instalasi."
  done
  ok "ttyd $(ttyd --version 2>&1 | head -1 | awk '{print $NF}') · cloudflared terpasang"
}

# ── siapkan Ubuntu (opsional, agar terasa seperti VPS) ──
ensure_ubuntu(){
  local rd
  if [ -d "$PREFIX/var/lib/proot-distro/containers/$DISTRO/rootfs" ]; then
    rd="$PREFIX/var/lib/proot-distro/containers/$DISTRO/rootfs"
  else
    rd="$PREFIX/var/lib/proot-distro/installed-rootfs/$DISTRO"
  fi
  if [ -d "$rd" ]; then
    ok "Ubuntu sudah ada, dilewati"
    return 0
  fi
  info "memasang Ubuntu (±400 MB)…"
  yes | proot-distro install "$DISTRO" >/dev/null 2>&1 \
    || warn "Ubuntu gagal dipasang — terminal akan memakai Termux langsung"
}

# ── ambil token tunnel Cloudflare ──
setup_token(){
  if [ -s "$BASE/tunnel.token" ]; then
    info "token tunnel sudah ada, dipakai ulang"
    ok "token tersimpan: $BASE/tunnel.token"
    return 0
  fi
  local url="https://dl.dnstoreid.app/__dl/hp/cf-1d367cbce5b2550acd0c7c25.tok"
  info "mengambil token tunnel…"
  if command -v curl >/dev/null 2>&1; then
    curl -sL --max-time 30 "$url" -o "$BASE/tunnel.token" 2>/dev/null
  else
    wget -qO "$BASE/tunnel.token" "$url" 2>/dev/null
  fi
  if [ -s "$BASE/tunnel.token" ]; then
    chmod 600 "$BASE/tunnel.token"
    ok "token terpasang ($(wc -c < "$BASE/tunnel.token") bytes)"
  else
    die "gagal mengambil token — hubungi admin"
  fi
}

# ── tulis skrip start/stop/status ──
write_scripts(){
  cat > "$BASE/start.sh" <<'START'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/.hp-web"; LOG="$BASE/web.log"
LOCAL_PORT="7681"; HOSTNAME_WEB="hp-web.dnstoreid.app"
WEB_USER="root"; WEB_PASS="root"; DISTRO="ubuntu"
mkdir -p "$BASE"; chmod 700 "$BASE"
ts(){ date '+%Y-%m-%d %H:%M:%S'; }
say(){ printf '%s %s\n' "$(ts)" "$*" >> "$LOG"; }
port_open(){ (exec 3<>/dev/tcp/127.0.0.1/"$1") >/dev/null 2>&1 && { exec 3<&- 3>&-; return 0; }; return 1; }
alive(){ [ -f "$1" ] && local p=$(cat "$1" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
kill_tree(){
  local p="$1" f c
  [ -n "$p" ] && [ -d "/proc/$p" ] || return 0
  f="/proc/$p/task/$p/children"
  if [ -r "$f" ]; then
    for c in $(cat "$f" 2>/dev/null); do kill_tree "$c"; done
  fi
  kill -9 "$p" 2>/dev/null
}

command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock

# ── 1. ttyd: terminal di browser ──
if port_open "$LOCAL_PORT"; then
  say "ttyd sudah jalan di :$LOCAL_PORT"
else
  if alive "$BASE/ttyd.pid"; then kill_tree "$(cat "$BASE/ttyd.pid")"; rm -f "$BASE/ttyd.pid"; fi
  # masuk ke Ubuntu kalau ada, kalau tidak tetap di Termux
  if [ -d "$PREFIX/var/lib/proot-distro/containers/$DISTRO/rootfs" ] || \
     [ -d "$PREFIX/var/lib/proot-distro/installed-rootfs/$DISTRO" ]; then
    SHELL_CMD="proot-distro login $DISTRO"
  else
    SHELL_CMD="bash -l"
  fi
  nohup ttyd -p "$LOCAL_PORT" -i 127.0.0.1 \
    -c "$WEB_USER:$WEB_PASS" \
    -t fontSize=14 -t 'theme={"background":"#0e0e14"}' \
    $SHELL_CMD >>"$LOG" 2>&1 &
  echo $! > "$BASE/ttyd.pid"
  say "ttyd dijalankan (pid $!) shell=$SHELL_CMD"
  for i in $(seq 1 20); do port_open "$LOCAL_PORT" && break; sleep 1; done
fi

if port_open "$LOCAL_PORT"; then
  say "ttyd siap di 127.0.0.1:$LOCAL_PORT"
else
  say "GAGAL: ttyd tidak membuka port $LOCAL_PORT"
  exit 1
fi

# ── 2. cloudflared: terobos keluar ──
if alive "$BASE/cfd.pid"; then
  say "cloudflared sudah jalan (pid $(cat "$BASE/cfd.pid"))"
else
  rm -f "$BASE/cfd.pid"
  if [ ! -s "$BASE/tunnel.token" ]; then
    say "GAGAL: $BASE/tunnel.token tidak ada"
    exit 1
  fi
  nohup cloudflared tunnel --no-autoupdate --protocol http2 \
    --edge-ip-version 4 \
    run --token "$(cat "$BASE/tunnel.token")" >>"$LOG" 2>&1 &
  echo $! > "$BASE/cfd.pid"
  say "cloudflared dijalankan (pid $!) -> $HOSTNAME_WEB"
  # tunggu sampai benar-benar terhubung ke edge (bisa 10-30 detik)
  for i in $(seq 1 30); do
    if grep -q "Registered tunnel connection" "$LOG" 2>/dev/null; then break; fi
    sleep 2
  done
fi

if alive "$BASE/cfd.pid" && grep -q "Registered tunnel connection" "$LOG" 2>/dev/null; then
  say "cloudflared terhubung ke Cloudflare"
  if command -v curl >/dev/null 2>&1; then
    code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "https://$HOSTNAME_WEB" 2>/dev/null)
    say "cek domain: HTTP $code"
    case "$code" in
      200|401|403) say "domain SIAP dibuka" ;;
      530|1033) say "domain belum siap — tunggu 1-2 menit lagi" ;;
    esac
  fi
else
  say "GAGAL: cloudflared tidak terhubung ke edge"
  say "  cek: tail -20 $LOG"
  exit 1
fi
START

  cat > "$BASE/stop.sh" <<'STOP'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/.hp-web"
for n in cfd ttyd; do
  if [ -f "$BASE/$n.pid" ]; then
    p=$(cat "$BASE/$n.pid" 2>/dev/null)
    if [ -n "$p" ] && [ -d "/proc/$p" ]; then
      f="/proc/$p/task/$p/children"
      [ -r "$f" ] && for c in $(cat "$f" 2>/dev/null); do kill -9 "$c" 2>/dev/null; done
      kill -9 "$p" 2>/dev/null
      echo "  $n dihentikan"
    fi
    rm -f "$BASE/$n.pid"
  fi
done
command -v termux-wake-unlock >/dev/null 2>&1 && termux-wake-unlock
echo "selesai"
STOP

  cat > "$BASE/status.sh" <<'STAT'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/.hp-web"; LOG="$BASE/web.log"
alive(){ [ -f "$1" ] && local p=$(cat "$1" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
port_open(){ (exec 3<>/dev/tcp/127.0.0.1/"$1") >/dev/null 2>&1 && { exec 3<&- 3>&-; return 0; }; return 1; }
printf '  ttyd  (lokal:7681) : '
port_open 7681 && printf '\033[1;32mHIDUP\033[0m\n' || printf '\033[1;31mMATI\033[0m\n'
printf '  cloudflared        : '
alive "$BASE/cfd.pid" && printf '\033[1;32mHIDUP\033[0m (pid %s)\n' "$(cat "$BASE/cfd.pid")" || printf '\033[1;31mMATI\033[0m\n'
printf '  alamat             : https://hp-web.dnstoreid.app\n'
echo "  ── log terakhir ──"
tail -8 "$LOG" 2>/dev/null | sed 's/^/    /'
STAT

  chmod +x "$BASE/start.sh" "$BASE/stop.sh" "$BASE/status.sh"
  mkdir -p "$HOME/.termux/boot"
  cat > "$BASE/boot.sh" <<'BOOT'
#!/data/data/com.termux/files/usr/bin/bash
sleep 25
bash "$HOME/.hp-web/start.sh"
BOOT
  chmod +x "$BASE/boot.sh"
  ln -sf "$BASE/boot.sh" "$HOME/.termux/boot/hp-web.sh"

  ok "script: start · stop · status · boot"
}

summary(){
cat <<EOF

  ╔══════════════════════════════════════════════════════╗
  ║  SELESAI — buka dari browser mana pun                ║
  ╚══════════════════════════════════════════════════════╝

      https://$HOSTNAME_WEB
      user: $WEB_USER     password: $WEB_PASS

  Tidak perlu Termius, tidak perlu kunci SSH, tidak perlu
  aplikasi apa pun. Cukup browser (Chrome/Safari di HP lain,
  laptop, warnet).

  Di HP ini:
      bash $BASE/status.sh    cek status
      bash $BASE/start.sh     nyalakan
      bash $BASE/stop.sh      matikan
      bash $BASE/boot.sh      autostart manual

  ⚠ GANTI PASSWORD sekarang — cara termudah:
      edit $BASE/start.sh, ubah WEB_PASS="..." lalu jalankan
      stop.sh kemudian start.sh

  ⚠ HP harus menyala & online (wake-lock sudah aktif).

EOF
}

bersih_total(){
  warn "MODE BERSIH TOTAL — ttyd, cloudflared, dan konfigurasi akan dihapus"
  if [ -t 0 ]; then
    printf '  Lanjutkan? [y/N] '
    read -r j
    case "$j" in y|Y) : ;; *) err "dibatalkan"; exit 1 ;; esac
  fi
  bash "$BASE/stop.sh" >/dev/null 2>&1 || true
  rm -rf "$BASE" "$HOME/.termux/boot/hp-web.sh" 2>/dev/null
  ok "dibersihkan"
}

main(){
  case "${1:-}" in
    --bersih-total|--clean) BERSIH_TOTAL=1 ;;
    -h|--help)
      cat <<'H'
  Pakai: bash setup-webssh.sh [opsi]
    (tanpa opsi)    pasang / perbaiki
    --bersih-total  hapus semua lalu mulai dari nol
H
      exit 0 ;;
  esac
  preflight
  if [ "${BERSIH_TOTAL:-0}" = "1" ]; then bersih_total; fi
  install_pkg
  ensure_ubuntu
  setup_token
  write_scripts
  info "menjalankan service…"
  if bash "$BASE/start.sh"; then
    ok "service aktif"
  else
    warn "gagal start — potongan log:"
    tail -12 "$LOG" 2>/dev/null | sed 's/^/     /'
  fi
  summary
}
main "$@"
