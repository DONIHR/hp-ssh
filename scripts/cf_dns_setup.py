import json, os, urllib.request

CF = open('/root/dnmail/cloudflare-token.txt').read().strip()
ACC = '1c9b445c0552ed250e0309cfa8ced5f1'
TUN = 'b42e13de-6ac7-45eb-b521-f85e2240d49b'
TUN_CNAME = TUN + '.cfargotunnel.com'
ZONES = {'dnstoreid.com': '2bcbda1ffd5094fa6d796c882b680863', 'dnstoreid.tech': '07630f9779b40703b3929f3eb8c603be'}

def api(method, url, data=None):
    req = urllib.request.Request(url, method=method,
        headers={'Authorization': 'Bearer ' + CF, 'Content-Type': 'application/json'},
        data=json.dumps(data).encode() if data is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        return json.loads(e.read().decode())

new_hosts = [
    ('bot.dnstoreid.com', 'http://127.0.0.1:3000'),
    ('hermes.dnstoreid.com', 'http://127.0.0.1:9120'),
    ('rout.dnstoreid.com', 'http://127.0.0.1:20128'),
    ('mail.dnstoreid.com', 'http://127.0.0.1:3220'),
    ('hp.dnstoreid.com', 'http://127.0.0.1:7681'),
    ('cmd.dnstoreid.com', 'http://127.0.0.1:9000'),
    ('dnstoreid.tech', 'http://127.0.0.1:3000'),
    ('www.dnstoreid.tech', 'http://127.0.0.1:3000'),
]

cfg = api('GET', f'https://api.cloudflare.com/client/v4/accounts/{ACC}/cfd_tunnel/{TUN}/configurations')
conf = cfg['result']['config']
ing = conf['ingress']
have = {r.get('hostname') for r in ing}
added = []
for h, svc in new_hosts:
    if h not in have:
        ing.insert(len(ing) - 1, {'hostname': h, 'service': svc})
        added.append(h)
conf['ingress'] = ing
res = api('PUT', f'https://api.cloudflare.com/client/v4/accounts/{ACC}/cfd_tunnel/{TUN}/configurations', {'config': conf})
print('ingress put:', res.get('success'), added)

for full in [h for h, _ in new_hosts]:
    zone = 'dnstoreid.tech' if full.endswith('dnstoreid.tech') else 'dnstoreid.com'
    name = full[:-(len(zone) + 1)] or '@'
    zid = ZONES[zone]
    ex = api('GET', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records?name={full}')
    if ex.get('result'):
        print('dns ada:', full)
        continue
    r = api('POST', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records',
            {'type': 'CNAME', 'name': name, 'content': TUN_CNAME, 'proxied': True, 'ttl': 1})
    print('dns:', full, r.get('success'), (r.get('errors') or [{}])[0].get('message', ''))