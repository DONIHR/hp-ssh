#!/bin/bash
# Sisipkan banner migrasi domain (bisa ditutup X) ke webapp bot, idempoten.
python3 - "$HOME/bot/public/index.html" <<'PY'
import sys, io
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
if 'domain-migrate-banner' in s:
    print('banner sudah ada'); sys.exit(0)
banner = ('<div id="domain-migrate-banner" style="display:flex;align-items:center;gap:8px;padding:6px 10px;'
 'font-size:11.5px;line-height:1.35;background:linear-gradient(90deg,#0b3d3b,#124e4a);color:#dff7f2;'
 'border-bottom:1px solid rgba(255,255,255,.12)"><span style="flex:1">Base URL baru: '
 '<a href="https://dnstoreid.tech" target="_blank" rel="noopener" style="color:#8ef0dc;text-decoration:underline">'
 'dnstoreid.tech</a> &mdash; domain lama dnstoreid.app dialihkan.</span>'
 '<button type="button" id="domain-migrate-close" aria-label="Tutup pemberitahuan" '
 'style="background:transparent;border:0;color:#dff7f2;font-size:14px;line-height:1;cursor:pointer;padding:2px 6px">&#10005;</button></div>\n')
script = ('<script>(function(){try{var k="dns_domain_banner_v1",b=document.getElementById("domain-migrate-banner");'
 'if(!b)return;if(localStorage.getItem(k)==="1"){b.remove();return}'
 'document.getElementById("domain-migrate-close").onclick=function(){localStorage.setItem(k,"1");b.remove()}}catch(e){}})();</script>\n')
anchor = '<body class="dns-console">'
if anchor not in s:
    print('anchor body tidak ada'); sys.exit(1)
s = s.replace(anchor, anchor + '\n' + banner, 1)
s = s.replace('</body>', script + '</body>', 1)
io.open(p, 'w', encoding='utf-8').write(s)
print('banner disisipkan, ukuran', len(s))
PY
echo "-- cek:"; grep -c "domain-migrate-banner" "$HOME/bot/public/index.html"
curl -s -m 8 http://127.0.0.1:3000/ | grep -o "Base URL baru[^<]*" | head -1