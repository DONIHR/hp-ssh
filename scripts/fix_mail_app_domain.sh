#!/bin/bash
set -u
cd "$HOME/dnmail"
for f in src/server.js public/app.js public/index.html; do
  cp -a "$f" "$f.bak-app-domain"
  sed -i 's/dnstoreid\.app/dnstoreid.com/g' "$f"
done
grep -c "dnstoreid.com" src/server.js public/app.js public/index.html
grep -c "dnstoreid.app" src/server.js public/app.js public/index.html || true
# launcher & skrip HP: hostname publik
for f in "$HOME/bin/status.sh" "$HOME/bin/router.sh" "$HOME/bin/ttyd.sh"; do
  sed -i 's|bot-hp\.dnstoreid\.app|bot.dnstoreid.com|g; s|rout-hp\.dnstoreid\.app|rout.dnstoreid.com|g; s|hp\.dnstoreid\.app|hp.dnstoreid.com|g' "$f"
done
grep -rn "dnstoreid.app" "$HOME/bin" | grep -v "\.bak" | head -3
bash "$HOME/bin/dnmail.sh" stop >/dev/null 2>&1; sleep 2; bash "$HOME/bin/dnmail.sh" start | tail -1; sleep 3
curl -s -m 8 http://127.0.0.1:3220/health | head -c 200; echo
curl -s -m 12 -o /dev/null -w "mail=%{http_code}\n" https://mail.dnstoreid.com/