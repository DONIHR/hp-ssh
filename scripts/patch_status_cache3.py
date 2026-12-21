import os, shutil, sys

F = os.path.join(os.environ["PREFIX"], "lib/hermes-agent/app/hermes_cli/web_routers/status.py")
shutil.copy2(F, F + ".bak-perf3")
s = open(F).read()
if "_cached_platforms" in s:
    print("sudah dipatch"); sys.exit(0)

helper = '''
# --- perf(HP/Android): cache the connected-platform set ---
# load_gateway_config() does platform discovery on every call; on a phone-class
# CPU that took ~5s per /api/status poll. The set changes only when the user
# reconnects a platform, so a 10s TTL is safe.
_PLATFORMS_TTL = 10.0
_PLATFORMS_CACHE: dict = {}


async def _cached_configured_platforms():
    hit = _PLATFORMS_CACHE.get("platforms")
    if hit is not None:
        ts, val = hit
        if (time.monotonic() - ts) < _PLATFORMS_TTL:
            return val
    val = await run_in_threadpool(_load_configured_gateway_platforms)
    _PLATFORMS_CACHE["platforms"] = (time.monotonic(), val)
    return val

'''

anchor = "def _status_local_reads() -> dict[str, Any]:"
s = s.replace(anchor, helper.lstrip("\n") + "\n" + anchor, 1)
old = "configured = await run_in_threadpool(_load_configured_gateway_platforms)"
new = "configured = await _cached_configured_platforms()"
if old not in s:
    print("TIDAK KETEMU di web_routers/status.py")
else:
    s = s.replace(old, new, 1)

# yang sama ada di gateway/status.py (resolver internal) -> patch di sana juga
G = os.path.join(os.environ["PREFIX"], "lib/hermes-agent/app/gateway/status.py")
if os.path.exists(G):
    shutil.copy2(G, G + ".bak-perf3")
    g = open(G).read()
    if "_load_configured_gateway_platforms" in g and "_CACHED_PLATFORMS" not in g:
        gh = '''
_CACHED_PLATFORMS: dict = {}
_CACHED_PLATFORMS_TTL = 10.0


def _cached_configured_gateway_platforms() -> set:
    hit = _CACHED_PLATFORMS.get("v")
    if hit is not None:
        ts, val = hit
        if (time.monotonic() - ts) < _CACHED_PLATFORMS_TTL:
            return val
    from hermes_cli.web_server_gateway import _load_configured_gateway_platforms as _load
    val = _load()
    _CACHED_PLATFORMS["v"] = (time.monotonic(), val)
    return val

'''
        anchor2 = "def resolve_gateway_liveness("
        if anchor2 in g:
            g = g.replace(anchor2, gh.lstrip("\n") + "\n" + anchor2, 1)
            g = g.replace("await run_in_threadpool(_load_configured_gateway_platforms)",
                          "await run_in_threadpool(_cached_configured_gateway_platforms)")
            open(G, "w").write(g)
            print("patched gateway/status.py")
open(F, "w").write(s)
print("patched platform cache")