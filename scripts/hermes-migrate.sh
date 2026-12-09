#!/data/data/com.termux/files/usr/bin/bash
# Migrasi state Hermes VPS -> HP. Idempoten.
set -Eeuo pipefail
STATE=https://dl.dnstoreid.app/__dl/hp/hermes-state.tar.gz
SECRETS=https://dl.dnstoreid.app/__dl/hp/6e2f8f1214011ac40a92eacbbd361fd2.hsec
H="$HOME/.hermes"

echo "[1/6] siapkan"
mkdir -p "$H" "$HOME/hmig"
cd "$HOME/hmig"

echo "[2/6] unduh state ($(date +%H:%M:%S))"
curl -fsSL --retry 3 -o state.tar.gz "$STATE"
ls -lh state.tar.gz

echo "[3/6] unduh secrets"
umask 077
curl -fsSL --retry 3 -o secrets.tar.gz "$SECRETS"
chmod 600 secrets.tar.gz

echo "[4/6] backup default paket (sekali saja)"
if [ ! -d "$HOME/.hermes.apt-defaults" ]; then
  cp -a "$H" "$HOME/.hermes.apt-defaults" 2>/dev/null || true
fi

echo "[5/6] ekstrak state"
tar xzf state.tar.gz -C "$H"
tar xzf secrets.tar.gz -C "$H"
chmod 600 "$H/.env" "$H/auth.json" 2>/dev/null || true

echo "[6/6] ringkasan"
du -sh "$H" 2>/dev/null
ls -1 "$H" | head -20
echo "SELESAI"