#!/bin/bash
set -u
cd "$HOME/bot" || exit 1
TOK=$(grep -m1 '^BOT_TOKEN=' .env | cut -d= -f2-)
MSG='📢 <b>Koreksi pemberitahuan domain</b>

• <b>WebApp / bot:</b> <a href="https://dnstoreid.com">https://dnstoreid.com</a>
• <b>API base URL:</b> <code>https://api.dnstoreid.tech/v1</code>

Mohon maaf, pesan sebelumnya menyebut domain .tech sebagai alamat utama. Yang benar: domain utama <b>dnstoreid.com</b>, dan <b>dnstoreid.tech hanya untuk API base URL</b>. Silakan perbarui bookmark/aplikasi Anda.'
for chat in @g_dnstoreid @dnstoreid_channel; do
  R=$(curl -s -m 25 -X POST "https://api.telegram.org/bot$TOK/sendMessage" \
      --data-urlencode "chat_id=$chat" --data-urlencode "text=$MSG" \
      -d parse_mode=HTML -d disable_web_page_preview=true)
  echo "$chat -> $(echo "$R" | python3 -c 'import sys,json;d=json.load(sys.stdin);print("ok" if d.get("ok") else d.get("description"))' 2>/dev/null)"
done