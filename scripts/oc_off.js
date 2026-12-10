// Di dalam proot (saat 9router MATI): nonaktifkan opencode-zen & opencode-go.
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
init().then(SQL => {
  const P = '/root/.9router/db/data.sqlite';
  const db = new SQL.Database(fs.readFileSync(P));
  for (const prov of ['opencode-zen', 'opencode-go']) {
    db.run("update providerConnections set isActive = 0 where provider = ?", [prov]);
    const r = db.exec(`select isActive from providerConnections where provider='${prov}'`)[0];
    console.log(prov, '-> isActive =', r ? r.values[0][0] : '-');
  }
  fs.writeFileSync(P, Buffer.from(db.export()));
  console.log('DB tersimpan');
}).catch(e => console.log('ERR', e.message));