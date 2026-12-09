#!/data/data/com.termux/files/usr/bin/bash
# Autostart layanan HP saat boot (butuh app Termux:Boot + optimasi baterai dimatikan).
sleep 30
command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
[ -x "$HOME/hp-agent/start.sh" ] && "$HOME/hp-agent/start.sh" >> "$HOME/hp-agent/boot.log" 2>&1 || true
[ -x "$HOME/bin/start.sh" ] && "$HOME/bin/start.sh" >> "$HOME/bot-boot.log" 2>&1 || true
[ -x "$HOME/bin/router.sh" ] && "$HOME/bin/router.sh" start >> "$HOME/router-boot.log" 2>&1 || true
if ! curl -s -o /dev/null --max-time 3 http://127.0.0.1:9120/ 2>/dev/null; then
  mkdir -p "$HOME/.hermes/logs"
  nohup hermes gateway run >> "$HOME/.hermes/logs/gateway.log" 2>&1 &
fi
[ -x "$HOME/bin/ttyd.sh" ] && bash "$HOME/bin/ttyd.sh" start >> "$HOME/ttyd-boot.log" 2>&1 || true
[ -x "$HOME/bin/chromium-cdp.sh" ] && bash "$HOME/bin/chromium-cdp.sh" start >> "$HOME/cdp-boot.log" 2>&1 || true
[ -x "$HOME/bin/watchdog.sh" ] && { nohup bash "$HOME/bin/watchdog.sh" >> "$HOME/watchdog.out" 2>&1 & }
