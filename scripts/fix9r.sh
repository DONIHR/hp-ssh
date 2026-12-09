#!/bin/bash
# Jalankan DI DALAM proot Ubuntu: pasang driver SQLite untuk 9router.
export PATH=/opt/node/bin:$PATH
echo "== node =="; node -v
echo "== sql.js wasm =="; ls -la /root/.9router/runtime/node_modules/sql.js/dist/sql-wasm.wasm 2>/dev/null || echo "sql-wasm.wasm TIDAK ADA"
echo "== pasang better-sqlite3 (arm64) =="
cd /root/.9router/runtime || exit 1
npm i better-sqlite3 --no-audit --no-fund --loglevel=error 2>&1 | tail -3
echo "== uji muat =="
node -e "const D=require('better-sqlite3'); const d=new D(':memory:'); d.exec('create table t(a)'); console.log('better-sqlite3 OK di proot');" 2>&1 | tail -2
echo "== isi runtime =="; ls node_modules | tr '\n' ' '; echo
echo SELESAI