// Di dalam proot (9router MATI): kurangi beban — nonaktifkan provider mati/berat.
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
const OFF = (process.env.OFF_PROVIDERS || 'kilocode,gemini-cli,gemini').split(',').map(s => s.trim()).filter(Boolean);
init().then(SQL => {
  const P = '/root/.9router/db/data.sqlite';
  const db = new SQL.Database(fs.readFileSync(P));
  for (const prov of OFF) {
    const r = db.exec(`select count(*), sum(isActive) from providerConnections where provider='${prov}'`)[0];
    if (!r) { console.log(`${prov}: tidak ada`); continue; }
    db.run("update providerConnections set isActive=0 where provider=?", [prov]);
    console.log(`${prov}: ${r.values[0][0]} koneksi, aktif sebelum=${r.values[0][1]} -> 0`);
  }
  fs.writeFileSync(P, Buffer.from(db.export()));
  const agg = db.exec("select provider, sum(isActive), count(*) from providerConnections group by provider having sum(isActive) > 0")[0].values;
  console.log('\nmasih aktif:', agg.map(v => `${v[0]}=${v[1]}/${v[2]}`).join('  '));
  console.log('DB tersimpan');
}).catch(e => console.log('ERR', e.message));