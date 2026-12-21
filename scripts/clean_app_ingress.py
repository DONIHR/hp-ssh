import json, subprocess, os, urllib.request

TOKEN = open('/root/dnmail/cloudflare-token.txt').read().strip()
ACC = '1c9b445c0552ed250e0309cfa8ced5f1'
TUN = 'b42e13de-6ac7-45eb-b521-f85e2240d49b'
H = {'Authorization': f'Bearer {TOKEN}', 'Content-Type': 'application/json'}

def api(method, path, data=None):
    url = 'https://api.cloudflare.com/client/v4' + path
    body = json.dumps(data).encode() if data is not None else None
    req = urllib.request.Request(url, data=body, headers=H, method=method)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)

cfg = api('GET', f'/accounts/{ACC}/cfd_tunnel/{TUN}/configurations')['result']['config']
drop = {'hp.dnstoreid.app', 'cmd-hp.dnstoreid.app', 'bot-hp.dnstoreid.app',
        'rout-hp.dnstoreid.app', 'hermes-hp.dnstoreid.app', 'mail-hp.dnstoreid.app'}
before = len(cfg['ingress'])
cfg['ingress'] = [r for r in cfg['ingress'] if r.get('hostname') not in drop]
print('ingress:', before, '->', len(cfg['ingress']))
res = api('PUT', f'/accounts/{ACC}/cfd_tunnel/{TUN}/configurations', {'config': cfg})
print('ingress put:', res.get('success'), res.get('errors'))
for r in res['result']['config']['ingress']:
    print('  ', r.get('hostname') or '*', '->', r.get('service'))

# DNS: hapus record yang menunjuk tunnel untuk hostname .app di atas
for zone_name, zid in (('dnstoreid.app', '2abe793442729b8602999e801651bb73'),):
    recs = api('GET', f'/zones/{zid}/dns_records?per_page=100')['result']
    for rec in recs:
        if rec['name'] in drop:
            d = api('DELETE', f"/zones/{zid}/dns_records/{rec['id']}")
            print('dns del', rec['name'], d.get('success'))