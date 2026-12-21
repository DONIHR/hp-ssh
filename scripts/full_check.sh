#!/bin/bash
echo "== versi =="
echo "hermes: $(hermes --version 2>&1 | head -1)"
echo "9router: $(9router --version 2>&1 | head -1)"
echo "node: $(node -v)"
echo "== lokal =="
for p in 3000 3001 20128 9120 3220 7681 9000; do printf "  %-5s %s\n" "$p" "$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/ 2>/dev/null)"; done
echo "== 9router model: $(curl -s -m 30 -o /dev/null -w '%{http_code}' http://127.0.0.1:20128/v1/models)"
K=$(grep -m1 '^HERMES_PROVIDER_RT_CDFFD5DD_API_KEY=' "$HOME/.hermes/.env" | cut -d= -f2-)
echo "chat rt: $(curl -s -m 90 -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:20128/v1/chat/completions -H "Authorization: Bearer $K" -H 'Content-Type: application/json' -d '{"model":"bzl/auto:free","messages":[{"role":"user","content":"hi"}],"max_tokens":1,"stream":false}')"
echo "== proses =="
pgrep -fc 'node src/index.js'; pgrep -fc '9router -p 20128'; pgrep -fc 'gateway run'; pgrep -fc cloudflared
echo "== watchdog =="; bash "$HOME/bin/watchdog.sh" status 2>/dev/null | head -1
echo "== disk =="; df -h /data/user/0 | tail -1