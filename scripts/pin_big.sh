#!/bin/bash
# Sematkan proses berat ke core besar (4-7) di semua launcher; idempoten.
set -u
BIG="4-7"
# 1) watchdog: start bot & gateway pakai taskset
F="$HOME/bin/watchdog.sh"
if grep -q "taskset -c $BIG" "$F"; then echo "watchdog sudah"; else
  sed -i "s|bash \"\$HOME/bin/start.sh\"      >> \"\$LOG\" 2>&1|taskset -c $BIG bash \"\$HOME/bin/start.sh\" >> \"\$LOG\" 2>\&1|" "$F"
  sed -i "s|nohup hermes gateway run >> \"\$HOME/.hermes/logs/gateway.log\" 2>&1 &|nohup taskset -c $BIG hermes gateway run >> \"\$HOME/.hermes/logs/gateway.log\" 2>\&1 \&|" "$F"
  echo "watchdog dipatch"
fi
# 2) router.sh (9router native)
R="$HOME/bin/router.sh"
if grep -q "taskset -c $BIG" "$R"; then echo "router sudah"; else
  sed -i "s|setsid script -q -c \"9router |setsid script -q -c \"taskset -c $BIG 9router |" "$R"
  echo "router dipatch"
fi
# 3) bot start.sh
S="$HOME/bin/start.sh"
if grep -q "taskset -c $BIG" "$S"; then echo "start.sh sudah"; else
  sed -i "s|nohup node src/index.js|nohup taskset -c $BIG node src/index.js|" "$S"
  echo "start.sh dipatch"
fi
echo "== cek =="
grep -c "taskset -c $BIG" "$F" "$R" "$S"
bash -n "$F" && bash -n "$R" && bash -n "$S" && echo "sintaks OK"