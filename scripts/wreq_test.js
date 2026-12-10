// Di dalam proot: uji binding wreq (android-arm64 vs linux-arm64-gnu) + 1 request nyata.
const P = '/root/.9router/runtime/node_modules/@wreq-js/';
function tryLoad(p) {
  try { const b = require(p); console.log('muat', p, '-> OK', typeof b.request); return b; }
  catch (e) { console.log('muat', p, '-> GAGAL:', e.message.split('\n')[0].slice(0, 120)); return null; }
}
const android = tryLoad(P + 'binding-android-arm64');
const gnu = tryLoad(P + 'binding-linux-arm64-gnu.disabled');
(async () => {
  for (const [label, b] of [['android', android], ['gnu', gnu]]) {
    if (!b) continue;
    try {
      const id = await b.request({url: 'https://opencode.ai/zen/v1/models', method: 'GET', headers: {}, timeoutMs: 20000});
      const chunks = [];
      const body = await b.readBodyAll(id);
      const txt = Buffer.from(body || []).toString().slice(0, 100);
      console.log(`[${label}] request OK:`, txt.replace(/\s+/g, ' '));
    } catch (e) {
      console.log(`[${label}] request GAGAL:`, String(e.message).slice(0, 140));
    }
  }
})();