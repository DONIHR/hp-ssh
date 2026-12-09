#!/data/data/com.termux/files/usr/bin/bash
# watchdog.sh v3 — self-healing semua layanan HP, dengan lock anti-ganda.
#   ensure -> pastikan daemon berjalan (cron tiap 5 menit)
#   run    -> loop pemeriksaan
#   check  -> satu putaran pemeriksaan
LOG="$HOME/watchdog.log"; PIDF="$HOME/watchdog.pid"; LOCK="$HOME/.watchdog.lock"
INTERVAL="${WATCHDOG_INTERVAL:-45}"

say(){ printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }
rotate(){ local n; n=$(stat -c %s "$LOG" 2>/dev/null || echo 0); [ "${n:-0}" -gt 2000000 ] && mv -f "$LOG" "$LOG.1"; }
code(){ curl -s -o /dev/null -w '%{http_code}' -m 5 "$1" 2>/dev/null; }
up(){ [ "$(code "$1")" != "000" ]; }
lock_pid(){ cat "$LOCK/pid" 2>/dev/null; }
lock_alive(){ local p; p=$(lock_pid); [ -n "${p:-}" ] && [ -d "/proc/$p" ]; }

check_all(){
  if ! up http://127.0.0.1:3000/;        then say "bot mati -> start";            bash "$HOME/bin/start.sh"      >> "$LOG" 2>&1; fi
  if ! up http://127.0.0.1:20128/;       then say "9router mati -> start";        bash "$HOME/bin/router.sh" start >> "$LOG" 2>&1; fi
  if ! up http://127.0.0.1:9000/health;  then say "agent mati -> start";          bash "$HOME/hp-agent/start.sh" >> "$LOG" 2>&1; fi
  if ! up http://127.0.0.1:7681/;        then say "ttyd mati -> start";           bash "$HOME/bin/ttyd.sh" start >> "$LOG" 2>&1; fi
  if ! up http://127.0.0.1:9120/; then
    if pgrep -f "hermes_cli.main.*gateway run" >/dev/null 2>&1; then
      say "gateway belum menjawab (proses ada) -> tunggu"
    else
      say "gateway mati -> start"; mkdir -p "$HOME/.hermes/logs"
      nohup hermes gateway run >> "$HOME/.hermes/logs/gateway.log" 2>&1 &
    fi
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
    if lock_alive; then exit 0; fi
    rm -rf "$LOCK"
    nohup bash "$0" run >> "$HOME/watchdog.out" 2>&1 &
    sleep 2
    if lock_alive; then echo "watchdog jalan pid $(lock_pid)"; else echo "gagal start" >&2; exit 1; fi
    ;;
  check) check_all; echo "selesai" ;;
  status)
    lock_alive && echo "watchdog HIDUP pid $(lock_pid)" || echo "watchdog MATI"
    tail -n 6 "$LOG" 2>/dev/null
    ;;
  stop)
    p=$(lock_pid 2>/dev/null || true)
    [ -n "${p:-}" ] && kill "$p" 2>/dev/null
    rm -rf "$LOCK"; rm -f "$PIDF"; echo "watchdog dihentikan"
    ;;
  run)
    if ! mkdir "$LOCK" 2>/dev/null; then
      other=$(lock_pid)
      if [ -n "${other:-}" ] && [ -d "/proc/$other" ]; then echo "sudah ada watchdog pid $other" >&2; exit 0; fi
      rm -rf "$LOCK"; mkdir "$LOCK" 2>/dev/null || exit 0
    fi
    echo $$ > "$LOCK/pid"; echo $$ > "$PIDF"
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
    say "watchdog run mulai pid $$"
    trap 'say "watchdog keluar"; rm -rf "$LOCK"; rm -f "$PIDF"; exit 0' TERM INT EXIT
    while :; do rotate; check_all; sleep "$INTERVAL"; done
    ;;
  *) echo "pakai: $0 {ensure|run|check|status|stop}" ;;
esac