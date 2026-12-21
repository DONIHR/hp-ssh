#!/bin/bash
set -u
H="$HOME/.hermes"
echo "== unduh =="
curl -s -m 300 -C - -o "$HOME/final-sync2.tgz" https://dl.dnstoreid.app/migrate/final-sync2.tgz
curl -s -m 60 -C - -o "$HOME/usage-history.json.gz" https://dl.dnstoreid.app/migrate/usage-history.json.gz
ls -lh "$HOME/final-sync2.tgz" "$HOME/usage-history.json.gz" | awk '{print $5, $9}'
echo "== stop gateway =="
bash "$HOME/bin/gwrestart.sh" stop >/dev/null 2>&1
pkill -f 'gateway run' 2>/dev/null; sleep 5
mv "$H/state.db" "$H/pre-final2-state.db" 2>/dev/null || true
rm -f "$H/state.db-wal" "$H/state.db-shm"
tar -xzf "$HOME/final-sync2.tgz" -C "$H" && mv "$H/state.sync2.db" "$H/state.db" && echo "state diterapkan"
python3 - "$HOME" <<'PY'
import sqlite3, os, sys
home = sys.argv[1]
c = sqlite3.connect(os.path.join(home, '.hermes', 'state.db'))
c.execute("update sessions set cwd=? where cwd='/root'", (home,))
c.commit()
print('sessions=%d messages=%d' % (c.execute('select count(*) from sessions').fetchone()[0],
                                  c.execute('select count(*) from messages').fetchone()[0]))
PY
rm -f "$H/pre-final2-state.db"
echo "== gabung usage 9router =="
NODE_OPTIONS=--experimental-sqlite node -e '
const fs=require("fs"), zlib=require("zlib");
const {DatabaseSync}=require("node:sqlite");
const rows=JSON.parse(zlib.gunzipSync(fs.readFileSync(process.env.HOME+"/usage-history.json.gz")).toString());
const db=new DatabaseSync(process.env.HOME+"/.9router/db/data.sqlite");
db.exec("PRAGMA busy_timeout=15000");
const ins=db.prepare("INSERT OR IGNORE INTO usageHistory(id,timestamp,provider,model,connectionId,apiKey,endpoint,promptTokens,completionTokens,cost,status,tokens,meta) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)");
const before=db.prepare("select count(*) c from usageHistory").get().c;
let n=0;
db.exec("BEGIN");
for(const r of rows){ try{ const res=ins.run(r[0],r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8],r[9],r[10],r[11],"{}"); if(res.changes) n++; }catch(e){} }
db.exec("COMMIT");
const after=db.prepare("select count(*) c, max(timestamp) last from usageHistory").get();
console.log("sebelum",before,"ditambah",n,"sesudah",after.c,"terakhir",after.last);
' 2>&1 | grep -av ExperimentalWarning
echo "== start gateway =="
nohup hermes gateway run >> "$H/logs/gateway.log" 2>&1 &
for i in $(seq 1 40); do c=$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:9120/); [ "$c" != "000" ] && [ "$c" != "503" ] && break; sleep 3; done
echo "lokal9120=$c"; rm -f "$HOME/final-sync2.tgz" "$HOME/usage-history.json.gz"