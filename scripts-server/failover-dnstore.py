#!/usr/bin/env python3
"""Failover DNStore: arahkan DNS (.com + api.dnstoreid.tech) ke VPS tujuan + kontrol layanan.

  python3 failover-dnstore.py primary   # 165.227.222.94 (aktif sekarang)
  python3 failover-dnstore.py backup    # 138.197.81.123 (standby, data sudah disalin)
  python3 failover-dnstore.py status
"""
import json
import sys
import urllib.request

CF = open('/root/dnmail/cloudflare-token.txt').read().strip()
ZONES = {'com': '2bcbda1ffd5094fa6d796c882b680863', 'tech': '07630f9779b40703b3929f3eb8c603be'}
TARGETS = {'primary': '165.227.222.94', 'backup': '138.197.81.123'}
HOSTS = ['dnstoreid.com', 'www.dnstoreid.com', 'bot.dnstoreid.com',
         'rout.dnstoreid.com', 'mail.dnstoreid.com', '*.dnstoreid.com',
         'api.dnstoreid.tech']


def api(method, url, data=None):
    req = urllib.request.Request(url, method=method,
                                 headers={'Authorization': 'Bearer ' + CF, 'Content-Type': 'application/json'},
                                 data=json.dumps(data).encode() if data is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        return json.loads(e.read().decode())


def list_a():
    out = {}
    for key, zid in ZONES.items():
        for r in api('GET', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records?type=A&per_page=200').get('result', []):
            out.setdefault(r['name'], []).append(r)
    return out


def show():
    for name, recs in sorted(list_a().items()):
        for r in recs:
            if r['content'] in TARGETS.values():
                print(f"  {name:24s} {r['content']}")


def point(ip):
    for name in HOSTS:
        zid = ZONES['tech'] if name.endswith('.tech') else ZONES['com']
        recs = api('GET', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records?type=A&name={name}&per_page=50').get('result', [])
        if not recs:
            res = api('POST', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records',
                      {'type': 'A', 'name': name, 'content': ip, 'proxied': True, 'ttl': 1})
            print(f'{name}: created -> {ip} ok={res.get("success")}')
            continue
        for r in recs:
            if r['content'] == ip:
                print(f'{name}: sudah {ip}')
                continue
            res = api('PATCH', f"https://api.cloudflare.com/client/v4/zones/{zid}/dns_records/{r['id']}",
                      {'content': ip})
            print(f"{name}: {r['content']} -> {ip} ok={res.get('success')}")


def main():
    arg = (sys.argv[1] if len(sys.argv) > 1 else 'status').lower()
    if arg == 'status':
        show()
        return
    if arg not in TARGETS:
        print(__doc__)
        sys.exit(2)
    point(TARGETS[arg])
    print(f'--- DNS sekarang ke {TARGETS[arg]} ---')
    show()


main()