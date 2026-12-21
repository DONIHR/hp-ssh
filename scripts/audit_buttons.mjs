// Audit tombol bot: inline web_app, callback_data, reply keyboard, dan URL-nya.
import fs from 'node:fs';
import path from 'node:path';

const dir = process.env.HOME + '/bot/src';
const files = fs.readdirSync(dir).filter(f => f.endsWith('.js'));
const src = Object.fromEntries(files.map(f => [f, fs.readFileSync(path.join(dir, f), 'utf8')]));

const env = Object.fromEntries(fs.readFileSync(process.env.HOME + '/bot/.env', 'utf8')
  .split('\n').filter(l => l.includes('=') && !l.trim().startsWith('#'))
  .map(l => { const i = l.indexOf('='); return [l.slice(0, i).trim(), l.slice(i + 1).trim()]; }));
const BASE = (env.WEBAPP_URL || '').replace(/\/$/, '');

const out = { web: [], cb: [], actions: [], keyboards: [], labels: {} };

for (const [f, s] of Object.entries(src)) {
  // web('view','label'[,'section'])
  for (const m of s.matchAll(/web\(\s*'([^']*)'\s*(?:,\s*'([^']*)')?\s*(?:,\s*'([^']*)')?\s*\)/g)) {
    const [, view, label, section] = m;
    const u = new URL(BASE + '/');
    u.searchParams.set('view', view);
    if (section) u.searchParams.set('section', section);
    out.web.push({ file: f, label: label || '(tanpa label)', view, section: section || '', url: u.toString() });
  }
  // cb('label','data')
  for (const m of s.matchAll(/cb\(\s*'([^']*)'\s*,\s*'([^']*)'\s*\)/g)) out.cb.push({ file: f, label: m[1], data: m[2] });
  for (const m of s.matchAll(/cb\(\s*'([^']*)'\s*,\s*`([^`]*)`/g)) out.cb.push({ file: f, label: m[1], data: m[2].replace(/\$\{[^}]*\}/g, '<var>') });
  // bot.action handlers
  for (const m of s.matchAll(/\.action\(\s*(\/[^/]+\/[a-z]*|'[^']*')/g)) out.actions.push(m[1].slice(0, 60));
  // keyboard rows literal
  for (const m of s.matchAll(/keyboard:\s*(\[\[[^;]*?\]\])/gs)) out.keyboards.push(m[1].replace(/\s+/g, ' ').slice(0, 300));
}
// label map (reply keyboard teks -> route)
const mapMatch = src['bot.js'].match(/const labels = (\{[^}]*\})/);
if (mapMatch) { try { out.labels = eval('(' + mapMatch[1] + ')'); } catch {} }

const uniq = a => [...new Set(a)];
console.log('== WEBS', out.web.length);
const views = {};
for (const w of out.web) (views[w.view + (w.section ? '/' + w.section : '')] ||= []).push(w.label);
for (const [k, v] of Object.entries(views)) console.log('  view=' + k, '->', uniq(v).join(' | '), '=>', BASE + '/?view=' + k.split('/')[0] + (k.includes('/') ? '&section=' + k.split('/')[1] : ''));
console.log('== KEYBOARD', out.keyboards.length);
for (const k of uniq(out.keyboards)) console.log('  ', k);
console.log('== LABEL MAP', Object.keys(out.labels).length, JSON.stringify(out.labels));
console.log('== CALLBACK DATA', out.cb.length);
const cbp = uniq(out.cb.map(c => c.data.split(':')[0]));
console.log('  prefix:', cbp.join(', '));
console.log('== ACTIONS', out.actions.length);
console.log('  ', uniq(out.actions).join('  '));

// uji HTTP tiap view
const codes = {};
for (const v of Object.keys(views)) {
  const [view, section] = v.split('/');
  const u = new URL(BASE + '/'); u.searchParams.set('view', view); if (section) u.searchParams.set('section', section);
  try { const r = await fetch(u, { redirect: 'manual' }); codes[v] = r.status; } catch (e) { codes[v] = 'ERR ' + e.message; }
}
console.log('== HTTP uji view:', JSON.stringify(codes, null, 0));