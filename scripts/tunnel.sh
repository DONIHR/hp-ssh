#!/data/data/com.termux/files/usr/bin/bash
# tunnel.sh — supervisor cloudflared (tunnel Hp) dengan pidfile.
BASE="$HOME/hp-vps"; TOK="$BASE/tunnel.token"; LOG="$BASE/hp-vps.log"; PIDF="$HOME/cloudflared.pid"
alive(){ [ -f "$PIDF" ] && p=$(cat "$PIDF" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
case "${1:-start}" in
  start)
    if alive; then echo "cloudflared sudah jalan"; exit 0; fi
    [ -s "$TOK" ] || { echo "token tunnel tidak ada: $TOK" >&2; exit 1; }
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
    rm -f "$PIDF"
    nohup cloudflared tunnel --no-autoupdate --edge-ip-version 4 run --token-file "$TOK" >> "$LOG" 2>&1 &
    echo $! > "$PIDF"
    sleep 4
    if alive; then echo "cloudflared siap pid $(cat "$PIDF")"; else echo "cloudflared gagal start" >&2; tail -10 "$LOG" >&2; exit 1; fi
    ;;
  stop) alive && kill "$(cat "$PIDF")" 2>/dev/null; rm -f "$PIDF"; echo dihentikan ;;
  status) alive && echo "cloudflared HIDUP pid $(cat "$PIDF")" || echo "cloudflared MATI" ;;
  *) echo "pakai: $0 {start|stop|status}" ;;
esac