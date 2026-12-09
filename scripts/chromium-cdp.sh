#!/data/data/com.termux/files/usr/bin/bash
# Chromium headless + CDP untuk dipakai 9router (proot) lewat OBSCURA_CDP_ENDPOINT.
# Port 9222 hanya di 127.0.0.1 (localhost dibagi proot <-> Termux).
LOG="$HOME/chromium-cdp.log"; PIDF="$HOME/chromium-cdp.pid"; PROF="$HOME/chr-profile"

alive(){ [ -f "$PIDF" ] && p=$(cat "$PIDF" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
cdp_ok(){ curl -s -m 3 http://127.0.0.1:9222/json/version >/dev/null 2>&1; }

case "${1:-start}" in
  start)
    if cdp_ok; then echo "CDP sudah siap (9222)"; exit 0; fi
    mkdir -p "$PROF"
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
    nohup chromium --headless=new --no-sandbox --disable-gpu --disable-dev-shm-usage \
      --disable-features=Translate,BackForwardCache --no-first-run --no-default-browser-check \
      --remote-debugging-address=127.0.0.1 --remote-debugging-port=9222 \
      --user-data-dir="$PROF" about:blank >> "$LOG" 2>&1 &
    echo $! > "$PIDF"
    for i in $(seq 1 40); do cdp_ok && { echo "CDP siap pid $(cat "$PIDF")"; exit 0; }; sleep 1; done
    echo "CDP gagal siap" >&2; tail -10 "$LOG" >&2; exit 1
    ;;
  stop)
    if alive; then kill "$(cat "$PIDF")" 2>/dev/null; fi
    rm -f "$PIDF"; echo "dihentikan"
    ;;
  status)
    alive && echo "proses : HIDUP pid $(cat "$PIDF")" || echo "proses : MATI"
    echo "CDP    : $(curl -s -m 3 http://127.0.0.1:9222/json/version 2>/dev/null | head -c 120)"
    ;;
  *) echo "pakai: $0 {start|stop|status}" ;;
esac