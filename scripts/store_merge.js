// Gabung store.db VPS (src) ke store.db HP (main): tambah baris yang belum ada.
const fs = require('fs');
const { DatabaseSync } = require('node:sqlite');

const hpPath = process.env.HOME + '/bot/data/store.db';
const srcPath = process.env.HOME + '/store-sync3.db';
if (!fs.existsSync(srcPath)) { console.error('file sumber tidak ada'); process.exit(1); }

const db = new DatabaseSync(hpPath);
db.exec('PRAGMA busy_timeout=20000');
db.exec(`ATTACH DATABASE '${srcPath}' AS src`);

const mainTables = db.prepare("select name from main.sqlite_master where type='table' and name not like 'sqlite_%'").all().map(r => r.name);
const srcTables = new Set(db.prepare("select name from src.sqlite_master where type='table'").all().map(r => r.name));
const report = [];

db.exec('BEGIN');
for (const t of mainTables) {
  if (!srcTables.has(t)) { report.push([t, 'src-tidak-ada', 0]); continue; }
  const mainCols = db.prepare(`pragma main.table_info(${t})`).all().map(c => c.name);
  const srcCols = new Set(db.prepare(`pragma src.table_info(${t})`).all().map(c => c.name));
  const cols = mainCols.filter(c => srcCols.has(c));
  if (!cols.length) { report.push([t, 'tanpa-kolom-sama', 0]); continue; }
  const before = db.prepare(`select count(*) c from main.${t}`).get().c;
  try {
    db.exec(`INSERT OR IGNORE INTO main.${t} (${cols.join(',')}) SELECT ${cols.join(',')} FROM src.${t}`);
    const after = db.prepare(`select count(*) c from main.${t}`).get().c;
    if (after !== before) report.push([t, 'ditambah', after - before]);
  } catch (e) {
    report.push([t, 'GAGAL: ' + e.message.slice(0, 60), 0]);
  }
}
db.exec('COMMIT');
db.exec('DETACH DATABASE src');

console.log('tabel diproses:', mainTables.length);
for (const [t, s, n] of report) console.log(' ', t.padEnd(22), s, n || '');
for (const t of ['users', 'requests', 'api_logs', 'payment_events', 'invoices']) {
  try {
    const r = db.prepare(`select count(*) c from ${t}`).get();
    console.log('TOTAL', t, r.c);
  } catch {}
}