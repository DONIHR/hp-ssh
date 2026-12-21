#!/bin/bash
set -u
PAT=$(printf 'node src/index.%s' js)
for p in $(pgrep -f "$PAT"); do kill "$p" 2>/dev/null; done
sleep 2
bash "$HOME/bin/start.sh" 2>&1 | tail -2
sleep 8
echo "-- proses: $(pgrep -f "$PAT" | wc -l)"
echo "-- log:"; tail -12 "$HOME/bot-run.log" | cut -c1-140
echo "-- 3000=$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/)"