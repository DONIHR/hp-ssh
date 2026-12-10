// Di dalam proot: baca statistik DB 9router pakai sql.js (WASM).
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
const DB = '/root/.9router/db/data.sqlite';
init().then(SQL => {
  const st = fs.statSync(DB);
  console.log('db:', st.size, 'byte, mtime', new Date(st.mtime).toISOString());
  const db = new SQL.Database(fs.readFileSync(DB));
  const q = s => { const r = db.exec(s); return r.length ? r[0].values : []; };
  const tabs = q("select name from sqlite_master where type='table'").map(r => r[0]);
  console.log('tabel:', tabs.length, '|', tabs.join(' '));
  for (const t of ['usageHistory', 'usageDaily', 'requestDetails']) {
    if (!tabs.includes(t)) { console.log(t, ': TIDAK ADA'); continue; }
    const n = q(`select count(*) from ${t}`)[0][0];
    const cols = q(`select name from pragma_table_info('${t}')`).map(r => r[0]);
    let last = '';
    for (const c of ['timestamp', 'createdAt', 'created_at', 'date', 'ts', 'time']) {
      if (cols.includes(c)) { const v = q(`select ${c} from ${t} order by ${c} desc limit 1`); last = ` | terakhir ${c}=${v[0] ? v[0][0] : '-'}`; break; }
    }
    console.log(t, ':', n, 'baris', last);
  }
}).catch(e => console.log('ERR', e.message));