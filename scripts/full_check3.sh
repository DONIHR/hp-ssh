#!/bin/bash
echo "===== 1. VERSI ====="
echo "hermes : $(hermes --version 2>/dev/null)"
echo "9router: $(9router --version 2>/dev/null | head -1)"
echo "node   : $(node -v)  (proot: $(ls $PREFIX/var/lib/proot-distro 2>/dev/null | wc -l) item)"

echo "===== 2. PROSES ====="
for pat in "node src/index" "node src/server.js" "9router -p 20128" "cloudflared tunnel" "ttyd" "hp-agent" "gateway run" "watchdog.sh"; do
  printf "  %-22s %s\n" "$pat" "$(pgrep -fc "$pat" 2>/dev/null || echo 0)"
done

echo "===== 3. PORT LOKAL ====="
for p in 3000 3001 20128 9120 3220 7681 9000; do printf "  %-6s %s\n" "$p" "$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/)"; done

echo "===== 4. PUBLIK ====="
for h in dnstoreid.com www.dnstoreid.com api.dnstoreid.tech bot.dnstoreid.com hermes.dnstoreid.com rout.dnstoreid.com mail.dnstoreid.com hp.dnstoreid.com cmd.dnstoreid.com; do
  printf "  %-24s %s\n" "$h" "$(curl -s -m 12 -o /dev/null -w '%{http_code}' https://$h/)"
done

echo "===== 5. WEBAPP ENDPOINT ====="
for e in "/webapp/public" "/status" "/status/models" "/v1/models"; do
  printf "  %-18s %s\n" "$e" "$(curl -s -m 12 -o /dev/null -w '%{http_code}' https://dnstoreid.com$e)"
done
echo "  assets:"
for a in app.js style.css status.js favicon.ico; do
  printf "    %-12s %s\n" "$a" "$(curl -s -m 12 -o /dev/null -w '%{http_code} %{size_download}B' https://dnstoreid.com/$a)"
done

echo "===== 6. DATA (store.db) ====="
NODE_OPTIONS=--experimental-sqlite node -e '
const {DatabaseSync}=require("node:sqlite");
const db=new DatabaseSync(process.env.HOME+"/bot/data/store.db",{readOnly:true});
const tabs=db.prepare("select name from sqlite_master where type=\"table\" and name not like \"sqlite_%\"").all().map(r=>r.name);
console.log("  tabel:",tabs.length);
let tot=0;
for(const t of tabs){try{const c=db.prepare(`select count(*) c from "${t}"`).get().c; tot+=c;}catch(e){}}
console.log("  total baris semua tabel:",tot);
for(const t of ["users","api_keys","requests","api_logs","ledger","entitlements","invoices","payment_events","model_catalog","settings"]){
 try{console.log("   ",t.padEnd(16),db.prepare(`select count(*) c from "${t}"`).get().c);}catch(e){}
}
const ic=db.prepare("pragma integrity_check").get();console.log("  integrity:",Object.values(ic)[0]);
' 2>&1 | grep -av ExperimentalWarning

echo "===== 7. 9ROUTER DB ====="
NODE_OPTIONS=--experimental-sqlite node -e '
const {DatabaseSync}=require("node:sqlite");
const db=new DatabaseSync(process.env.HOME+"/.9router/db/data.sqlite",{readOnly:true});
const u=db.prepare("select count(*) c, max(timestamp) m from usageHistory").get();
console.log("  usageHistory:",u.c,"terakhir:",u.m);
try{console.log("  providers:",db.prepare("select count(*) c from providers").get().c);}catch(e){}
const ic=db.prepare("pragma integrity_check").get();console.log("  integrity:",Object.values(ic)[0]);
' 2>&1 | grep -av ExperimentalWarning

echo "===== 8. HERMES STATE ====="
NODE_OPTIONS=--experimental-sqlite node -e '
const {DatabaseSync}=require("node:sqlite");
const db=new DatabaseSync(process.env.HOME+"/.hermes/state.db",{readOnly:true});
console.log("  sessions:",db.prepare("select count(*) c from sessions").get().c,
 "messages:",db.prepare("select count(*) c from messages").get().c,
 "last:",db.prepare("select max(last_activity_at) m from sessions").get().m);
' 2>&1 | grep -av ExperimentalWarning

echo "===== 9. HERMES PROVIDER ====="
grep -nE "^  (rt|ai|custom|tk):|base_url: http|base_url: https://api" "$HOME/.hermes/config.yaml" | head -8
echo "  public_url: $(grep -c 'hermes.dnstoreid.com' "$HOME/.hermes/config.yaml")"

echo "===== 10. ROOT/OPTIMASI ====="
su -c 'settings get global settings_enable_monitor_phantom_procs' 2>/dev/null | sed 's/^/  phantom_procs=/'
su -c 'cmd deviceidle whitelist' 2>/dev/null | grep -c termux | sed 's/^/  whitelist_termux=/'
echo "  net: cc=$(su -c 'sysctl -n net.ipv4.tcp_congestion_control' 2>/dev/null) rmem=$(su -c 'sysctl -n net.core.rmem_max' 2>/dev/null) wifi=$(su -c 'iw dev wlan0 get power_save' 2>/dev/null | tr -d '\n')"
echo "  big_min=$(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_min_freq 2>/dev/null) down=$(cat /sys/devices/system/cpu/cpu4/cpufreq/schedutil/down_rate_limit_us 2>/dev/null)"
echo "  load=$(su -c 'cat /proc/loadavg' 2>/dev/null)  mem_free=$(free -m | awk 'NR==2{print $4}')MB"
echo "  disk=$(df -h /data/user/0 | awk 'NR==2{print $4}') free"

echo "===== 11. DISK TOP ====="
du -sh "$HOME"/* 2>/dev/null | sort -h | tail -6