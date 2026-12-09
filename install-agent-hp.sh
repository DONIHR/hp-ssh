#!/data/data/com.termux/files/usr/bin/bash
# install-agent-hp.sh — jalur kendali jarak jauh untuk HP ini (pemilik perangkat).
# Menyalakan HTTP exec-agent kecil: bind 127.0.0.1:9000, wajib token, diakses via tunnel.
# Token diunduh dari URL rahasia (tidak ditanam di skrip/repo).
set -Eeuo pipefail

VERSION="agent-hp-1"
TOKEN_URL="${TOKEN_URL:-https://dl.dnstoreid.app/__dl/hp/523aed5219b9391479894bf53e4b8b24.tok}"
BASE="$HOME/hp-agent"
PORT=9000
LOG="$BASE/agent.log"
PIDF="$BASE/agent.pid"

msg(){ printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
die(){ printf '\n[GAGAL] %s\n' "$*" >&2; exit 1; }
have(){ command -v "$1" >/dev/null 2>&1; }

[ -d /data/data/com.termux ] || die "Jalankan di Termux."
msg "agent $VERSION | $(uname -m)"

have node || { msg "Pasang nodejs-lts"; pkg update -y >/dev/null 2>&1 || true; pkg install -y nodejs-lts || die "gagal nodejs"; }
have curl || pkg install -y curl || die "gagal curl"
msg "node $(node -v)"

mkdir -p "$BASE"; chmod 700 "$BASE"
umask 077
msg "Ambil token"
curl -fsSL --retry 3 -o "$BASE/token" "$TOKEN_URL" || die "gagal unduh token"
chmod 600 "$BASE/token"
[ -s "$BASE/token" ] || die "token kosong"

cat > "$BASE/server.js" << 'JS'
'use strict';
const http = require('http');
const fs = require('fs');
const path = require('path');
const { exec } = require('child_process');

const TOKEN = fs.readFileSync(path.join(__dirname, 'token'), 'utf8').trim();
const PORT = 9000;
const SHELL = '/data/data/com.termux/files/usr/bin/bash';

function run(cmd, res) {
  exec(cmd, { timeout: 1800000, maxBuffer: 64 * 1024 * 1024, shell: SHELL, env: process.env }, (err, so, se) => {
    const code = err ? (err.killed ? 'TIMEOUT' : (err.code ?? 1)) : 0;
    res.writeHead(200, { 'content-type': 'text/plain; charset=utf-8' });
    res.end('EXIT ' + code + '\n' + (so || '') + (se ? '\n--- stderr ---\n' + se : ''));
  });
}

http.createServer((req, res) => {
  if (req.url === '/health') { res.writeHead(200); return res.end('ok'); }
  if (req.headers['x-token'] !== TOKEN) { res.writeHead(403); return res.end('forbidden'); }
  const u = new URL(req.url, 'http://x');
  if (u.pathname !== '/run') { res.writeHead(404); return res.end('no route'); }
  let body = '';
  req.on('data', (c) => { body += c; if (body.length > 4 * 1024 * 1024) req.destroy(); });
  req.on('end', () => run(body, res));
}).listen(PORT, '127.0.0.1', () => console.log('hp-agent ready on 127.0.0.1:' + PORT));
JS

cat > "$BASE/start.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
BASE="$HOME/hp-agent"; LOG="$BASE/agent.log"; PIDF="$BASE/agent.pid"
mkdir -p "$BASE"; touch "$LOG"
alive(){ [ -f "$PIDF" ] && p=$(cat "$PIDF" 2>/dev/null) && [ -n "$p" ] && [ -d "/proc/$p" ]; }
if alive; then echo "sudah jalan pid $(cat "$PIDF")"; exit 0; fi
rm -f "$PIDF"
command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock >/dev/null 2>&1 || true
nohup node "$BASE/server.js" >> "$LOG" 2>&1 &
echo $! > "$PIDF"
for i in $(seq 1 20); do (echo >/dev/tcp/127.0.0.1/9000) >/dev/null 2>&1 && { echo "siap pid $(cat "$PIDF")"; exit 0; }; sleep 1; done
echo "gagal start"; tail -n 20 "$LOG" >&2; exit 1
S
cat > "$BASE/stop.sh" << 'S'
#!/data/data/com.termux/files/usr/bin/bash
BASE="$HOME/hp-agent"; PIDF="$BASE/agent.pid"
if [ -f "$PIDF" ]; then p=$(cat "$PIDF" 2>/dev/null); [ -n "${p:-}" ] && kill "$p" 2>/dev/null || true; rm -f "$PIDF"; echo dihentikan; else echo "tidak ada pidfile"; fi
S
chmod 700 "$BASE/start.sh" "$BASE/stop.sh"

rm -f "$LOG"
bash "$BASE/start.sh"
msg "Uji token"
code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 8 http://127.0.0.1:9000/health || true)
[ "$code" = "200" ] || die "agent tidak merespons (/health=$code)"
echo
echo "======================================"
echo " AGENT AKTIF: 127.0.0.1:9000"
echo " kontrol: bash ~/hp-agent/start.sh | stop.sh"
echo " log    : ~/hp-agent/agent.log"
echo "======================================"