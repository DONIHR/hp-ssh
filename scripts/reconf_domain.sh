#!/bin/bash
set -u
C="$HOME/.hermes/config.yaml"
cp -a "$C" "$C.bak-domain3"
python3 - "$C" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p).read()
n0 = s
# provider default rt
s = s.replace('  provider: "rt"\n\n  # API configuration (falls back to OPENROUTER_API_KEY env var)\n  # api_key: "your-key-here"  # Uncomment to set here instead of .env\n  base_url: "https://rout.dnstoreid.app/v1"',
              '  provider: "rt"\n\n  # API configuration (falls back to OPENROUTER_API_KEY env var)\n  # api_key: "your-key-here"  # Uncomment to set here instead of .env\n  base_url: "http://127.0.0.1:20128/v1"')
# semua base_url lama
s = s.replace('base_url: https://rout.dnstoreid.app/v1', 'base_url: http://127.0.0.1:20128/v1')
s = s.replace('base_url: https://router.dnstoreid.app/v1', 'base_url: https://api.dnstoreid.tech/v1')
s = s.replace('https://rout.dnstoreid.app/v1', 'http://127.0.0.1:20128/v1')
open(p, 'w').write(s)
print('config berubah:', s != n0)
PY
grep -n "base_url:" "$C" | grep -v "#" | cut -c1-90

echo "== patch domain di bot src/public =="
cd "$HOME/bot"
grep -rl "dnstoreid.app" src public | while read -r f; do
  sed -i 's|https://router\.dnstoreid\.app|https://dnstoreid.com|g; s|dnstoreid\.app|dnstoreid.com|g' "$f"
done
grep -rno "dnstoreid\.[a-z]*" src public | sed 's/.*://' | sort | uniq -c
for f in $(grep -rl "dnstoreid" src | head -10); do node --check "$f" >/dev/null 2>&1 || echo "SINTAKS GAGAL $f"; done; echo "cek sintaks selesai"

echo "== pastikan net_tune dipanggil root_tune =="
grep -q "net_tune.sh" "$HOME/bin/root_tune.sh" || sed -i '3a bash "$HOME/bin/net_tune.sh" quiet >/dev/null 2>\&1 || true' "$HOME/bin/root_tune.sh"
grep -n "net_tune" "$HOME/bin/root_tune.sh" | head -2
bash -n "$HOME/bin/root_tune.sh" && echo "root_tune ok"
bash "$HOME/bin/net_tune.sh" quiet; echo "net_tune dijalankan"