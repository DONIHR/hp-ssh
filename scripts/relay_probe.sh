#!/bin/bash
echo "== tool =="
for t in cloudflared docker docker-compose curl wget tmux screen node npm python3 ssh socat autossh git; do
  p=$(command -v "$t" 2>/dev/null); printf "%-14s %s\n" "$t" "${p:--}"
done
echo "== sudo =="
sudo -n true 2>/dev/null && echo "sudo NOPASSWD ok" || echo "sudo butuh password"
echo "== systemd =="
[ -d /run/systemd/system ] && echo "systemd aktif" || echo "tanpa systemd"
echo "== port listen =="
(ss -ltnp 2>/dev/null || netstat -ltnp 2>/dev/null) | head -12
echo "== cron/timer =="
ls /etc/cron.d /etc/cron.hourly 2>/dev/null | head; crontab -l 2>/dev/null | head -5
echo "== petunjuk instabox =="
ls -a ~ | head -20
cat /etc/motd 2>/dev/null | head -10
ls /etc/instabox* /opt/instabox* 2>/dev/null
echo "== cloudflared config =="
ls -a ~/.cloudflared 2>/dev/null || echo "belum ada ~/.cloudflared"
echo "== koneksi keluar uji (10s) =="
timeout 10 curl -s -o /dev/null -w "cloudflare=%{http_code}\n" https://api.cloudflare.com/client/v4/ 2>&1
timeout 10 curl -s -o /dev/null -w "google=%{http_code}\n" https://www.google.com 2>&1
timeout 10 curl -s -o /dev/null -w "github=%{http_code}\n" https://github.com 2>&1
echo "== beban sekarang =="
uptime; cat /proc/loadavg