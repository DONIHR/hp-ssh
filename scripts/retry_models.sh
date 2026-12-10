#!/bin/bash
# Uji ulang model yang tadi 503/429/000/502 (sekali, timeout lebih panjang).
E="$HOME/.hermes/.env"; O="$HOME/probe-out"; CSV2="$O/health2.csv"
mkdir -p "$O"; [ -f "$CSV2" ] || echo "provider,model,code,ms,note" > "$CSV2"
get(){ grep -m1 "^$1=" "$E" | cut -d= -f2-; }
AI=$(get HERMES_PROVIDER_AI_32E83E92_API_KEY); CU=$(get HERMES_PROVIDER_CUSTOM_6CDFD271_API_KEY); RT=$(get HERMES_PROVIDER_RT_CDFFD5DD_API_KEY)
url_for(){ case "$1" in ai) echo "https://api.amanai.sh/v1";; custom) echo "https://nzyystore.com/api/ai/v1";; rt) echo "http://127.0.0.1:20128/v1";; esac; }
key_for(){ case "$1" in ai) echo "$AI";; custom) echo "$CU";; rt) echo "$RT";; esac; }
echo "=== uji ulang mulai $(date '+%F %T') ==="
for p in ai custom rt; do
  f="$O/retry_$p.txt"; [ -f "$f" ] || continue
  while read -r m; do
    [ -z "$m" ] && continue
    t0=$(date +%s%3N)
    code=$(curl -s -m 90 -o "$O/last2.json" -w '%{http_code}' -X POST "$(url_for $p)/chat/completions" \
      -H "Authorization: Bearer $(key_for $p)" -H 'Content-Type: application/json' \
      -d "{\"model\":\"$m\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}],\"max_tokens\":1,\"stream\":false}")
    t1=$(date +%s%3N)
    note=$(grep -oE "Credits Required|quota|401|403|402|404|429|Unauthorized" "$O/last2.json" 2>/dev/null | head -1)
    printf '%s,%s,%s,%s,%s\n' "$p" "$m" "$code" "$((t1-t0))" "${note:-}" >> "$CSV2"
    printf '%-8s %-48s %s %sms %s\n' "$p" "$m" "$code" "$((t1-t0))" "${note:-}"
  done < "$f"
done
echo "=== uji ulang selesai $(date '+%F %T') ==="