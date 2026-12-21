#!/bin/bash
set -euo pipefail
cd /root/.openclaw/workspace/dns-apikey-bot
echo "== versi sumber VPS =="
git log --oneline -1 2>/dev/null || true
wc -c src/webapp.js src/hardening.js public/index.html | tail -4
echo "== paket kode (tanpa node_modules/data/.env) =="
rm -f /var/www/dl/migrate/bot-src.tgz
tar czf /var/www/dl/migrate/bot-src.tgz \
  --exclude=node_modules --exclude=data --exclude=.env --exclude=.git \
  --exclude=*.log src public package.json package-lock.json 2>/dev/null || true
ls -la /var/www/dl/migrate/bot-src.tgz | awk '{print $5, $9}'
sha256sum /var/www/dl/migrate/bot-src.tgz | cut -c1-16
echo "== state.db VPS vs HP (untuk putuskan re-sync) =="
sqlite3 /root/.hermes/state.db "select (select count(*) from sessions), (select count(*) from messages), (select max(last_activity_at) from sessions);" 2>/dev/null
echo "== 9router VPS usage rows =="
sqlite3 /root/.9router/db/data.sqlite "select count(*), max(timestamp) from usageHistory;" 2>/dev/null