import { connect } from 'cloudflare:sockets';

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.headers.get('Upgrade') !== 'websocket') {
      return new Response('websocket only', { status: 426 });
    }
    if (url.pathname === '/health') return new Response('ok');
    const host = url.searchParams.get('host');
    const port = Number(url.searchParams.get('port') || '22');
    if (!host || !/^[a-z0-9.-]+$/i.test(host)) return new Response('bad host', { status: 400 });
    if (url.searchParams.get('k') !== env.KEY) return new Response('forbidden', { status: 403 });
    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    server.accept();
    let sock;
    try {
      sock = connect({ hostname: host, port });
    } catch (e) {
      try { server.close(1011, 'connect failed'); } catch {}
      return new Response(null, { status: 101, webSocket: client });
    }
    const writer = sock.writable.getWriter();
    const reader = sock.readable.getReader();
    (async () => {
      try {
        while (true) {
          const { value, done } = await reader.read();
          if (done) break;
          if (value) server.send(value);
        }
      } catch (e) {}
      try { server.close(1000, 'eof'); } catch {}
    })();
    server.addEventListener('message', async (ev) => {
      try {
        const buf = typeof ev.data === 'string' ? new TextEncoder().encode(ev.data) : new Uint8Array(ev.data);
        await writer.write(buf);
      } catch (e) {}
    });
    server.addEventListener('close', () => {
      try { writer.close(); } catch {}
      try { sock.close(); } catch {}
    });
    return new Response(null, { status: 101, webSocket: client });
  },
};
