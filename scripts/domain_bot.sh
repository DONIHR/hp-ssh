#!/bin/bash
set -u
B="$HOME/bot"
echo "== .env =="
sed -i 's|^GATEWAY_BASE_URL=.*|GATEWAY_BASE_URL=https://dnstoreid.tech|; s|^WEBAPP_URL=.*|WEBAPP_URL=https://dnstoreid.tech|' "$B/.env"
grep -E '^(GATEWAY_BASE_URL|WEBAPP_URL)=' "$B/.env"
echo "== bot.js =="
cp -f "$B/src/bot.js" "$B/src/bot.js.bak-domain"
sed -i 's|https://router\.dnstoreid\.app|https://dnstoreid.tech|g' "$B/src/bot.js"
grep -c "dnstoreid.tech" "$B/src/bot.js"
grep -n "dnstoreid\.app" "$B/src/bot.js" | head -3
echo "== restart bot =="
pkill -f "node src/index.js" 2>/dev/null
sleep 2
bash "$HOME/bin/start.sh" 2>&1 | tail -2
sleep 4
echo "3000=$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/)"
echo "== cek baseurl yang dilayani =="
curl -s -m 6 http://127.0.0.1:3000/api/config 2>/dev/null | head -c 200