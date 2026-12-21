#!/bin/bash
set -u
cd "$HOME/dnmail"
cp -a src/server.js src/server.js.bak-domain
python3 - <<'PY'
import os
p = os.path.expanduser('~/dnmail/src/server.js')
s = open(p).read()
s = s.replace("process.env.DOMAINS || 'mail.dnstoreid.app'", "process.env.DOMAINS || 'mail.dnstoreid.com'")
open(p, 'w').write(s)
print('default domain:', "mail.dnstoreid.com'" in s)
PY
# pastikan .env di-load oleh launcher
F="$HOME/bin/dnmail.sh"
if ! grep -q "dotenv\|--env-file\|\.env" "$F"; then
  sed -i 's|cd "\$HOME/dnmail" \|\| exit 1|cd "$HOME/dnmail" \|\| exit 1\n    set -a; . "$HOME/dnmail/.env" 2>/dev/null; set +a|' "$F"
  echo "launcher Loads .env"
fi
grep -n "set -a" "$F" | head -2
bash -n "$F" && echo "sintaks OK"
bash "$F" stop >/dev/null 2>&1; sleep 2; bash "$F" start | tail -1; sleep 3
curl -s -m 8 http://127.0.0.1:3220/health | head -c 220; echo
curl -s -m 12 -o /dev/null -w "mail=%{http_code}\n" https://mail.dnstoreid.com/