#!/data/data/com.termux/files/usr/bin/bash
# Autostart penuh saat HP boot (butuh app Termux:Boot + optimasi baterai dimatikan).
# Semua layanan + penjaga. Idempoten: service yang sudah hidup tidak diganggu.
sleep 30
export PATH="/data/data/com.termux/files/usr/bin:/system/bin:/system/xbin:$PATH"
command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true

# 1. pintu semua domain
[ -x "$HOME/bin/tunnel.sh" ] && bash "$HOME/bin/tunnel.sh" start >> "$HOME/tunnel-boot.log" 2>&1 || true

# 2. layanan
[ -x "$HOME/hp-agent/start.sh" ] && "$HOME/hp-agent/start.sh" >> "$HOME/hp-agent/boot.log" 2>&1 || true
[ -x "$HOME/bin/ttyd.sh" ] && bash "$HOME/bin/ttyd.sh" start >> "$HOME/ttyd-boot.log" 2>&1 || true
[ -x "$HOME/bin/start.sh" ] && "$HOME/bin/start.sh" >> "$HOME/bot-boot.log" 2>&1 || true
[ -x "$HOME/bin/router.sh" ] && bash "$HOME/bin/router.sh" start >> "$HOME/router-boot.log" 2>&1 || true
[ -x "$HOME/bin/chromium-cdp.sh" ] && bash "$HOME/bin/chromium-cdp.sh" start >> "$HOME/cdp-boot.log" 2>&1 || true
if ! curl -s -o /dev/null --max-time 3 http://127.0.0.1:9120/ 2>/dev/null; then
  mkdir -p "$HOME/.hermes/logs"
  nohup hermes gateway run >> "$HOME/.hermes/logs/gateway.log" 2>&1 &
fi

# 3. cron (jaring pengaman watchdog)
pgrep -x crond >/dev/null 2>&1 || nohup crond -n >> "$HOME/crond.log" 2>&1 &

# 4. penjaga
[ -x "$HOME/bin/watchdog.sh" ] && bash "$HOME/bin/watchdog.sh" ensure >> "$HOME/watchdog.out" 2>&1