#!/bin/bash
# Uji semua model tiap provider Hermes di HP -> CSV.
# Jalankan: nohup bash ~/model_health.sh > ~/probe-out/health.log 2>&1 &
E="$HOME/.hermes/.env"; O="$HOME/probe-out"; CSV="$O/health.csv"
mkdir -p "$O"
[ -f "$CSV" ] || echo "provider,model,code,ms,note" > "$CSV"
get(){ grep -m1 "^$1=" "$E" | cut -d= -f2-; }
AI=$(get HERMES_PROVIDER_AI_32E83E92_API_KEY)
CU=$(get HERMES_PROVIDER_CUSTOM_6CDFD271_API_KEY)
RT=$(get HERMES_PROVIDER_RT_CDFFD5DD_API_KEY)

test_one(){ # provider, base_url, key, model
  local p="$1" url="$2" key="$3" m="$4" t0 t1 code note
  t0=$(date +%s%3N)
  code=$(curl -s -m 45 -o "$O/last.json" -w '%{http_code}' -X POST "$url/chat/completions" \
    -H "Authorization: Bearer $key" -H 'Content-Type: application/json' \
    -d "{\"model\":\"$m\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}],\"max_tokens\":1,\"stream\":false}")
  t1=$(date +%s%3N)
  note=$(grep -oE "No module|does not exist|Credits Required|quota|401|403|402|404|429" "$O/last.json" 2>/dev/null | head -1)
  printf '%s,%s,%s,%s,%s\n' "$p" "$m" "$code" "$((t1-t0))" "${note:-}" >> "$CSV"
  printf '%-8s %-46s %s %sms %s\n' "$p" "$m" "$code" "$((t1-t0))" "${note:-}"
}

echo "=== mulai $(date '+%F %T') ==="
IDS=$(grep -o '"id":"[^"]*"' "$O/ai.json" | cut -d'"' -f4 | sort -u)
for m in $IDS; do test_one ai "https://api.amanai.sh/v1" "$AI" "$m"; done
echo "--- ai selesai, lanjut custom ---"
IDS=$(grep -o '"id":"[^"]*"' "$O/custom.json" | cut -d'"' -f4 | sort -u)
for m in $IDS; do test_one custom "https://nzyystore.com/api/ai/v1" "$CU" "$m"; done
echo "--- custom selesai, lanjut ratusan model 9router (sampel :free + 1 per prefix) ---"
# sampel: semua model :free + 1 model pertama tiap prefix upstream
grep -o '"id":"[^"]*"' "$O/models.json" | cut -d'"' -f4 | sort -u > "$O/rt_all.txt"
grep ':free$' "$O/rt_all.txt" > "$O/rt_free.txt"
cut -d/ -f1 "$O/rt_all.txt" | sort -u | while read p; do grep -m1 "^$p/" "$O/rt_all.txt"; done > "$O/rt_prefix.txt"
cat "$O/rt_free.txt" "$O/rt_prefix.txt" | sort -u > "$O/rt_sample.txt"
echo "sampel rt: $(wc -l < "$O/rt_sample.txt") dari $(wc -l < "$O/rt_all.txt") model"
while read m; do [ -n "$m" ] && test_one rt "http://127.0.0.1:20128/v1" "$RT" "$m"; done < "$O/rt_sample.txt"
echo "=== selesai $(date '+%F %T') ==="