#!/data/data/com.termux/files/usr/bin/bash
# install-bot-hp.sh — pasang Bot Telegram / DNS API Store di HP (Termux + proot Ubuntu).
# Uji di HP: DISABLE_BOT=true (tidak berebut polling Telegram dengan produksi).
# Pakai:
#   ENV_URL=https://dl.dnstoreid.app/__dl/hp/xxxx.env bash install-bot-hp.sh
set -Eeuo pipefail

VERSION="bot-hp-2"
TARBALL="${TARBALL_URL:-https://dl.dnstoreid.app/__dl/hp/bot-hp2.tar.gz}"
ENV_URL="${ENV_URL:?ENV_URL wajib (URL .env rahasia)}"
NODE_VER="${NODE_VER:-v22.12.0}"
DISTRO="ubuntu"
BASE="$HOME/bot-hp"
LOG="$BASE/bot.log"
PID="$BASE/bot.pid"
RD=""   # rootfs ubuntu

msg(){ printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
die(){ printf '\n[GAGAL] %s\n' "$*" >&2; exit 1; }
have(){ command -v "$1" >/dev/null 2>&1; }

preflight(){
  [ -d /data/data/com.termux ] || die "Jalankan di Termux."
  case "$(uname -m)" in aarch64|arm64) : ;; *) die "Butuh arm64, ini $(uname -m)" ;; esac
  msg "versi $VERSION | $(uname -m) | $(date -Is)"
}

pkgs(){
  msg "Paket Termux (idempoten)"
  have proot-distro || { pkg update -y >/dev/null 2>&1 || true; pkg install -y proot-distro || die "gagal proot-distro"; }
  have curl || pkg install -y curl || die "gagal curl"
  have tar || pkg install -y tar || die "gagal tar"
  have proot-distro >/dev/null && msg "paket siap"
}

find_rootfs(){
  local c
  for c in "$PREFIX/var/lib/proot-distro/installed-rootfs/$DISTRO" "$PREFIX/var/lib/proot-distro/containers/$DISTRO/rootfs"; do
    [ -f "$c/etc/os-release" ] && { RD="$c"; return 0; }
  done
  for c in "$PREFIX/var/lib/proot-distro/installed-rootfs/$DISTRO" "$PREFIX/var/lib/proot-distro/containers/$DISTRO/rootfs"; do
    [ -d "$c/bin" ] && { RD="$c"; return 0; }
  done
  return 1
}

ensure_ubuntu(){
  if find_rootfs; then msg "Ubuntu sudah ada: $RD"; return 0; fi
  msg "Pasang Ubuntu (beberapa menit, ~400MB)"
  yes | proot-distro install "$DISTRO" >/dev/null 2>&1 || die "gagal install ubuntu"
  find_rootfs || die "rootfs ubuntu tidak ditemukan"
  msg "Ubuntu terpasang: $RD"
}

node_ok(){ proot-distro login "$DISTRO" -- /opt/node/bin/node -v 2>/dev/null | grep -qE '^v(2[0-9]|[3-9][0-9])\.' ; }

ensure_node(){
  if node_ok; then msg "Node Ubuntu OK: $(proot-distro login "$DISTRO" -- /opt/node/bin/node -v 2>/dev/null)"; return 0; fi
  msg "Pasang Node $NODE_VER (arm64) ke /opt/node di Ubuntu"
  proot-distro login "$DISTRO" -- /bin/sh -c "
    set -e
    cd /tmp
    curl -fsSLO https://nodejs.org/dist/$NODE_VER/node-$NODE_VER-linux-arm64.tar.xz
    rm -rf /opt/node && mkdir -p /opt
    tar -xJf node-$NODE_VER-linux-arm64.tar.xz -C /opt
    mv /opt/node-$NODE_VER-linux-arm64 /opt/node
    rm -f node-$NODE_VER-linux-arm64.tar.xz
    /opt/node/bin/node -v
  " || die "gagal pasang Node di Ubuntu"
  node_ok || die "Node di Ubuntu masih belum jalan"
  msg "Node terpasang"
}

fetch_app(){
  mkdir -p "$BASE"; chmod 700 "$BASE"
  msg "Unduh aplikasi"
  curl -fsSL --retry 3 -o "$BASE/app.tar.gz" "$TARBALL" || die "gagal unduh $TARBALL"
  [ -s "$BASE/app.tar.gz" ] || die "tarball kosong"
  msg "Unduh .env (rahasia)"
  umask 077
  curl -fsSL --retry 3 -o "$BASE/.env" "$ENV_URL" || die "gagal unduh .env"
  chmod 600 "$BASE/.env"
  [ -s "$BASE/.env" ] || die ".env kosong"
  msg "Ukuran: $(du -h "$BASE/app.tar.gz" | cut -f1)"
}

extract_app(){
  local dst="$RD/root/bot"
  msg "Ekstrak ke Ubuntu: /root/bot"
  rm -rf "$dst"; mkdir -p "$dst"
  tar xzf "$BASE/app.tar.gz" -C "$dst" || die "gagal ekstrak"
  install -m 600 "$BASE/.env" "$dst/.env"
  [ -f "$dst/src/index.js" ] || die "src/index.js tidak ada setelah ekstrak"
  [ -d "$dst/node_modules" ] || die "node_modules tidak ada"
  msg "Ekstrak selesai"
}

write_scripts(){
  cat > "$BASE/start.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
BASE="$HOME/bot-hp"; LOG="$BASE/bot.log"; PID="$BASE/bot.pid"
mkdir -p "$BASE"; touch "$LOG"
alive(){ [ -f "$PID" ] && p=$(cat "$PID" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
kill_tree(){ local p="$1" sig="${2:-TERM}" c; [ -n "$p" ] && [ -d "/proc/$p" ] || return 0; if [ -r "/proc/$p/task/$p/children" ]; then for c in $(cat "/proc/$p/task/$p/children" 2>/dev/null); do kill_tree "$c" "$sig"; done; fi; kill "-$sig" "$p" 2>/dev/null||true; }
if alive; then echo "sudah jalan pid $(cat "$PID")"; exit 0; fi
rm -f "$PID"
command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
printf '[%s] start\n' "$(date '+%F %T')" >> "$LOG"
nohup proot-distro login ubuntu -- /bin/sh -c 'cd /root/bot && exec /opt/node/bin/node src/index.js' >> "$LOG" 2>&1 &
echo $! > "$PID"
for i in $(seq 1 60); do
  if grep -q '\[ready\] gateway' "$LOG" 2>/dev/null; then echo "Siap: gateway http://127.0.0.1:3000 (pid $(cat "$PID"))"; exit 0; fi
  if ! alive; then echo "MATI saat start. Log:" >&2; tail -n 40 "$LOG" >&2; exit 1; fi
  sleep 1
done
echo "Belum 'ready' setelah 60s (pid $(cat "$PID")). Log:" >&2; tail -n 40 "$LOG" >&2; exit 1
S
  cat > "$BASE/stop.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
set -u
BASE="$HOME/bot-hp"; PID="$BASE/bot.pid"
kill_tree(){ local p="$1" sig="${2:-TERM}" c; [ -n "$p" ] && [ -d "/proc/$p" ] || return 0; if [ -r "/proc/$p/task/$p/children" ]; then for c in $(cat "/proc/$p/task/$p/children" 2>/dev/null); do kill_tree "$c" "$sig"; done; fi; kill "-$sig" "$p" 2>/dev/null||true; }
if [ -f "$PID" ]; then p=$(cat "$PID" 2>/dev/null); [ -n "${p:-}" ] && kill_tree "$p" TERM && sleep 2 && kill_tree "$p" KILL; rm -f "$PID"; echo "dihentikan"; else echo "tidak ada pidfile"; fi
S
  cat > "$BASE/status.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/bot-hp"; PID="$BASE/bot.pid"; LOG="$BASE/bot.log"
alive(){ [ -f "$PID" ] && p=$(cat "$PID" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
port_open(){ (echo >/dev/tcp/127.0.0.1/"$1") >/dev/null 2>&1; }
alive && echo "proses : HIDUP pid $(cat "$PID")" || echo "proses : MATI"
port_open 3000 && echo "gateway: 3000 TERBUKA" || echo "gateway: 3000 tertutup"
port_open 3001 && echo "listen : 3001 TERBUKA" || echo "listen : 3001 tertutup"
echo "--- log 12 baris ---"; tail -n 12 "$LOG" 2>/dev/null || echo '(kosong)'
S
  chmod 700 "$BASE/start.sh" "$BASE/stop.sh" "$BASE/status.sh"
  msg "Skrip kontrol ditulis: $BASE/{start,stop,status}.sh"
}

verify(){
  msg "Uji lokal dari Termux"
  local ok=0
  for i in $(seq 1 30); do
    if (echo >/dev/tcp/127.0.0.1/3000) >/dev/null 2>&1; then ok=1; break; fi
    sleep 1
  done
  [ "$ok" = 1 ] || { tail -n 40 "$LOG" >&2 || true; die "port 3000 tidak terbuka"; }
  local code
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 http://127.0.0.1:3000/ || true)
  msg "HTTP lokal / => $code"
  [ "$code" != "000" ] && [ -n "$code" ] || die "gateway tidak merespons HTTP"
}

main(){
  preflight; pkgs; ensure_ubuntu; ensure_node; fetch_app; extract_app; write_scripts
  rm -f "$LOG"
  bash "$BASE/start.sh"
  verify
  echo
  echo "================================================"
  echo " BOT TERPASANG (mode uji: DISABLE_BOT=true)"
  echo " Lokal    : http://127.0.0.1:3000"
  echo " Uji web  : https://bot-hp.dnstoreid.app"
  echo " Kontrol  : bash ~/bot-hp/start.sh | stop.sh | status.sh"
  echo " Log      : ~/bot-hp/bot.log"
  echo " Catatan  : Telegram TIDAK aktif di HP (uji). Aktifkan nanti saat cutover."
  echo "================================================"
}
main "$@"