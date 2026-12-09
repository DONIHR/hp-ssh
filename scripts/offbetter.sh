#!/bin/bash
# Di dalam proot: nonaktifkan better-sqlite3 native (segfault) -> paksa sql.js (WASM).
RT=/root/.9router/runtime/node_modules
AP=/opt/9router/app/node_modules
for d in "$RT/better-sqlite3" "$AP/better-sqlite3"; do
  if [ -e "$d" ] && [ ! -e "$d.disabled" ]; then mv "$d" "$d.disabled" && echo "nonaktif: $d"; fi
done
ls -d "$RT"/better-sqlite3* "$AP"/better-sqlite3* 2>/dev/null | sed 's/^/  ada: /'
echo "wasm sql.js: $(ls -l $AP/sql.js/dist/sql-wasm.wasm 2>/dev/null | awk '{print $5" byte"}')"
echo SELESAI