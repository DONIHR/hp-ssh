#!/bin/bash
set -u
echo "== referensi proot di skrip =="
grep -rl "proot" "$HOME/bin" "$HOME/.termux/boot" 2>/dev/null | head -5
echo "== hapus sisa proot =="
rm -rf "$PREFIX/var/lib/proot-distro"
yes | pkg uninstall -y proot-distro proot >/dev/null 2>&1
command -v proot || echo "proot: sudah tidak ada"
echo "== pasang root_tune ke watchdog =="
F="$HOME/bin/watchdog.sh"
if grep -q 'root_tune.sh' "$F"; then echo "sudah ada"; else
python3 - "$F" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
anchor = "  local tp; tp=$(cat \"$HOME/cloudflared.pid\" 2>/dev/null || true)"
add = "  bash \"$HOME/bin/root_tune.sh\" quiet >/dev/null 2>&1\n"
if anchor in s and 'root_tune.sh' not in s:
    s = s.replace(anchor, add + anchor, 1)
    open(p, 'w').write(s)
    print('watchdog dipatch')
PY
fi
bash -n "$F" && echo "sintaks watchdog OK"
echo "== status =="
for p in 3000 20128 9120 3220; do printf "  %s=%s\n" "$p" "$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/)"; done