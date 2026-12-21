#!/bin/bash
set -u
H="$HOME/.hermes"
echo "== unduh =="
curl -s -m 400 -C - -o "$HOME/final-sync3.tgz" https://dl.dnstoreid.app/migrate/final-sync3.tgz
curl -s -m 60 -C - -o "$HOME/usage-delta.json.gz" https://dl.dnstoreid.app/migrate/usage-delta.json.gz
ls -lh "$HOME/final-sync3.tgz" "$HOME/usage-delta.json.gz" | awk '{print $5, $9}'
echo "== stop gateway =="
bash "$HOME/bin/gwrestart.sh" stop >/dev/null 2>&1
for p in $(pgrep -f 'gateway run'); do kill "$p" 2>/dev/null; done
sleep 5
mv "$H/state.db" "$H/pre-final3-state.db" 2>/dev/null || true
rm -f "$H/state.db-wal" "$H/state.db-shm"
tar -xzf "$HOME/final-sync3.tgz" -C "$H" && mv "$H/state.sync3.db" "$H/state.db" && echo "state diterapkan"
NODE_OPTIONS=--experimental-sqlite node -e '
const {DatabaseSync}=require("node:sqlite");
const c=new DatabaseSync(process.env.HOME+"/.hermes/state.db");
c.exec("PRAGMA busy_timeout=15000");
c.prepare("update sessions set cwd=? where cwd=?").run(process.env.HOME,"/root");
console.log("sessions="+c.prepare("select count(*) c from sessions").get().c, "messages="+c.prepare("select count(*) c from messages").get().c, "last="+c.prepare("select max(last_activity_at) m from sessions").get().m);
' 2>&1 | grep -av ExperimentalWarning
rm -f "$H/pre-final3-state.db"
echo "== gabung delta usage 9router =="
NODE_OPTIONS=--experimental-sqlite node -e '
const fs=require("fs"), zlib=require("zlib");
const {DatabaseSync}=require("node:sqlite");
const rows=JSON.parse(zlib.gunzipSync(fs.readFileSync(process.env.HOME+"/usage-delta.json.gz")).toString());
const db=new DatabaseSync(process.env.HOME+"/.9router/db/data.sqlite");
db.exec("PRAGMA busy_timeout=15000");
const cols=["id","timestamp","provider","model","connectionId","apiKey","endpoint","promptTokens","completionTokens","cost","status","tokens"];
const ins=db.prepare("INSERT OR IGNORE INTO usageHistory(id,timestamp,provider,model,connectionId,apiKey,endpoint,promptTokens,completionTokens,cost,status,tokens,meta) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)");
const before=db.prepare("select count(*) c from usageHistory").get().c;
let n=0;
db.exec("BEGIN");
for(const r of rows){
  const v=cols.map(c=>r[c]===undefined?null:r[c]);
  if(v[11]==null && r.meta!==undefined) v[11]=0;
  try{ const res=ins.run(...v,"{}"); if(res.changes) n++; }catch(e){ console.log("skip",e.message,r.id); }
}
db.exec("COMMIT");
const after=db.prepare("select count(*) c, max(timestamp) last from usageHistory").get();
console.log("sebelum",before,"ditambah",n,"sesudah",after.c,"terakhir",after.last);
' 2>&1 | grep -av ExperimentalWarning
echo "== start gateway =="
nohup taskset -c 4-7 hermes gateway run >> "$H/logs/gateway.log" 2>&1 &
for i in $(seq 1 40); do c=$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:9120/); [ "$c" != "000" ] && [ "$c" != "503" ] && break; sleep 3; done
echo "lokal9120=$c"
rm -f "$HOME/final-sync3.tgz" "$HOME/usage-delta.json.gz"
curl -s -o /dev/null -w "3000=%{http_code}\n" http://127.0.0.1:3000/