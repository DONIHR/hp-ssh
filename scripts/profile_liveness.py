import os, sys, time
sys.path.insert(0, os.path.join(os.environ["PREFIX"], "lib/hermes-agent/app"))
os.environ.setdefault("HERMES_HOME", os.environ["HOME"] + "/.hermes")

def t(name, fn):
    a = time.perf_counter()
    try:
        r = fn()
    except Exception as e:
        r = f"ERR {type(e).__name__} {e}"
    print(f"  {name:46s} {(time.perf_counter()-a)*1000:9.1f} ms  {str(r)[:44]}")
    return r

from gateway import status as GS
t("get_running_pid_cached", lambda: GS.get_running_pid_cached())
t("read_runtime_status", GS.read_runtime_status)
t("get_runtime_status_running_pid", lambda: GS.get_runtime_status_running_pid())
t("multiplexer_liveness_for_profile", lambda: GS.multiplexer_liveness_for_profile(__import__("hermes_constants", fromlist=["x"]).get_hermes_home()))
from hermes_cli.web_routers import status as S
t("_load_configured_gateway_platforms", S._load_configured_gateway_platforms)
t("_resolve_restart_drain_timeout", S._resolve_restart_drain_timeout)