import os, re, shutil, sys

F = os.path.join(os.environ["PREFIX"], "lib/hermes-agent/app/hermes_cli/web_routers/status.py")
shutil.copy2(F, F + ".bak-perf")

s = open(F).read()
if "_STATUS_CACHE" in s:
    print("sudah dipatch")
    sys.exit(0)

helper = '''
# --- perf(HP/Android): cache expensive /api/status probes ---
# Each uncached probe re-parsed the 150KB config.yaml, reopened the 460MB
# session store and re-read disk/memory pressure, so the dashboard's status
# poll blocked ~1.5s per call. These values are advisory rollups; a short TTL
# keeps them fresh without paying the I/O on every poll.
_STATUS_CACHE_TTL = 15.0
_STATUS_CACHE: dict = {}


def _status_cache_get(name):
    hit = _STATUS_CACHE.get(name)
    if hit is None:
        return None
    ts, val = hit
    if (time.monotonic() - ts) >= _STATUS_CACHE_TTL:
        return None
    return val


def _status_cache_put(name, val):
    _STATUS_CACHE[name] = (time.monotonic(), val)
    return val


async def _cached_local_reads():
    val = _status_cache_get("local")
    if val is None:
        val = _status_cache_put("local", await run_in_threadpool(_status_local_reads))
    return val


async def _cached_active_sessions():
    val = _status_cache_get("active_sessions")
    if val is None:
        val = _status_cache_put("active_sessions", await _status_active_sessions())
    return val


async def _cached_pressure(home):
    val = _status_cache_get("pressure")
    if val is None:
        tmp = {}
        await _advisory_pressure(tmp, home)
        val = _status_cache_put("pressure", dict(tmp))
    return dict(val)

'''

anchor = "def _status_local_reads() -> dict[str, Any]:"
assert anchor in s
s = s.replace(anchor, helper.lstrip("\n") + "\n" + anchor, 1)

reps = [
    ("local = await run_in_threadpool(_status_local_reads)",
     "local = await _cached_local_reads()"),
    ("active_sessions = await _status_active_sessions()",
     "active_sessions = await _cached_active_sessions()"),
    ("await _advisory_pressure(status, profile_dir if profile_dir else get_hermes_home())",
     "status.update(await _cached_pressure(profile_dir if profile_dir else get_hermes_home()))"),
]
for a, b in reps:
    if a not in s:
        print("TIDAK KETEMU:", a[:60])
    s = s.replace(a, b, 1)

open(F, "w").write(s)
print("patched", F)