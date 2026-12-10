#!/bin/bash
# Cek endpoint usage 9router di HP (dari Termux; password dari rootfs proot, tidak ditampilkan).
RD=$(for c in "$PREFIX/var/lib/proot-distro/containers/ubuntu/rootfs" "$PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu"; do [ -f "$c/etc/os-release" ] && echo "$c" && break; done)
PF="$RD/root/.9router/.dashboard-password"
P=$(cat "$PF" 2>/dev/null)
[ -z "$P" ] && { echo "password dashboard tidak ada di $PF"; ls -la "$RD/root/.9router/" 2>/dev/null | head -8; exit 1; }
O="$HOME/probe-out"; mkdir -p "$O"; J="$O/cookie.txt"; rm -f "$J"
echo "=== login ==="
curl -s -m 60 -c "$J" -o "$O/login.json" -w "code=%{http_code}\n" \
  -X POST -H 'Content-Type: application/json' -d "{\"password\":\"$P\"}" http://127.0.0.1:20128/api/auth/login
head -c 120 "$O/login.json"; echo
echo "=== endpoint usage ==="
for u in /api/usage/stats /api/usage/chart /api/usage/history /api/usage/providers /api/usage/logs /api/usage/request-details; do
  printf '%-30s ' "$u"
  curl -s -m 90 -b "$J" -o "$O/u.json" -w "code=%{http_code} byte=%{size_download} " "http://127.0.0.1:20128$u"
  head -c 110 "$O/u.json" | tr -d '\n'; echo
done