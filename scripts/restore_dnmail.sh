#!/bin/bash
set -u
cd "$HOME" || exit 1
pkill -f 'node src/server.js' 2>/dev/null; sleep 1
rm -rf "$HOME/dnmail"
mkdir -p "$HOME/dnmail"
tar -xzf "$HOME/dnmail.tgz" -C "$HOME" && echo "dnmail ok"
# SMTP tak bisa port 25 di Android (bukan root)
sed -i 's|^SMTP_PORT=.*|SMTP_PORT=2525|' "$HOME/dnmail/.env"
chmod 600 "$HOME/dnmail/.env"
cd "$HOME/dnmail" && nohup node src/server.js >> "$HOME/dnmail.log" 2>&1 &
sleep 4
echo "3220: $(curl -s -m 8 -o /dev/null -w '%{http_code}' http://127.0.0.1:3220/)"
echo "health: $(curl -s -m 8 http://127.0.0.1:3220/health | head -c 160)"
tail -3 "$HOME/dnmail.log"