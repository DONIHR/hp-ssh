#!/data/data/com.termux/files/usr/bin/bash
# Kelola dnmail (HTTP 3220, SMTP 2525) di HP lewat pty.
LOG="$HOME/dnmail.log"; PORT=3220
alive(){ pgrep -f 'node src/server.js' >/dev/null 2>&1; }
h(){ curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://127.0.0.1:$PORT$1" 2>/dev/null; }
case "${1:-}" in
  start)
    alive && { echo "sudah jalan"; exit 0; }
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
    cd "$HOME/dnmail" || exit 1
    setsid script -q -c "node src/server.js" /dev/null </dev/null >> "$LOG" 2>&1 &
    for i in $(seq 1 20); do [ "$(h /)" != "000" ] && { echo "siap $(h /)"; exit 0; }; sleep 1; done
    echo "gagal start"; tail -5 "$LOG" >&2; exit 1
    ;;
  stop)
    for p in $(pgrep -f 'node src/server.js'); do kill "$p" 2>/dev/null; done; echo "dihentikan"
    ;;
  status) echo "lokal: $(h /health)"; alive && echo "proses: HIDUP" || echo "proses: MATI"; tail -3 "$LOG" ;;
  *) echo "pakai: $0 {start|stop|status}" ;;
esac