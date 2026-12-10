// Di dalam proot: daftar koneksi provider 9router + status aktif.
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
const DB = '/root/.9router/db/data.sqlite';
init().then(SQL => {
  const db = new SQL.Database(fs.readFileSync(DB));
  const q = s => { const r = db.exec(s); return r.length ? r[0].values : []; };
  const rows = q(`select provider, name, email, isActive, authType, priority,
                         substr(coalesce(json_extract(data,'$.status'),''),1,24) as st,
                         substr(coalesce(json_extract(data,'$.error'),''),1,60) as err
                  from providerConnections order by provider, priority`);
  console.log('provider | nama | email | aktif | authType | prio | status | error');
  for (const r of rows) console.log(r.map(x => x === null ? '-' : String(x)).join(' | '));
  console.log('\ntotal koneksi:', rows.length);
  // ringkas per provider
  const agg = {};
  for (const r of rows) { const p = r[0]; agg[p] = agg[p] || {n: 0, aktif: 0}; agg[p].n++; if (r[3]) agg[p].aktif++; }
  console.log('\nringkas:', Object.entries(agg).map(([k, v]) => `${k}=${v.aktif}/${v.n}`).join('  '));
}).catch(e => console.log('ERR', e.message));