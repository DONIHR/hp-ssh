#!/bin/bash
# Di dalam proot: jalankan 9router di port uji, tembak API yang pakai DB, rekam crash.
export PATH=/opt/node/bin:$PATH
cd /opt/9router || exit 1
: > /root/9r-test.log
node cli.js -p 20129 -H 127.0.0.1 -n -l --skip-update > /root/9r-test.log 2>&1 &
PID=$!
echo "pid=$PID"
sleep 30
echo "--- hidup? $(kill -0 $PID 2>/dev/null && echo YA || echo MATI) ---"
for p in / /api/providers; do
  code=$(curl -s -m 90 -o /root/9r-resp.txt -w '%{http_code}' "http://127.0.0.1:20129$p")
  echo "GET $p -> $code ($(wc -c < /root/9r-resp.txt 2>/dev/null) byte)"
  sleep 3
done
echo "--- hidup setelah request? $(kill -0 $PID 2>/dev/null && echo YA || echo MATI) ---"
sleep 2
echo "=== log 9router (30 baris) ==="
tail -30 /root/9r-test.log
echo "=== [DB] ==="; grep -a '\[DB\]' /root/9r-test.log | tail -4
echo "=== respon ==="; head -c 200 /root/9r-resp.txt 2>/dev/null
kill $PID 2>/dev/null
echo; echo SELESAI