// Di dalam proot: periksa isi data koneksi opencode (nama field saja, nilai disamarkan).
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
init().then(SQL => {
  const db = new SQL.Database(fs.readFileSync('/root/.9router/db/data.sqlite'));
  const r = db.exec(`select provider, name, isActive, authType, data from providerConnections
                     where provider like 'opencode%' or provider like '%zen%'`)[0];
  if (!r) { console.log('tidak ada koneksi opencode'); return; }
  for (const row of r.values) {
    const [prov, name, act, auth, data] = row;
    let obj = {};
    try { obj = JSON.parse(data || '{}'); } catch (e) { obj = { PARSE_ERROR: e.message }; }
    const shape = Object.entries(obj).map(([k, v]) => {
      if (v === null || v === undefined || v === '') return k + '=kosong';
      if (typeof v === 'string') return k + `=str(${v.length})`;
      if (typeof v === 'object') return k + `=obj{${Object.keys(v).join(',')}}`;
      return k + '=' + v;
    });
    console.log(`${prov} | ${name} | aktif=${act} | auth=${auth}`);
    console.log('   data:', shape.join('  '));
  }
}).catch(e => console.log('ERR', e.message));