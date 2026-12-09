const initSqlJs = require('/root/.9router/runtime/node_modules/sql.js');
const fs = require('fs');
initSqlJs().then((SQL) => {
  const db = new SQL.Database(fs.readFileSync('/root/.9router/db/data.sqlite'));
  const t = db.exec("select name from sqlite_master where type='table' and name not like 'sqlite_%' order by name")[0].values.map((r) => r[0]);
  const o = {}; let tot = 0;
  for (const x of t) { const r = db.exec('select count(*) from "' + x + '"'); const c = (r && r[0].values[0][0]) || 0; o[x] = c; tot += c; }
  console.log(JSON.stringify({ tables: t.length, rows: tot, counts: o }));
});
