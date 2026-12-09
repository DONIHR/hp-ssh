#!/data/data/com.termux/files/usr/bin/bash
# Supervisor ttyd (terminal HP di hp.dnstoreid.app). cloudflared dikelola terpisah.
BASE="$HOME/hp-vps"; LOG="$BASE/hp-vps.log"; PIDF="$BASE/ttyd.pid"; PORT=7681
CREDS="$BASE/web.creds"

alive(){ [ -f "$PIDF" ] && p=$(cat "$PIDF" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
up(){ [ "$(curl -s -o /dev/null -w '%{http_code}' -m 4 "http://127.0.0.1:$PORT/")" != "000" ]; }

case "${1:-start}" in
  start)
    if up; then echo "ttyd sudah jalan"; exit 0; fi
    [ -s "$CREDS" ] || { echo "kredensial belum ada: $CREDS" >&2; exit 1; }
    . "$CREDS"; : "${WEB_USER:?}" "${WEB_PASS:?}"
    mkdir -p "$BASE"; rm -f "$PIDF"
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
    printf '[%s] ttyd start\n' "$(date '+%F %T')" >> "$LOG"
    nohup ttyd -W -i 127.0.0.1 -p "$PORT" -c "$WEB_USER:$WEB_PASS" \
      "$BASE/shell.sh" >> "$LOG" 2>&1 &
    echo $! > "$PIDF"
    for i in $(seq 1 30); do up && { echo "ttyd siap pid $(cat "$PIDF")"; exit 0; }; sleep 1; done
    echo "ttyd gagal siap" >&2; tail -15 "$LOG" >&2; exit 1
    ;;
  stop)
    if alive; then kill "$(cat "$PIDF")" 2>/dev/null && echo "dihentikan"; fi
    rm -f "$PIDF"; echo "stop selesai"
    ;;
  status)
    alive && echo "proses : HIDUP pid $(cat "$PIDF")" || echo "proses : MATI"
    echo "lokal  : 7681 $(curl -s -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:$PORT/ 2>/dev/null)"
    echo "publik : $(curl -s -o /dev/null -w '%{http_code}' -m 10 https://hp.dnstoreid.app/ 2>/dev/null)"
    ;;
  *) echo "pakai: $0 {start|stop|status}" ;;
esac