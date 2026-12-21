#!/bin/bash
set -Eeuo pipefail
cd "$HOME"
echo "== unduh sumber bot dari VPS =="
curl -fsS -m 120 -o "$HOME/bot-src.tgz" "https://dl.dnstoreid.app/migrate/bot-src.tgz"
echo "size=$(wc -c < "$HOME/bot-src.tgz")"
echo "== backup kode lama =="
STAMP=$(date +%Y%m%d-%H%M%S)
mkdir -p "$HOME/backups"
tar czf "$HOME/backups/bot-code-$STAMP.tgz" -C "$HOME/bot" src public package.json 2>/dev/null || true
ls -la "$HOME/backups/bot-code-$STAMP.tgz" | awk '{print $5, $9}'
echo "== ekstrak (data/.env tidak disentuh) =="
tar xzf "$HOME/bot-src.tgz" -C "$HOME/bot"
echo "== cek ukuran sesudah =="
wc -c "$HOME/bot/src/webapp.js" "$HOME/bot/src/hardening.js" "$HOME/bot/public/index.html"
echo "== sintaks =="
cd "$HOME/bot"
for f in src/webapp.js src/hardening.js src/bot.js src/index.js; do node --check "$f" >/dev/null && echo "ok $f"; done
echo "== header CSP (frame-ancestors) =="
grep -n "frame-ancestors\|X-Frame-Options" src/hardening.js