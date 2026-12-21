#!/bin/bash
echo "== ping 1.1.1.1 (20 paket) =="
ping -c 20 -i 0.3 -W 2 1.1.1.1 2>/dev/null | tail -3 || echo "ping tidak ada"
echo "== unduh 5x10MB =="
for i in 1 2 3 4 5; do
  curl -s -o /dev/null -m 60 -w "  %{speed_download} B/s  ttfb=%{time_starttransfer}s  code=%{http_code}\n" "https://speed.cloudflare.com/__down?bytes=10000000"
done
echo "== latensi dnstoreid.com (3x) =="
for i in 1 2 3; do curl -s -o /dev/null -m 20 -w "  connect=%{time_connect}s tls=%{time_appconnect}s ttfb=%{time_starttransfer}s\n" https://dnstoreid.com/; done
echo "== antarmuka (error/drop) =="
awk 'NR>2{print "  "$1, "rx "$2" err "$3" drop "$4, "tx "$10" err "$11" drop "$12}' /proc/net/dev | grep -vE "lo:|dummy" | head -4
echo "== beban/proses =="
cat /proc/loadavg 2>/dev/null
ps -eo pid,pcpu,args --sort=-pcpu 2>/dev/null | sed -n '2,4p' | cut -c1-70