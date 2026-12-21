#!/bin/bash
set -u
H="$HOME/.hermes"
echo "== stop gateway =="
bash "$HOME/bin/gwrestart.sh" stop >/dev/null 2>&1
pkill -f 'gateway run' 2>/dev/null; sleep 5
echo "== terapkan state baru =="
mkdir -p "$H.pre-final-bak"
mv "$H/state.db" "$H.pre-final-bak/" 2>/dev/null || true
rm -f "$H/state.db-wal" "$H/state.db-shm"
tar -xzf "$HOME/final-sync.tgz" -C "$H" && echo "ekstrak ok"
mv "$H/state.sync.db" "$H/state.db"
python3 - "$HOME" <<'PY'
import sqlite3, os, sys
home = sys.argv[1]
c = sqlite3.connect(os.path.join(home, '.hermes', 'state.db'))
c.execute("update sessions set cwd=? where cwd='/root'", (home,))
c.commit()
print('sessions=%d messages=%d' % (
    c.execute('select count(*) from sessions').fetchone()[0],
    c.execute('select count(*) from messages').fetchone()[0]))
PY
echo "== start gateway =="
nohup hermes gateway run >> "$H/logs/gateway.log" 2>&1 &
for i in $(seq 1 40); do c=$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:9120/); [ "$c" != "000" ] && [ "$c" != "503" ] && break; sleep 3; done
echo "lokal9120=$c"
du -sh "$H/state.db"