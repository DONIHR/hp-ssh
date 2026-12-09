#!/bin/bash
# Di dalam proot: bedah crash better-sqlite3 + siapkan fallback sql.js
export PATH=/opt/node/bin:$PATH
DB=/root/.9router/db/data.sqlite
echo "=== 1. better-sqlite3 native buka DB ==="
node -e "const D=require('/opt/9router/app/node_modules/better-sqlite3');const d=new D('$DB',{readonly:true});console.log('QUERY OK',JSON.stringify(d.prepare('select count(*) c from sqlite_master').get()));"
echo "exit=$?"
echo "=== 2. sql.js (wasm) buka DB ==="
node -e "
const init=require('/opt/9router/app/node_modules/sql.js');
init().then(SQL=>{
  const fs=require('fs');
  const db=new SQL.Database(fs.readFileSync('$DB'));
  const r=db.exec('select count(*) as c from sqlite_master');
  console.log('SQL.JS OK', JSON.stringify(r[0].values));
}).catch(e=>console.log('SQL.JS ERR', e.message));
" 2>&1 | tail -3
echo "exit=$?"
echo SELESAI