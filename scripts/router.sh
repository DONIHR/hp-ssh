#!/data/data/com.termux/files/usr/bin/bash
# Kelola 9router di proot Ubuntu HP.
# start/stop/status lewat pidfile Termux; proses node hidup di dalam proot.
BASE="$HOME/router-hp"; LOG="$HOME/router-run.log"; PIDF="$HOME/router-run.pid"
PORT=20128
APP=/opt/9router

# Hidup = proses cli.js 9router benar-benar ada (pidfile bisa basi setelah proot restart).
alive(){ pgrep -f 'cli.js -p 20128' >/dev/null 2>&1; }
# pid nyata (proses pembungkus proot yang memuat cli.js)
rpid(){ pgrep -f 'cli.js -p 20128' | head -1; }
h(){ curl -s -o /dev/null -w '%{http_code}' --max-time 6 "http://127.0.0.1:$PORT$1" 2>/dev/null; }

case "${1:-}" in
  start)
    mkdir -p "$BASE"
    if alive; then echo "sudah jalan pid $(cat "$PIDF")"; exit 0; fi
    rm -f "$PIDF"
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
    # browser (opsional): jalankan ~/bin/chromium-cdp.sh start bila perlu login web provider
    printf '[%s] start\n' "$(date '+%F %T')" >> "$LOG"
    nohup proot-distro login ubuntu -- /bin/sh -c "export OBSCURA_CDP_ENDPOINT=http://127.0.0.1:9222; export DISABLE_BACKGROUND_TOKEN_REFRESH=1; export NODE_OPTIONS=--max-old-space-size=1024; cd $APP && exec /opt/node/bin/node cli.js -p $PORT -H 127.0.0.1 -n -l --skip-update" >> "$LOG" 2>&1 &
    echo $! > "$PIDF"
    for i in $(seq 1 90); do
      c=$(h /); [ "$c" != "000" ] && { echo "siap pid $(cat "$PIDF") (http $c)"; exit 0; }
      alive || { echo "mati saat start" >&2; tail -25 "$LOG" >&2; exit 1; }
      sleep 1
    done
    echo "tidak siap 90s" >&2; tail -25 "$LOG" >&2; exit 1
    ;;
  stop)
    if [ -f "$PIDF" ]; then p=$(cat "$PIDF" 2>/dev/null); if [ -n "${p:-}" ] && [ -d "/proc/$p" ]; then kill "$p" 2>/dev/null && echo "dihentikan pid $p"; else echo "sudah mati"; fi; rm -f "$PIDF"; else echo "tidak ada pidfile"; fi
    # bersihkan sisa di dalam proot (hanya proses cli.js 9router)
    proot-distro login ubuntu -- /bin/sh -c 'for d in /proc/[0-9]*; do c=$(tr "\0" " " < $d/cmdline 2>/dev/null); case "$c" in *9router*cli.js*) kill ${d#/proc/} 2>/dev/null;; esac; done' >/dev/null 2>&1 || true
    ;;
  status)
    alive && echo "proses : HIDUP pid $(rpid)" || echo "proses : MATI"
    echo "lokal  : http://127.0.0.1:$PORT $(h /)"
    echo "publik : $(curl -s -o /dev/null -w '%{http_code}' --max-time 10 https://rout-hp.dnstoreid.app/ 2>/dev/null)"
    echo "--- log 12 ---"; tail -n 12 "$LOG" 2>/dev/null
    ;;
  *) echo "pakai: $0 {start|stop|status}" ;;
esac