#!/bin/bash
# Pantau 9router ~2 menit setelah start (RSS + status port).
PAT=$(printf 'cli.%s -p 2012%s' js 8)
bash "$HOME/bin/router.sh" start | tail -1
for i in $(seq 1 24); do
  P=$(pgrep -f "$PAT" | head -1)
  if [ -z "$P" ]; then echo "$(date '+%T') MATI"; break; fi
  RSS=$(awk '/VmRSS/{print $2}' /proc/$P/status 2>/dev/null)
  CH=$(awk '/Threads/{print $2}' /proc/$P/status 2>/dev/null)
  echo "$(date '+%T') hidup rss=${RSS:-?}kB thread=${CH:-?} http=$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:20128/)"
  sleep 5
done