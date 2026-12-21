#!/bin/bash
# Kurangi beban latar bot: probe katalog 6 jam (bisa diatur), cek kecepatan 10 menit.
F="$HOME/bot/src/index.js"
python3 - "$F" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
changed = []
old_bucket = "const bucket = Math.floor(Date.now() / (60 * 60_000)) * 60 * 60_000;"
new_bucket = ("const PROBE_HOURS = Math.max(1, Number(process.env.CATALOG_PROBE_HOURS || 6));\n"
              "  const bucket = Math.floor(Date.now() / (PROBE_HOURS * 60 * 60_000)) * (PROBE_HOURS * 60 * 60_000);")
if old_bucket in s:
    s = s.replace(old_bucket, new_bucket, 1); changed.append('probe=6j')
old_speed = "const speedCheckTimer = setInterval(maybeSpeedCheck, 120_000);"
new_speed = "const speedCheckTimer = setInterval(maybeSpeedCheck, Math.max(120_000, Number(process.env.SPEED_CHECK_MS || 600_000)));"
if old_speed in s:
    s = s.replace(old_speed, new_speed, 1); changed.append('speed=10m')
if changed:
    open(p, 'w', encoding='utf-8').write(s)
print('diubah:', ','.join(changed) or 'tidak ada (sudah)')
PY
node --check "$F" && echo "sintaks OK"
PAT=$(printf 'node src/index.%s' js)
for p in $(pgrep -f "$PAT"); do kill "$p" 2>/dev/null; done
sleep 2
bash "$HOME/bin/start.sh" 2>&1 | tail -1
sleep 6
echo "3000=$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/)"