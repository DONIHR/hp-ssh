#!/bin/bash
set -u
cd "$HOME/bot" || exit 1
TOK=$(grep -m1 '^BOT_TOKEN=' .env | cut -d= -f2-)
MSG='📢 <b>Pemberitahuan: Base URL baru</b>

WebApp & API sekarang di <b>https://dnstoreid.tech</b>
(base URL API: <code>https://dnstoreid.tech/v1</code>)

Domain lama <code>*.dnstoreid.app</code> dialihkan ke domain baru. Silakan perbarui bookmark/aplikasi Anda.'
for chat in @g_dnstoreid @dnstoreid_channel; do
  R=$(curl -s -m 25 -X POST "https://api.telegram.org/bot$TOK/sendMessage" \
      --data-urlencode "chat_id=$chat" --data-urlencode "text=$MSG" \
      -d parse_mode=HTML -d disable_web_page_preview=true)
  echo "$chat -> $(echo "$R" | python3 -c 'import sys,json;d=json.load(sys.stdin);print("ok" if d.get("ok") else d.get("description"))' 2>/dev/null || echo "$R" | head -c 80)"
done