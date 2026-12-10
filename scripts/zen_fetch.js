// Di dalam proot: uji chat opencode-zen lewat fetch biasa (tanpa wreq) dengan beberapa model.
const fs = require('fs');
const init = require('/opt/9router/app/node_modules/sql.js');
init().then(async SQL => {
  const db = new SQL.Database(fs.readFileSync('/root/.9router/db/data.sqlite'));
  const rows = db.exec("select data from providerConnections where provider='opencode-zen'")[0].values;
  const key = JSON.parse(rows[0][0]).apiKey;
  const models = ['big-pickle', 'glm-5.3-flash', 'mimo-v2.6-flash-free', 'deepseek-v4.1-flash-free'];
  for (const m of models) {
    try {
      const r = await fetch('https://opencode.ai/zen/v1/chat/completions', {
        method: 'POST',
        headers: {Authorization: 'Bearer ' + key, 'Content-Type': 'application/json'},
        body: JSON.stringify({model: m, messages: [{role: 'user', content: 'hi'}], max_tokens: 1})
      });
      const t = await r.text();
      const ok = t.includes('"choices"') ? 'JAWAB' : t.slice(0, 120).replace(/\s+/g, ' ');
      console.log(`${m}: ${r.status} ${ok}`);
    } catch (e) { console.log(`${m}: ERR ${e.message}`); }
  }
}).catch(e => console.log('ERR', e.message));