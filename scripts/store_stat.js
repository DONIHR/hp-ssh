const { DatabaseSync } = require('node:sqlite');
const db = new DatabaseSync(process.env.HOME + '/bot/data/store.db', { readOnly: true });
const q = "select name from sqlite_master where type='table' and name not like 'sqlite_%'";
const tabs = db.prepare(q).all().map(r => r.name);
console.log('tabel:', tabs.length);
let tot = 0;
for (const t of tabs) { try { tot += db.prepare(`select count(*) c from "${t}"`).get().c; } catch (e) {} }
console.log('total baris:', tot);
for (const t of ['users','api_keys','requests','api_logs','ledger','entitlements','invoices','payment_events','model_catalog','settings','webapp_sessions','telegram_outbox','response_cache']) {
  try { console.log(' ', t.padEnd(16), db.prepare(`select count(*) c from "${t}"`).get().c); } catch (e) {}
}
const ic = db.prepare('pragma integrity_check').get();
console.log('integrity:', Object.values(ic)[0]);
try { console.log('katalog published:', db.prepare("select count(*) c from model_catalog where approved_by is not null").get().c); } catch (e) {}
try { console.log('last request:', db.prepare('select max(created_at) m from requests').get().m); } catch (e) {}