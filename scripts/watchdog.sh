#!/data/data/com.termux/files/usr/bin/bash
# Watchdog layanan HP: cek tiap 60s, hidupkan ulang yang mati. Satu proses saja.
LOG="$HOME/watchdog.log"
PIDF="$HOME/watchdog.pid"

if [ "${1:-}" = "stop" ]; then
  [ -f "$PIDF" ] && kill "$(cat "$PIDF")" 2>/dev/null; rm -f "$PIDF"; echo "watchdog dihentikan"; exit 0
fi

# cegah dobel
if [ -f "$PIDF" ]; then
  p=$(cat "$PIDF" 2>/dev/null)
  if [ -n "${p:-}" ] && [ -d "/proc/$p" ] && grep -qa watchdog "$(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null)" 2>/dev/null; then
    echo "watchdog sudah jalan pid $p"; exit 0
  fi
fi

say(){ printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }
up(){ [ "$(curl -s -o /dev/null -w '%{http_code}' -m 5 "$1" 2>/dev/null)" != "000" ]; }

command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
echo $$ > "$PIDF"
say "watchdog mulai pid $$"

while :; do
  if ! up http://127.0.0.1:3000/; then
    say "bot mati -> start"; bash "$HOME/bin/start.sh" >> "$LOG" 2>&1
  fi
  if ! up http://127.0.0.1:20128/; then
    say "9router mati -> start"; bash "$HOME/bin/router.sh" start >> "$LOG" 2>&1
  fi
  if ! up http://127.0.0.1:9000/health; then
    say "agent mati -> start"; bash "$HOME/hp-agent/start.sh" >> "$LOG" 2>&1
  fi
  if ! up http://127.0.0.1:7681/; then
    say "ttyd mati -> start"; bash "$HOME/bin/ttyd.sh" start >> "$LOG" 2>&1
  fi
  if ! curl -s -m 3 http://127.0.0.1:9222/json/version >/dev/null 2>&1; then
    say "chromium CDP mati -> start"; bash "$HOME/bin/chromium-cdp.sh" start >> "$LOG" 2>&1
  fi
  if ! up http://127.0.0.1:9120/; then
    say "gateway mati -> start"
    mkdir -p "$HOME/.hermes/logs"
    nohup hermes gateway run >> "$HOME/.hermes/logs/gateway.log" 2>&1 &
  fi
  sleep 60
done