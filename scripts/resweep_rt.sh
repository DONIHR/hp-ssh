#!/bin/bash
# Uji ulang SEMUA model rt yang pernah gagal (health.csv + health2.csv) -> health3.csv
E="$HOME/.hermes/.env"; O="$HOME/probe-out"; CSV3="$O/health3.csv"
mkdir -p "$O"; [ -f "$CSV3" ] || echo "provider,model,code,ms,note" > "$CSV3"
RT=$(grep -m1 "^HERMES_PROVIDER_RT_CDFFD5DD_API_KEY=" "$E" | cut -d= -f2-)
python3 - <<PY
import csv, pathlib
out = pathlib.Path("$O")
bad = set()
for n in ("health.csv", "health2.csv"):
    f = out / n
    if f.exists():
        for r in csv.DictReader(open(f)):
            if r["provider"] == "rt" and r["code"] != "200":
                bad.add(r["model"])
(out / "rt_retest.txt").write_text("\n".join(sorted(bad)) + "\n")
print("model diuji ulang:", len(bad))
PY
echo "=== mulai $(date '+%F %T') ==="
while read -r m; do
  [ -z "$m" ] && continue
  t0=$(date +%s%3N)
  code=$(curl -s -m 90 -o "$O/last3.json" -w '%{http_code}' -X POST http://127.0.0.1:20128/v1/chat/completions \
    -H "Authorization: Bearer $RT" -H 'Content-Type: application/json' \
    -d "{\"model\":\"$m\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}],\"max_tokens\":1,\"stream\":false}")
  t1=$(date +%s%3N)
  note=$(grep -oE "Credits Required|Unauthorized|quota|deprecated|401|402|403|404|410|429|503" "$O/last3.json" 2>/dev/null | head -1)
  printf 'rt,%s,%s,%s,%s\n' "$m" "$code" "$((t1-t0))" "${note:-}" >> "$CSV3"
  printf '%-46s %s %sms %s\n' "$m" "$code" "$((t1-t0))" "${note:-}"
done < "$O/rt_retest.txt"
echo "=== selesai $(date '+%F %T') ==="