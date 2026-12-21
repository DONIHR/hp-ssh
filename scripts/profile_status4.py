import asyncio, os, sys, time
sys.path.insert(0, os.path.join(os.environ["PREFIX"], "lib/hermes-agent/app"))
os.environ.setdefault("HERMES_HOME", os.environ["HOME"] + "/.hermes")

async def main():
    from hermes_cli.web_routers import status as S
    from hermes_cli.web_server import _GATEWAY_HEALTH_URL
    print("gateway health url:", _GATEWAY_HEALTH_URL)

    async def t(name, coro_fn):
        a = time.perf_counter()
        try:
            r = await coro_fn()
        except Exception as e:
            r = f"ERR {type(e).__name__} {e}"
        print(f"  {name:44s} {(time.perf_counter()-a)*1000:8.1f} ms  {str(r)[:50]}")
        return r

    # cache harusnya memukul
    await t("_cached_local_reads (1)", S._cached_local_reads)
    await t("_cached_local_reads (2)", S._cached_local_reads)
    await t("_cached_active_sessions (1)", S._cached_active_sessions)
    await t("_cached_active_sessions (2)", S._cached_active_sessions)
    await t("_cached_pressure (1)", lambda: S._cached_pressure(None))
    await t("_cached_pressure (2)", lambda: S._cached_pressure(None))
    await t("topology cached", lambda: S.run_in_threadpool(S._collect_profile_gateway_topology_cached))
    gw = await t("_resolve_gateway_status", lambda: S._resolve_gateway_status(None, _GATEWAY_HEALTH_URL))
    await t("_component_health", lambda: S._component_health(gw))
    await t("get_install_id", lambda: S.run_in_threadpool(S.get_install_id))
    from hermes_cli.shared_profile_warning import shared_profile_warning
    await t("shared_profile_warning", lambda: S.run_in_threadpool(shared_profile_warning))
    await t("_auth_gate_status", lambda: S.run_in_threadpool(S._auth_gate_status))
    await t("_resolve_restart_drain_timeout", lambda: S.run_in_threadpool(S._resolve_restart_drain_timeout))

asyncio.run(main())