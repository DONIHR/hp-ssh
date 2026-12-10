// Di dalam proot: aktifkan opencode-zen, bersihkan error/lock; opencode-go dibiarkan nonaktif.
// Jalankan saat 9router MATI.
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
init().then(async SQL => {
  const P = '/root/.9router/db/data.sqlite';
  const db = new SQL.Database(fs.readFileSync(P));
  const rows = db.exec("select id, provider, data from providerConnections where provider like 'opencode%'")[0].values;
  for (const [id, prov, data] of rows) {
    const d = JSON.parse(data);
    const before = {aktif: d.isActive, isActive: undefined};
    if (prov === 'opencode-zen') {
      Object.keys(d).forEach(k => { if (k.startsWith('modelLock_')) delete d[k]; });
      delete d.lastError; delete d.errorCode; delete d.lastErrorAt; delete d.testStatus;
      d.backoffLevel = 0;
      db.run('update providerConnections set isActive = 1, data = ? where id = ?', [JSON.stringify(d), id]);
      console.log(`${prov}: diaktifkan, lock/error dibersihkan`);
    } else {
      db.run('update providerConnections set isActive = 0 where id = ?', [id]);
      console.log(`${prov}: dibiarkan nonaktif (key invalid 401)`);
    }
  }
  fs.writeFileSync(P, Buffer.from(db.export()));
  // daftar model zen yang masih valid
  const [id2, , data2] = rows.find(r => r[1] === 'opencode-zen');
  const key = JSON.parse(data2).apiKey;
  const r = await fetch('https://opencode.ai/zen/v1/models', {headers: {Authorization: 'Bearer ' + key}});
  const j = await r.json();
  const ids = (j.data || []).map(m => m.id);
  fs.writeFileSync('/root/zen_models.txt', ids.join('\n') + '\n');
  console.log(`\nzen: ${ids.length} model valid -> /root/zen_models.txt`);
  console.log(ids.slice(0, 25).join(', '));
}).catch(e => console.log('ERR', e.message));