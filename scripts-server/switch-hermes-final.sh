#!/bin/bash
# Finalisasi pindah Hermes: matikan gateway di VPS lama, sinkron state terakhir ke VPS baru, pastikan hidup.
# Jalankan di VPS LAMA sebagai root. Chat sesi ini akan terputus di langkah 2 — itu normal.
set -u
NEW=165.227.222.94
RS="ssh -p 8080 -i /root/.ssh/id_ed25519 -o StrictHostKeyChecking=accept-new"

echo "[1/5] hentikan gateway lama (sesi chat putus di sini)"
export XDG_RUNTIME_DIR=/run/user/0
systemctl --user stop hermes-gateway.service 2>/dev/null || true
sleep 3

echo "[2/5] sinkron state terakhir (.hermes, tanpa cache)"
rsync -a --exclude 'cache/' --exclude 'state.sync*.db' --exclude '*.lock' \
  -e "$RS" /root/.hermes/ root@$NEW:/root/.hermes/

echo "[3/5] sinkron openclaw terakhir"
rsync -a -e "$RS" /root/.openclaw/ root@$NEW:/root/.openclaw/

echo "[4/5] hidupkan di VPS baru"
ssh -p 8080 -i /root/.ssh/id_ed25519 root@$NEW '
  export XDG_RUNTIME_DIR=/run/user/0
  systemctl --user daemon-reload
  systemctl --user restart hermes-gateway.service openclaw-gateway.service
  systemctl restart dns-api-store dnmail 9router cloudbrowser cloudupload sshws diag-receiver nginx
  sleep 10
  systemctl --user is-active hermes-gateway openclaw-gateway
  curl -s -m 10 -o /dev/null -w "hermes_status=%{http_code}\n" http://127.0.0.1:9120/api/status
'

echo "[5/5] matikan sisa layanan di VPS lama"
for u in dns-api-store dnmail 9router cloudbrowser cloudupload sshws diag-receiver nginx; do
  systemctl disable --now $u >/dev/null 2>&1 && printf "%s " $u
done
echo
echo "SELESAI. Buka https://h.dnstoreid.app (gateway baru) lalu mulai sesi baru."