import os, shutil, sys

F = os.path.join(os.environ["PREFIX"], "lib/hermes-agent/app/hermes_cli/web_routers/status.py")
shutil.copy2(F, F + ".bak-perf2")
s = open(F).read()
if "_cached_gateway_status" in s:
    print("sudah dipatch"); sys.exit(0)

helper = '''
# --- perf(HP/Android): cache liveness + drain timeout ---
# The liveness ladder (health probe + pid probes + multiplexer lookup) and the
# drain-timeout probe each re-read the filesystem on every /api/status poll;
# on a phone-class CPU that dominated the request. Short TTLs keep the badge
# honest while removing the repeated I/O.
_GATEWAY_STATUS_TTL = 5.0
_DRAIN_TTL = 30.0
_GATEWAY_STATUS_CACHE: dict = {}
_DRAIN_CACHE: dict = {}


async def _cached_gateway_status(profile_dir, health_url):
    key = str(profile_dir or "")
    hit = _GATEWAY_STATUS_CACHE.get(key)
    if hit is not None:
        ts, val = hit
        if (time.monotonic() - ts) < _GATEWAY_STATUS_TTL:
            return val
    val = await _resolve_gateway_status(profile_dir, health_url)
    _GATEWAY_STATUS_CACHE[key] = (time.monotonic(), val)
    return val


async def _cached_restart_drain_timeout():
    hit = _DRAIN_CACHE.get("drain")
    if hit is not None:
        ts, val = hit
        if (time.monotonic() - ts) < _DRAIN_TTL:
            return val
    val = await run_in_threadpool(_resolve_restart_drain_timeout)
    _DRAIN_CACHE["drain"] = (time.monotonic(), val)
    return val

'''

anchor = "def _status_local_reads() -> dict[str, Any]:"
s = s.replace(anchor, helper.lstrip("\n") + "\n" + anchor, 1)

reps = [
    ('gateway = await _resolve_gateway_status(profile_dir, _GATEWAY_HEALTH_URL)',
     'gateway = await _cached_gateway_status(profile_dir, _GATEWAY_HEALTH_URL)'),
    ('restart_drain_timeout = await run_in_threadpool(_resolve_restart_drain_timeout)',
     'restart_drain_timeout = await _cached_restart_drain_timeout()'),
]
for a, b in reps:
    if a not in s:
        print("TIDAK KETEMU:", a[:70])
    s = s.replace(a, b, 1)
open(F, "w").write(s)
print("patched gateway-status cache")