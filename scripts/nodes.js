// Di dalam proot: skema providerNodes + contoh baris (nilai disamarkan) untuk menilai
// apakah bisa menambah provider "OpenAI-compatible" yang menembus langsung ke opencode.ai/zen.
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
init().then(SQL => {
  const db = new SQL.Database(fs.readFileSync('/root/.9router/db/data.sqlite'));
  const q = s => { const r = db.exec(s); return r.length ? r[0] : {columns: [], values: []}; };
  console.log('== kolom providerNodes ==', q("select name from pragma_table_info('providerNodes')").values.flat().join(', '));
  const rows = q("select * from providerNodes limit 4");
  if (!rows.values.length) { console.log('(tidak ada baris providerNodes)'); return; }
  for (const v of rows.values) {
    const o = {};
    rows.columns.forEach((c, i) => {
      let x = v[i];
      if (typeof x === 'string' && x.length > 80) x = x.slice(0, 80) + `…(${x.length})`;
      o[c] = x;
    });
    console.log(JSON.stringify(o));
  }
  console.log('\njumlah baris providerNodes:', q('select count(*) c from providerNodes').values[0][0]);
}).catch(e => console.log('ERR', e.message));