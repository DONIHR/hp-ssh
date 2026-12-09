#!/data/data/com.termux/files/usr/bin/bash
# watchdog.sh v2 — self-healing semua layanan HP.
#   ensure -> pastikan daemon berjalan (dipanggil cron tiap 5 menit)
#   run    -> loop pemeriksaan (daemon)
LOG="$HOME/watchdog.log"; PIDF="$HOME/watchdog.pid"
INTERVAL="${WATCHDOG_INTERVAL:-45}"

say(){ printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }
rotate(){ local n; n=$(stat -c %s "$LOG" 2>/dev/null || echo 0); [ "${n:-0}" -gt 2000000 ] && mv -f "$LOG" "$LOG.1"; }
code(){ curl -s -o /dev/null -w '%{http_code}' -m 5 "$1" 2>/dev/null; }
up(){ [ "$(code "$1")" != "000" ]; }
me_alive(){
  local p; p=$(cat "$PIDF" 2>/dev/null) || return 1
  [ -n "${p:-}" ] && [ -d "/proc/$p" ] || return 1
  tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -q "watchdog.sh run"
}

check_all(){
  if ! up http://127.0.0.1:3000/;        then say "bot mati -> start";          bash "$HOME/bin/start.sh"      >> "$LOG" 2>&1; fi
  if ! up http://127.0.0.1:20128/;       then say "9router mati -> start";      bash "$HOME/bin/router.sh" start >> "$LOG" 2>&1; fi
  if ! up http://127.0.0.1:9000/health;  then say "agent mati -> start";        bash "$HOME/hp-agent/start.sh" >> "$LOG" 2>&1; fi
  if ! up http://127.0.0.1:7681/;        then say "ttyd mati -> start";         bash "$HOME/bin/ttyd.sh" start >> "$LOG" 2>&1; fi
  if ! up http://127.0.0.1:9120/;        then
    say "gateway mati -> start"; mkdir -p "$HOME/.hermes/logs"
    nohup hermes gateway run >> "$HOME/.hermes/logs/gateway.log" 2>&1 &
  fi
  if ! curl -s -m 4 http://127.0.0.1:9222/json/version >/dev/null 2>&1; then
    say "chromium CDP mati -> start"; bash "$HOME/bin/chromium-cdp.sh" start >> "$LOG" 2>&1
  fi
  local tp; tp=$(cat "$HOME/cloudflared.pid" 2>/dev/null || true)
  if [ -z "${tp:-}" ] || [ ! -d "/proc/$tp" ]; then
    say "cloudflared mati -> start"; bash "$HOME/bin/tunnel.sh" start >> "$LOG" 2>&1
  fi
}

case "${1:-run}" in
  ensure)
    if me_alive; then exit 0; fi
    rm -f "$PIDF"
    nohup bash "$0" run >> "$HOME/watchdog.out" 2>&1 &
    sleep 1
    echo "watchdog dihidupkan pid $(cat "$PIDF" 2>/dev/null)"
    ;;
  check) check_all; echo "selesai" ;;
  status)
    me_alive && echo "watchdog HIDUP pid $(cat "$PIDF")" || echo "watchdog MATI"
    tail -n 6 "$LOG" 2>/dev/null
    ;;
  stop)
    [ -f "$PIDF" ] && kill "$(cat "$PIDF")" 2>/dev/null; rm -f "$PIDF"; echo "watchdog dihentikan"
    ;;
  run)
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
    echo $$ > "$PIDF"
    say "watchdog run mulai pid $$"
    trap 'say "watchdog keluar"; rm -f "$PIDF"; exit 0' TERM INT
    while :; do
      rotate
      check_all
      sleep "$INTERVAL"
    done
    ;;
  *) echo "pakai: $0 {ensure|run|check|status|stop}" ;;
esac