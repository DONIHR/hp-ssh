import json, urllib.request, urllib.error

CF = open('/root/dnmail/cloudflare-token.txt').read().strip()
ACC = '1c9b445c0552ed250e0309cfa8ced5f1'
TUN = 'b42e13de-6ac7-45eb-b521-f85e2240d49b'
TUN_CNAME = TUN + '.cfargotunnel.com'
ZONES = {'dnstoreid.com': '2bcbda1ffd5094fa6d796c882b680863',
         'dnstoreid.tech': '07630f9779b40703b3929f3eb8c603be'}

def api(method, url, data=None):
    req = urllib.request.Request(url, method=method,
        headers={'Authorization': 'Bearer ' + CF, 'Content-Type': 'application/json'},
        data=json.dumps(data).encode() if data is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        return json.loads(e.read().decode())

# 1) ingress
cfg = api('GET', f'https://api.cloudflare.com/client/v4/accounts/{ACC}/cfd_tunnel/{TUN}/configurations')
conf = cfg['result']['config']
ing = conf['ingress']
drop = {'dnstoreid.tech', 'www.dnstoreid.tech'}
ing = [r for r in ing if r.get('hostname') not in drop]
add = [('dnstoreid.com', 'http://127.0.0.1:3000'),
       ('www.dnstoreid.com', 'http://127.0.0.1:3000'),
       ('api.dnstoreid.tech', 'http://127.0.0.1:3000')]
have = {r.get('hostname') for r in ing}
for h, svc in add:
    if h not in have:
        ing.insert(len(ing) - 1, {'hostname': h, 'service': svc})
conf['ingress'] = ing
print('ingress:', api('PUT', f'https://api.cloudflare.com/client/v4/accounts/{ACC}/cfd_tunnel/{TUN}/configurations', {'config': conf}).get('success'))

# 2) dns tambah
for full in ['dnstoreid.com', 'www.dnstoreid.com', 'api.dnstoreid.tech']:
    zone = 'dnstoreid.tech' if full.endswith('dnstoreid.tech') else 'dnstoreid.com'
    name = full[:-len(zone) - 1] or '@'
    zid = ZONES[zone]
    ex = api('GET', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records?name={full}')
    if ex.get('result'):
        print('dns ada:', full)
        continue
    r = api('POST', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records',
            {'type': 'CNAME', 'name': name, 'content': TUN_CNAME, 'proxied': True, 'ttl': 1})
    print('dns:', full, r.get('success'))

# 3) hapus dns dnstoreid.tech lama
for full in ['dnstoreid.tech', 'www.dnstoreid.tech']:
    zone = 'dnstoreid.tech'
    zid = ZONES[zone]
    ex = api('GET', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records?name={full}')
    for rec in ex.get('result') or []:
        r = api('DELETE', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records/{rec["id"]}')
        print('dns hapus:', full, r.get('success'))