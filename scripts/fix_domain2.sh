#!/bin/bash
set -u
B="$HOME/bot"
echo "== .env =="
sed -i 's|^WEBAPP_URL=.*|WEBAPP_URL=https://dnstoreid.com|; s|^GATEWAY_BASE_URL=.*|GATEWAY_BASE_URL=https://dnstoreid.com|' "$B/.env"
grep -q '^PUBLIC_BASE_URL=' "$B/.env" && sed -i 's|^PUBLIC_BASE_URL=.*|PUBLIC_BASE_URL=https://api.dnstoreid.tech|' "$B/.env" || printf 'PUBLIC_BASE_URL=https://api.dnstoreid.tech\n' >> "$B/.env"
grep -E '^(WEBAPP_URL|GATEWAY_BASE_URL|PUBLIC_BASE_URL)=' "$B/.env"
echo "== bot.js default =="
sed -i "s|'https://dnstoreid.tech'|'https://dnstoreid.com'|g" "$B/src/bot.js"
grep -c "dnstoreid.com" "$B/src/bot.js"
echo "== banner =="
python3 - "$B/public/index.html" <<'PY'
import sys, io
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old_a = 'Base URL baru: '
if 'Base URL baru: ' in s:
    import re
    s2 = re.sub(r'<span style="flex:1">Base URL baru:.*?</span>',
      '<span style="flex:1">Domain baru: <a href="https://dnstoreid.com" target="_blank" rel="noopener" style="color:#8ef0dc;text-decoration:underline">dnstoreid.com</a> &middot; API base: <code style="font-size:11px">api.dnstoreid.tech</code></span>',
      s, count=1, flags=re.S)
    io.open(p, 'w', encoding='utf-8').write(s2)
    print('banner diperbarui' if s2 != s else 'banner tidak berubah')
PY
echo "== restart bot =="
PAT=$(printf 'node src/index.%s' js)
for p in $(pgrep -f "$PAT"); do kill "$p" 2>/dev/null; done
sleep 2
bash "$HOME/bin/start.sh" 2>&1 | tail -1
sleep 5
echo "3000=$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/)"
curl -s -m 8 http://127.0.0.1:3000/ | grep -o "Domain baru[^<]*" | head -1