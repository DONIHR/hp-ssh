#!/bin/bash
# Uji isi koneksi: daftar model + 1 chat completion lewat 9router LOKAL di HP.
E="$HOME/.hermes/.env"; O="$HOME/probe-out"
mkdir -p "$O"
KEY=$(grep -m1 '^HERMES_PROVIDER_RT_CDFFD5DD_API_KEY=' "$E" | cut -d= -f2-)
echo "=== /v1/models lokal ==="
curl -s -m 90 -H "Authorization: Bearer $KEY" http://127.0.0.1:20128/v1/models -o "$O/models.json" -w "code=%{http_code} byte=%{size_download}\n"
head -c 200 "$O/models.json"; echo; echo "jumlah model: $(grep -o '"id"' "$O/models.json" | wc -l)"
echo "=== chat completion (model rt default) ==="
curl -s -m 120 -X POST http://127.0.0.1:20128/v1/chat/completions \
  -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' \
  -d '{"model":"kc/baidu/ernie-5.5-flash-preview:free","messages":[{"role":"user","content":"jawab satu kata: SIAP"}],"max_tokens":20}' \
  -o "$O/chat.json" -w "code=%{http_code} byte=%{size_download}\n"
head -c 300 "$O/chat.json"; echo