#!/data/data/com.termux/files/usr/bin/bash
# Mulai ulang gateway Hermes HP (dipakai setelah ubah config).
export PATH="/data/data/com.termux/files/usr/bin:$PATH"
pat='hermes_cli.main.*gateway[ ]run'
me=$$
for p in $(pgrep -f "$pat" 2>/dev/null); do
  [ "$p" = "$me" ] && continue
  kill "$p" 2>/dev/null
done
sleep 3
mkdir -p "$HOME/.hermes/logs"
nohup hermes gateway run >> "$HOME/.hermes/logs/gateway.log" 2>&1 &
for i in $(seq 1 40); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 4 http://127.0.0.1:9120/ 2>/dev/null)
  [ "$c" != "000" ] && { echo "gateway siap (http $c)"; exit 0; }
  sleep 1
done
echo "gateway tidak siap" >&2
tail -15 "$HOME/.hermes/logs/gateway.log" >&2
exit 1