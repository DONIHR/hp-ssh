import json, urllib.request

TOKEN = open('/root/dnmail/cloudflare-token.txt').read().strip()
ZONE = '2bcbda1ffd5094fa6d796c882b680863'
H = {'Authorization': f'Bearer {TOKEN}', 'Content-Type': 'application/json'}

def api(method, path, data=None):
    req = urllib.request.Request('https://api.cloudflare.com/client/v4' + path,
                                 data=json.dumps(data).encode() if data is not None else None,
                                 headers=H, method=method)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        return json.loads(e.read().decode())

phase = 'http_request_cache_settings'
rs = api('GET', f'/zones/{ZONE}/rulesets?phase={phase}')
entry = next((r for r in rs.get('result', []) if r.get('kind') == 'zone' and r.get('phase') == phase), None)

expr = '(starts_with(http.request.uri.path, "/app.js") or starts_with(http.request.uri.path, "/style.css") or starts_with(http.request.uri.path, "/status.js") or starts_with(http.request.uri.path, "/assets/") or http.request.uri.path eq "/favicon.ico")'
rule = {
    'action': 'set_cache_settings',
    'expression': expr,
    'description': 'Cache aset statis webapp di edge',
    'action_parameters': {
        'cache': True,
        'edge_ttl': {'mode': 'override_origin', 'default': 3600},
        'browser_ttl': {'mode': 'override_origin', 'default': 600},
    },
}

if entry:
    rules = [r for r in entry.get('rules', []) if r.get('description') != rule['description']] + [rule]
    res = api('PUT', f"/zones/{ZONE}/rulesets/{entry['id']}", {'rules': rules})
else:
    res = api('POST', f'/zones/{ZONE}/rulesets', {'name': 'Cache aset webapp', 'kind': 'zone', 'phase': phase, 'rules': [rule]})
print('ok:', res.get('success'), 'errors:', res.get('errors'))
for r in (res.get('result', {}) or {}).get('rules', []) or []:
    print('  rule:', r.get('description'), '->', r.get('action'))