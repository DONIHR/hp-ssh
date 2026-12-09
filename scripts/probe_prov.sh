#!/bin/bash
# Uji koneksi tiap provider dari HP (nilai key tidak ditampilkan).
E="$HOME/.hermes/.env"
get(){ grep -m1 "^$1=" "$E" | cut -d= -f2-; }
probe(){
  local label="$1" url="$2" key="$3"
  local code
  code=$(curl -s -o /tmp/pr.json -w '%{http_code}' -m 60 -H "Authorization: Bearer $key" "$url/models")
  printf '%-10s %-42s code=%s  %s\n' "$label" "$url" "$code" "$(head -c 90 /tmp/pr.json | tr -d '\n')"
}
probe "rt lokal" "http://127.0.0.1:20128/v1" "$(get HERMES_PROVIDER_RT_CDFFD5DD_API_KEY)"
probe "rt publik" "https://rout-hp.dnstoreid.app/v1" "$(get HERMES_PROVIDER_RT_CDFFD5DD_API_KEY)"
probe "ai" "https://api.amanai.sh/v1" "$(get HERMES_PROVIDER_AI_32E83E92_API_KEY)"
probe "custom" "https://nzyystore.com/api/ai/v1" "$(get HERMES_PROVIDER_CUSTOM_6CDFD271_API_KEY)"
echo "--- key ada/tidak ---"
for k in HERMES_PROVIDER_RT_CDFFD5DD_API_KEY HERMES_PROVIDER_AI_32E83E92_API_KEY HERMES_PROVIDER_CUSTOM_6CDFD271_API_KEY; do
  v=$(get "$k"); printf '%s: %s\n' "$k" "$([ -n "$v" ] && echo "ada (${#v} char)" || echo KOSONG)"
done