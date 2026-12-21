#!/bin/bash
set -u
# Hapus tombol menu kiri web_app ("🔥 Toko DNS") -> menu commands biasa.
# Set untuk default + chat admin + semua grup/channel yang bisa diubah.
TOK=$(grep -m1 "^BOT_TOKEN=" "$HOME/bot/.env" | cut -d= -f2-)
ADM=$(grep -m1 "^ADMIN_IDS=" "$HOME/bot/.env" | cut -d= -f2- | cut -d, -f1)
API="https://api.telegram.org/bot$TOK"

echo "== set default =="
curl -s -m 20 -X POST "$API/setChatMenuButton" -H "Content-Type: application/json" \
  -d '{"menu_button":{"type":"commands"}}' | head -c 120; echo

for CH in "$ADM" -1005767542623 -1004434161434; do
  [ -z "$CH" ] && continue
  echo -n "== chat $CH : "
  curl -s -m 20 -X POST "$API/setChatMenuButton" -H "Content-Type: application/json" \
    -d "{\"chat_id\":$CH,\"menu_button\":{\"type\":\"commands\"}}" | head -c 140; echo
done

echo "== readback =="
echo -n "default : "; curl -s -m 15 "$API/getChatMenuButton" | head -c 200; echo
echo -n "admin   : "; curl -s -m 15 "$API/getChatMenuButton?chat_id=$ADM" | head -c 200; echo

# script brand di repo VPS: jangan set web_app lagi
for F in "$HOME/bot/scripts/telegram-brand.mjs" "/root/.openclaw/workspace/dns-apikey-bot/scripts/telegram-brand.mjs"; do
  [ -f "$F" ] || continue
  cp -a "$F" "$F.bak-menu"
  python3 - "$F" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
s = re.sub(r"await call\('setChatMenuButton'.*?\n", "await call('setChatMenuButton',{menu_button:{type:'commands'}}); // tombol menu kiri web_app dihapus\n", s)
open(p, 'w').write(s)
print('patched', p)
PY
done