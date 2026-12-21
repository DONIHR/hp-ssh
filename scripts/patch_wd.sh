#!/bin/bash
# Tambah dnmail ke watchdog.sh lalu jalankan dnmail.
F="$HOME/bin/watchdog.sh"
if grep -q 'dnmail mati' "$F"; then echo "sudah ada"; else
python3 - "$F" <<'PY'
import sys
p=sys.argv[1]; s=open(p).read()
anchor='if ! up http://127.0.0.1:7681/;        then say "ttyd mati -> start";           bash "$HOME/bin/ttyd.sh" start >> "$LOG" 2>&1; fi'
new=anchor+'\n  if ! up http://127.0.0.1:3220/health;  then say "dnmail mati -> start";       bash "$HOME/bin/dnmail.sh" start >> "$LOG" 2>&1; fi'
if anchor not in s:
    print('anchor tidak ada'); sys.exit(1)
open(p,'w').write(s.replace(anchor,new,1)); print('watchdog dipatch')
PY
fi
bash "$HOME/bin/dnmail.sh" start
sleep 3
echo "lokal3220=$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:3220/health)"
bash "$HOME/bin/watchdog.sh" ensure