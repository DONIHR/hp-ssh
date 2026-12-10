// Di dalam proot: uji langsung endpoint opencode (go & zen) memakai apiKey dari DB.
// Nilai key tidak dicetak.
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
const ids = fs.readFileSync('/root/oc_models.txt', 'utf8').split('\n').filter(x => x.trim());
init().then(async SQL => {
  const db = new SQL.Database(fs.readFileSync('/root/.9router/db/data.sqlite'));
  const rows = db.exec("select provider, data from providerConnections where provider in ('opencode-go','opencode-zen')")[0].values;
  for (const [prov, data] of rows) {
    const key = JSON.parse(data).apiKey;
    const base = prov === 'opencode-go' ? 'https://opencode.ai/inference/go' : 'https://opencode.ai/zen';
    console.log(`\n=== ${prov} (key ${key ? key.length + ' char' : 'KOSONG'}) ===`);
    for (const p of ['/v1/models', '/models']) {
      try {
        const r = await fetch(base + p, {headers: {Authorization: 'Bearer ' + key}});
        const t = await r.text();
        console.log(`GET ${base + p} -> ${r.status} ${t.slice(0, 120).replace(/\s+/g, ' ')}`);
        if (r.ok) break;
      } catch (e) { console.log(`GET ${base + p} -> ERR ${e.message}`); }
    }
    const model = ids.find(i => i.startsWith('oc/'));
    const id = model ? model.replace(/^oc\//, '') : 'grok-4.5';
    try {
      const r = await fetch(base + (prov === 'opencode-go' ? '/openai/v1/chat/completions' : '/v1/chat/completions'), {
        method: 'POST', headers: {Authorization: 'Bearer ' + key, 'Content-Type': 'application/json'},
        body: JSON.stringify({model: id, messages: [{role: 'user', content: 'hi'}], max_tokens: 1})
      });
      const t = await r.text();
      console.log(`POST chat (${id}) -> ${r.status} ${t.slice(0, 200).replace(/\s+/g, ' ')}`);
    } catch (e) { console.log(`POST chat -> ERR ${e.message}`); }
  }
}).catch(e => console.log('ERR', e.message));