#!/bin/bash
# Start 9router native Termux (v0.6.3) lewat pty.
LOG="$HOME/router-termux.log"
PAT='9router -p 20128'
pkill -f 'cli.js -p 20128' 2>/dev/null
pkill -f "$PAT" 2>/dev/null; sleep 2
printf '[%s] start\n' "$(date '+%F %T')" >> "$LOG"
setsid script -q -c "9router -p 20128 -H 127.0.0.1 -n -l --skip-update" /dev/null </dev/null >> "$LOG" 2>&1 &
sleep 20
echo "lokal: $(curl -s -m 8 -o /dev/null -w '%{http_code}' http://127.0.0.1:20128/)"
K=$(grep -m1 '^HERMES_PROVIDER_RT_CDFFD5DD_API_KEY=' "$HOME/.hermes/.env" | cut -d= -f2-)
echo "models: $(curl -s -m 30 -o /dev/null -w '%{http_code}' http://127.0.0.1:20128/v1/models)"
echo "chat: $(curl -s -m 90 -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:20128/v1/chat/completions -H "Authorization: Bearer $K" -H 'Content-Type: application/json' -d '{"model":"bzl/auto:free","messages":[{"role":"user","content":"hi"}],"max_tokens":1,"stream":false}')"
echo "proses: $(pgrep -f "$PAT" | wc -l)"
grep -a '\[DB\] Driver' "$LOG" | tail -1
tail -4 "$LOG" | cut -c1-140