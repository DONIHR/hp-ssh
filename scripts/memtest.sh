#!/bin/bash
# Uji apakah crash /v1/models karena batas memori (heap V8 / LMK Android).
PAT=$(printf 'cli.%s -p 2012%s' js 8)
for p in $(pgrep -f "$PAT"); do kill -9 "$p" 2>/dev/null; done
sleep 3
HEAP="${1:-700}"
nohup proot-distro login ubuntu -- /bin/sh -c "export NODE_OPTIONS=--max-old-space-size=$HEAP; cd /opt/9router && exec /opt/node/bin/node cli.js -p 20128 -H 127.0.0.1 -n -l --skip-update" >> "$HOME/router-run.log" 2>&1 &
sleep 30
P=$(pgrep -f "$PAT" | head -1)
echo "heap=$HEAP | RSS awal: $(awk '/VmRSS/{print $2" kB"}' /proc/${P:?}/status 2>/dev/null)"
curl -s -m 60 -o /dev/null -w "GET /v1/models: %{http_code}\n" http://127.0.0.1:20128/v1/models
sleep 4
P2=$(pgrep -f "$PAT" | head -1)
if [ -n "$P2" ]; then echo "HIDUP setelah request, RSS=$(awk '/VmRSS/{print $2}' /proc/$P2/status 2>/dev/null) kB | free=$(free -m | awk 'NR==2{print $4}')MB"; else echo "MATI setelah request"; fi
tail -4 "$HOME/router-run.log" | cut -c1-130