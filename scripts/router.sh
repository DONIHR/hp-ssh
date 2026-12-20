#!/data/data/com.termux/files/usr/bin/bash
# Kelola 9router native Termux (v0.6.3+) di HP. start/stop/status.
LOG="$HOME/router-termux.log"; PIDF="$HOME/router-run.pid"; PORT=20128

alive(){ pgrep -f '9router -p 20128' >/dev/null 2>&1; }
rpid(){ pgrep -f '9router -p 20128' | head -1; }
h(){ curl -s -o /dev/null -w '%{http_code}' --max-time 6 "http://127.0.0.1:$PORT$1" 2>/dev/null; }

case "${1:-}" in
  start)
    if alive; then echo "sudah jalan pid $(rpid)"; exit 0; fi
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
    printf '[%s] start\n' "$(date '+%F %T')" >> "$LOG"
    setsid script -q -c "9router -p $PORT -H 127.0.0.1 -n -l --skip-update" /dev/null </dev/null >> "$LOG" 2>&1 &
    echo $! > "$PIDF"
    for i in $(seq 1 60); do
      c=$(h /); [ "$c" != "000" ] && { echo "siap pid $(cat "$PIDF") (http $c)"; exit 0; }
      sleep 1
    done
    echo "tidak siap 60s" >&2; tail -20 "$LOG" >&2; exit 1
    ;;
  stop)
    for p in $(pgrep -f '9router -p 20128'); do kill "$p" 2>/dev/null; done
    rm -f "$PIDF"; echo "dihentikan"
    ;;
  status)
    alive && echo "proses : HIDUP pid $(rpid)" || echo "proses : MATI"
    echo "lokal  : http://127.0.0.1:$PORT $(h /)"
    echo "publik : $(curl -s -o /dev/null -w '%{http_code}' --max-time 10 https://rout-hp.dnstoreid.app/ 2>/dev/null)"
    echo "--- log 8 ---"; tail -n 8 "$LOG" 2>/dev/null
    ;;
  *) echo "pakai: $0 {start|stop|status}" ;;
esac