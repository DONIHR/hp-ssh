#!/bin/bash
set -u
HOME_DIR="$HOME"
echo "== stop gateway =="
bash "$HOME/bin/gwrestart.sh" stop >/dev/null 2>&1
pkill -f 'gateway run' 2>/dev/null; sleep 4
echo "== perbaiki cwd sesi =="
python3 - "$HOME_DIR" <<'PY'
import sqlite3, os, sys
home = sys.argv[1]
db = os.path.join(home, '.hermes', 'state.db')
c = sqlite3.connect(db)
n = c.execute("select count(*) from sessions where cwd='/root'").fetchone()[0]
c.execute("update sessions set cwd=? where cwd='/root'", (home,))
c.commit()
print('sesi cwd=/root diperbaiki:', n)
PY
echo "== start gateway =="
nohup hermes gateway run >> "$HOME/.hermes/logs/gateway.log" 2>&1 &
sleep 45
ps -eo pid,pcpu,rss,args --sort=-pcpu 2>/dev/null | sed -n '2p' | cut -c1-90
grep -c "working directory does not exist" "$HOME/.hermes/logs/gateway.log" | tail -1