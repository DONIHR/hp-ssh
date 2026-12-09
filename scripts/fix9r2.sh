#!/bin/bash
# Jalankan DI DALAM proot Ubuntu: betulkan path driver SQLite 9router.
export PATH=/opt/node/bin:$PATH
APP=/opt/9router/app
RT=/root/.9router/runtime/node_modules
mkdir -p "$APP/node_modules"
# 1) sql.js harus terlihat dari sisi app (wasm dicari di sini)
if [ ! -e "$APP/node_modules/sql.js" ]; then
  ln -s "$RT/sql.js" "$APP/node_modules/sql.js" && echo "symlink sql.js -> runtime: ok"
else
  echo "sql.js sudah ada di app"
fi
ls -l "$APP/node_modules/sql.js/dist/sql-wasm.wasm" 2>/dev/null && echo "wasm terlihat" || echo "wasm TIDAK terlihat"
# 2) better-sqlite3 nyata (bukan symlink, butuh resolusi binding)
if [ ! -e "$APP/node_modules/better-sqlite3" ]; then
  cp -r "$RT/better-sqlite3" "$APP/node_modules/" && echo "copy better-sqlite3: ok"
else
  echo "better-sqlite3 sudah ada di app"
fi
# 3) uji resolusi dari sisi app
cd "$APP"
NODE_PATH="$RT:$APP/node_modules" node -e "require('better-sqlite3'); console.log('resolve better-sqlite3 dari app: OK');"
NODE_PATH="$RT:$APP/node_modules" node -e "const p=require.resolve('sql.js/dist/sql-wasm.wasm'); console.log('resolve wasm: OK', p);" 2>&1 | tail -1
echo SELESAI