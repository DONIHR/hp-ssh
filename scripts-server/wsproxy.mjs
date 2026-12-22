// SSH ProxyCommand bridge: stdin/stdout <-> Cloudflare Worker websocket -> TCP
// usage: node wsproxy.mjs <host> <port>
import fs from 'node:fs';

const key = fs.readFileSync('/root/.hermes/secrets/tcpjump-worker.key', 'utf8').trim();
const [host, port] = process.argv.slice(2);
const url = `wss://tcpjump.donihariramadhan.workers.dev/?host=${encodeURIComponent(host)}&port=${port}&k=${key}`;

const ws = new WebSocket(url);
ws.binaryType = 'arraybuffer';
let open = false;
const queue = [];

function send(buf) {
  if (open) ws.send(buf);
  else queue.push(buf);
}

process.stdin.on('data', (d) => send(new Uint8Array(d)));
process.stdin.on('end', () => { try { ws.close(); } catch {} });
process.stdin.resume();

ws.addEventListener('open', () => {
  open = true;
  for (const b of queue.splice(0)) ws.send(b);
});
ws.addEventListener('message', (ev) => {
  const buf = Buffer.from(ev.data);
  process.stdout.write(buf);
});
ws.addEventListener('close', () => process.exit(0));
ws.addEventListener('error', () => process.exit(1));
