#!/bin/bash
set -u
R="$HOME/bin/router.sh"
# 1) perbaiki komentar usang
sed -i 's|# Chromium headless + CDP untuk dipakai 9router (proot) lewat OBSCURA_CDP_ENDPOINT.|# Chromium headless + CDP (native Termux) untuk 9router lewat OBSCURA_CDP_ENDPOINT.|' "$HOME/bin/chromium-cdp.sh"
# 2) ekspor env browser ke 9router native
python3 - "$R" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
anchor = '    setsid script -q -c "taskset -c 4-7 9router'
if 'OBSCURA_CDP_ENDPOINT' in s:
    print('router.sh sudah punya env browser')
elif anchor not in s:
    print('anchor tidak ditemukan; isi baris launch:')
    for ln in s.splitlines():
        if 'setsid script' in ln: print('  ', ln[:120])
else:
    add = ('    export OBSCURA_CDP_ENDPOINT="http://127.0.0.1:9222"\n'
           '    export CHROME_PATH="$PREFIX/bin/chromium"\n'
           '    export NINEROUTER_BROWSER_BIN="$PREFIX/bin/chromium"\n')
    s = s.replace(anchor, add + anchor, 1)
    open(p, 'w').write(s)
    print('router.sh dipatch: env browser ditambahkan')
PY
bash -n "$R" && echo "sintaks OK"
grep -n "OBSCURA_CDP_ENDPOINT\|CHROME_PATH" "$R" | head -3