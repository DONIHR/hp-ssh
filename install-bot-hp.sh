#!/data/data/com.termux/files/usr/bin/bash
# install-bot-hp.sh — Bot Telegram / DNS API Store di HP (Termux native, TANPA proot).
# Kenapa native: better-sqlite3 prebuild glibc di-dlopen → SIGSEGV di proot (terbukti di perangkat).
# Solusi: Node Termux (Bionic) + kompilasi better-sqlite3 dari sumber.
# Pakai: ENV_URL=https://.../xxx.env bash install-bot-hp.sh
set -Eeuo pipefail

VERSION="bot-hp-3"
TARBALL="${TARBALL_URL:-https://dl.dnstoreid.app/__dl/hp/bot-hp2.tar.gz}"
ENV_URL="${ENV_URL:?ENV_URL wajib (URL .env rahasia)}"
APP="$HOME/bot"
BASE="$HOME/bot-hp"
LOG="$HOME/bot-run.log"
PIDF="$HOME/bot-run.pid"

msg(){ printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
die(){ printf '\n[GAGAL] %s\n' "$*" >&2; exit 1; }
have(){ command -v "$1" >/dev/null 2>&1; }

[ -d /data/data/com.termux ] || die "Jalankan di Termux."
case "$(uname -m)" in aarch64|arm64) : ;; *) die "butuh arm64, ini $(uname -m)" ;; esac
msg "versi $VERSION | $(uname -m) | $(date -Is)"

msg "Paket Termux (idempoten)"
pkg update -y >/dev/null 2>&1 || true
for p in nodejs-lts python clang make binutils node-gyp curl tar; do
  have "$p" >/dev/null 2>&1 || pkg install -y "$p" >/dev/null 2>&1 || pkg install -y "$p" || die "gagal paket $p"
done
have node || die "node tidak ada setelah instalasi"
msg "node $(node -v)"

mkdir -p "$BASE" "$HOME/bin" "$HOME/.termux/boot"; chmod 700 "$BASE"
umask 077

msg "Unduh bundle"
curl -fsSL --retry 3 -o "$BASE/app.tar.gz" "$TARBALL" || die "gagal unduh bundle"
msg "ukuran bundle: $(du -h "$BASE/app.tar.gz" | cut -f1)"

msg "Ambil .env (rahasia)"
curl -fsSL --retry 3 -o "$BASE/.env" "$ENV_URL" || die "gagal unduh .env"
chmod 600 "$BASE/.env"; [ -s "$BASE/.env" ] || die ".env kosong"

msg "Ekstrak ke $APP"
rm -rf "$APP"; mkdir -p "$APP"
tar xzf "$BASE/app.tar.gz" -C "$APP" || die "gagal ekstrak"
install -m 600 "$BASE/.env" "$APP/.env"
[ -f "$APP/src/index.js" ] || die "src/index.js tidak ada"

msg "Kompilasi better-sqlite3 untuk Termux/Bionic (2-5 menit)"
rm -rf "$APP/node_modules/better-sqlite3/prebuilds" "$APP/node_modules/better-sqlite3/build"
( cd "$APP/node_modules/better-sqlite3" && node-gyp rebuild --nodedir="$PREFIX" -j2 ) > "$BASE/build.log" 2>&1 \
  || { tail -n 30 "$BASE/build.log" >&2; die "kompilasi better-sqlite3 gagal"; }
[ -f "$APP/node_modules/better-sqlite3/build/Release/better_sqlite3.node" ] || die "addon .node tidak terbentuk"
msg "addon siap"

msg "Uji baca data"
( cd "$APP" && node -e 'const D=require("better-sqlite3");const d=new D("data/store.db",{readonly:true});const q="select name from sqlite_master where type=@t and name not like @s";const t=d.prepare(q).all({t:"table",s:"sqlite_%"});let n=0;for(const r of t)n+=d.prepare("select count(*) c from \""+r.name+"\"").get().c;console.log("tabel="+t.length+" baris="+n)' ) || die "gagal baca DB"

write_scripts(){
  cat > "$HOME/bin/start.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
APP="$HOME/bot"; LOG="$HOME/bot-run.log"; PIDF="$HOME/bot-run.pid"
alive(){ [ -f "$PIDF" ] && p=$(cat "$PIDF" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
if alive; then echo "sudah jalan pid $(cat "$PIDF")"; exit 0; fi
rm -f "$PIDF"
command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
cd "$APP" || { echo "app tidak ada: $APP" >&2; exit 1; }
printf '[%s] start\n' "$(date '+%F %T')" >> "$LOG"
nohup node src/index.js >> "$LOG" 2>&1 &
echo $! > "$PIDF"
for i in $(seq 1 40); do
  if curl -s -o /dev/null --max-time 2 http://127.0.0.1:3000/; then echo "siap pid $(cat "$PIDF")"; exit 0; fi
  if ! alive; then echo "mati saat start" >&2; tail -20 "$LOG" >&2; exit 1; fi
  sleep 1
done
echo "tidak siap dalam 40s" >&2; tail -20 "$LOG" >&2; exit 1
S
  cat > "$HOME/bin/stop.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
PIDF="$HOME/bot-run.pid"
if [ -f "$PIDF" ]; then p=$(cat "$PIDF" 2>/dev/null); if [ -n "${p:-}" ] && [ -d "/proc/$p" ]; then kill "$p" 2>/dev/null && echo "dihentikan pid $p"; else echo "proses sudah mati"; fi; rm -f "$PIDF"; else echo "tidak ada pidfile"; fi
S
  cat > "$HOME/bin/status.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
PIDF="$HOME/bot-run.pid"; LOG="$HOME/bot-run.log"
alive(){ [ -f "$PIDF" ] && p=$(cat "$PIDF" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
h(){ curl -s -o /dev/null -w '%{http_code}' --max-time 6 "http://127.0.0.1:$1/" 2>/dev/null; }
alive && echo "proses : HIDUP pid $(cat "$PIDF")" || echo "proses : MATI"
echo "gateway: 3000 $(h 3000)"
echo "listen : 3001 $(h 3001)"
echo "publik : $(curl -s -o /dev/null -w '%{http_code}' --max-time 10 https://bot-hp.dnstoreid.app/ 2>/dev/null)"
echo "--- log 8 ---"; tail -n 8 "$LOG" 2>/dev/null
S
  cat > "$HOME/.termux/boot/hp-boot.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
sleep 30
command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
[ -x "$HOME/hp-agent/start.sh" ] && "$HOME/hp-agent/start.sh" >> "$HOME/hp-agent/boot.log" 2>&1 || true
[ -x "$HOME/bin/start.sh" ] && "$HOME/bin/start.sh" >> "$HOME/bot-boot.log" 2>&1 || true
S
  chmod 700 "$HOME/bin/start.sh" "$HOME/bin/stop.sh" "$HOME/bin/status.sh" "$HOME/.termux/boot/hp-boot.sh"
}
write_scripts
msg "kontrol: ~/bin/{start,stop,status}.sh | autostart: ~/.termux/boot/hp-boot.sh"

bash "$HOME/bin/stop.sh" >/dev/null 2>&1 || true
rm -f "$LOG"
bash "$HOME/bin/start.sh" || die "gagal start"
bash "$HOME/bin/status.sh"
echo
echo "=============================================="
echo " BOT DI HP AKTIF (uji: Telegram dimatikan)"
echo " lokal : http://127.0.0.1:3000"
echo " publik: https://bot-hp.dnstoreid.app"
echo "=============================================="