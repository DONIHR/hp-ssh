#!/bin/bash
set -u
cd "$HOME" || exit 1
echo "== stop gateway =="
bash "$HOME/bin/gwrestart.sh" stop >/dev/null 2>&1 || true
pkill -f 'hermes.*gateway' 2>/dev/null; sleep 2
echo "== backup lama =="
mv "$HOME/.hermes" "$HOME/.hermes-bak-canary" 2>/dev/null && echo "lama -> ~/.hermes-bak-canary"
mkdir -p "$HOME/.hermes"
echo "== ekstrak state =="
tar -xzf "$HOME/hermes-state.tgz" -C "$HOME/.hermes" && echo "state ok"
curl -s -m 120 -o "$HOME/hermes-env.tgz" https://dl.dnstoreid.app/migrate/hermes-env.tgz && tar -xzf "$HOME/hermes-env.tgz" -C "$HOME/.hermes" && echo "env ok"
chmod 600 "$HOME/.hermes/.env" 2>/dev/null
echo "== patch public_url =="
sed -i 's|https://h\.dnstoreid\.app|https://hermes-hp.dnstoreid.app|g' "$HOME/.hermes/config.yaml"
grep -nE 'public_url' "$HOME/.hermes/config.yaml" | head -4
echo "== isi =="
ls "$HOME/.hermes" | head -12
du -sh "$HOME/.hermes"