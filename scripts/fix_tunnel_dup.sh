#!/bin/bash
set -u
F="$HOME/bin/tunnel.sh"
cp -a "$F" "$F.bak-dup"
python3 - "$F" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = '''alive(){ [ -f "$PIDF" ] && p=$(cat "$PIDF" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }'''
new = '''alive(){
  # pidfile bisa basi & race start bisa melahirkan 2 proses; deteksi dari proses nyata
  local pids; pids=$(pgrep -f "cloudflared tunnel .*run --token-file" 2>/dev/null | tr '\\n' ' ')
  if [ -n "$pids" ]; then
    local first; first=${pids%% *}
    [ "$pids" = "$first " ] || echo "PERINGATAN: $pids" >&2
    echo "$first" > "$PIDF"; return 0
  fi
  rm -f "$PIDF"; return 1
}'''
assert old in s
s = s.replace(old, new)
s = s.replace('''  stop) alive && kill "$(cat "$PIDF")" 2>/dev/null; rm -f "$PIDF"; echo dihentikan ;;''',
              '''  stop) for p in $(pgrep -f "cloudflared tunnel .*run --token-file" 2>/dev/null); do kill "$p" 2>/dev/null; done; rm -f "$PIDF"; echo dihentikan ;;''')
open(p, 'w').write(s)
print('tunnel.sh dipatch')
PY
bash -n "$F" && echo "sintaks OK"
echo "== stop semua cloudflared di HP =="
for p in $(pgrep -f "cloudflared tunnel .*run"); do kill "$p" 2>/dev/null; done
sleep 3
pgrep -fa "cloudflared tunnel" | cut -c1-80 || echo "bersih"
echo "== start satu instance =="
bash "$F" start
sleep 4
echo "jumlah proses: $(pgrep -fc 'cloudflared tunnel')"
ps -eo pid,etime,args | grep -a "[c]loudflared tunnel" | cut -c1-110
echo "-- koneksi edge:"; ss -tnp 2>/dev/null | grep -ac cloudflared || echo 0