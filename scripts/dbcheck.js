const { DatabaseSync } = require('node:sqlite');
const db = new DatabaseSync(process.env.HOME + '/bot/data/store.db', { readOnly: true });
const names = db.prepare("select name from sqlite_master where type='table'").all().map(r => r.name);
console.log('tabel:', names.length);
for (const n of names) {
  if (!/user|message|order|request|event|log|topup|balance|transaction|activity/i.test(n)) continue;
  try {
    const cols = db.prepare(`pragma table_info(${n})`).all().map(c => c.name);
    const tcol = ['last_activity_at','updated_at','created_at','ts','timestamp','at'].find(c => cols.includes(c));
    const row = db.prepare(`select count(*) c${tcol ? `, max(${tcol}) mx` : ''} from ${n}`).get();
    console.log(`  ${n}: ${row.c}${tcol ? ' max=' + row.mx : ''}`);
  } catch (e) { console.log('  ' + n + ': err'); }
}