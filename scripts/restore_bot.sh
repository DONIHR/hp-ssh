#!/bin/bash
set -u
cd "$HOME" || exit 1
echo "== stop bot =="
pkill -f 'node src/index.js' 2>/dev/null; sleep 2
echo "== backup =="
mv "$HOME/bot" "$HOME/bot-bak-vps" 2>/dev/null && echo "lama -> ~/bot-bak-vps"
mkdir -p "$HOME/bot"
echo "== ekstrak =="
tar -xzf "$HOME/bot-migrate.tgz" -C "$HOME/bot" && echo "bot ok"
echo "== pakai node_modules lama =="
[ -d "$HOME/bot-bak-vps/node_modules" ] && cp -a "$HOME/bot-bak-vps/node_modules" "$HOME/bot/node_modules" && echo "node_modules disalin"
echo "== env HP =="
sed -i 's|^WEBAPP_URL=.*|WEBAPP_URL=https://bot-hp.dnstoreid.app|; s|^GATEWAY_BASE_URL=.*|GATEWAY_BASE_URL=https://bot-hp.dnstoreid.app|' "$HOME/bot/.env"
grep -q '^DISABLE_BOT=' "$HOME/bot/.env" && sed -i 's|^DISABLE_BOT=.*|DISABLE_BOT=true|' "$HOME/bot/.env" || echo 'DISABLE_BOT=true' >> "$HOME/bot/.env"
chmod 600 "$HOME/bot/.env"
grep -E '^(WEBAPP_URL|GATEWAY_BASE_URL|DISABLE_BOT|GATEWAY_PORT)=' "$HOME/bot/.env"
echo "== start =="
bash "$HOME/bin/start.sh" 2>&1 | tail -3
sleep 6
echo "3000: $(curl -s -m 8 -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/)"
echo "3001: $(curl -s -m 8 -o /dev/null -w '%{http_code}' http://127.0.0.1:3001/health)"
echo "proses: $(pgrep -fc 'node src/index.js')"
echo "== data =="
ls -lh "$HOME/bot/data/store.db"* 2>/dev/null | awk '{print $5,$9}'