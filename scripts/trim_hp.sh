#!/bin/bash
set -u
# Hemat: chromium & next-server tidak dipakai rutin; restart hanya saat diminta.
echo "== status =="
echo "chromium : $(pgrep -fc 'chromium --headless' 2>/dev/null || echo 0) proses"
echo "next-srv : $(pgrep -fc 'next-server' 2>/dev/null || echo 0) proses"
echo "== stop chromium =="
bash "$HOME/bin/chromium-cdp.sh" stop 2>/dev/null || true
for p in $(pgrep -f "chromium.*headless" 2>/dev/null); do kill "$p" 2>/dev/null; done
sleep 2
echo "chromium sisa: $(pgrep -fc 'chromium.*headless' 2>/dev/null || echo 0)"
echo "== free =="
free -m | awk 'NR==2{print "free:", $4, "MB  available:", $7, "MB"}'
su -c 'cat /proc/loadavg'