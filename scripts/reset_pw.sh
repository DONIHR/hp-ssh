#!/bin/bash
set -u
NEW=$(head -c 24 /dev/urandom | tr -dc 'A-Za-z0-9' | head -c 12)
printf '%s\n' "$NEW" | hermes dashboard password --username admin --password-stdin 2>&1 | tail -3
printf '%s\n' "$NEW" > "$HOME/.hermes/.dashboard-password"
chmod 600 "$HOME/.hermes/.dashboard-password"
bash "$HOME/bin/gwrestart.sh" >/dev/null 2>&1
for i in $(seq 1 30); do c=$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:9120/); [ "$c" != "000" ] && [ "$c" != "503" ] && break; sleep 3; done
for prov in basic password; do
  code=$(curl -s -m 12 -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:9120/auth/password-login -H 'Content-Type: application/json' \
    --data-binary "$(printf '{"provider":"%s","username":"admin","password":"%s"}' "$prov" "$NEW")")
  echo "login provider=$prov -> $code"
done
echo "panjang=$({ printf '%s' "$NEW" | wc -c; })"
echo "$NEW" | sha256sum | cut -c1-12
printf '%s\n' "$NEW" > "$HOME/.hermes/.newpass.tmp"
echo "sandi baru disimpan di ~/.hermes/.dashboard-password"