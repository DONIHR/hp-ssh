import json, urllib.request

CF = open('/root/dnmail/cloudflare-token.txt').read().strip()
NEW = '165.227.222.94'
Z_APP = '2abe793442729b8602999e801651bb73'
Z_COM = '2bcbda1ffd5094fa6d796c882b680863'

APP_HOSTS = ['browser.dnstoreid.app', 'claw.dnstoreid.app', 'dl.dnstoreid.app',
             'h.dnstoreid.app', 'listen.dnstoreid.app', 'mail.dnstoreid.app',
             'post.dnstoreid.app', 'rout.dnstoreid.app', 'router.dnstoreid.app',
             'up.dnstoreid.app']
COM_HOSTS = ['hermes.dnstoreid.com']


def api(method, url, data=None):
    req = urllib.request.Request(url, method=method,
                                 headers={'Authorization': 'Bearer ' + CF, 'Content-Type': 'application/json'},
                                 data=json.dumps(data).encode() if data is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        return json.loads(e.read().decode())


def point(zid, name):
    recs = api('GET', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records?type=A&name={name}&per_page=50').get('result', [])
    if not recs:
        res = api('POST', f'https://api.cloudflare.com/client/v4/zones/{zid}/dns_records',
                  {'type': 'A', 'name': name, 'content': NEW, 'proxied': True, 'ttl': 1})
        print(f'{name}: created ok={res.get("success")}')
        return
    for r in recs:
        if r['content'] == NEW:
            print(f'{name}: sudah {NEW}')
            continue
        res = api('PATCH', f"https://api.cloudflare.com/client/v4/zones/{zid}/dns_records/{r['id']}", {'content': NEW})
        print(f"{name}: {r['content']} -> {NEW} ok={res.get('success')}")


for h in APP_HOSTS:
    point(Z_APP, h)
for h in COM_HOSTS:
    point(Z_COM, h)