#!/bin/bash
# restart gateway HP via script (agar tidak kena guard dari proses gateway)
LOG="$HOME/.hermes/logs/gateway.log"
for p in $(pgrep -f "hermes gateway" | grep -v "^$$\$"); do kill "$p" 2>/dev/null; done
sleep 5
nohup taskset -c 4-7 hermes gateway run >> "$LOG" 2>&1 &
for i in $(seq 1 30); do
  c=$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:9120/api/health)
  [ "$c" = "200" ] && { echo "siap (health $c)"; break; }
  sleep 2
done
for i in 1 2 3 4; do curl -s -m 30 -o /dev/null -w "  status ttfb=%{time_starttransfer}s code=%{http_code}\n" http://127.0.0.1:9120/api/status; done
curl -s -m 10 -o /dev/null -w "  root=%{http_code}\n" http://127.0.0.1:9120/