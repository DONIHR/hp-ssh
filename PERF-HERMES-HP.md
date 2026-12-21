# Optimasi /api/status Hermes di HP (2026-12-22)

## Gejala
Dashboard webapp "checking backend" lama. Diukur lokal: /api/status ~1,5 s per poll.

## Akar masalah (profiling per bagian, run_in_threadpool)
| Bagian | Sebelum |
|---|---|
| _status_local_reads | 9.388 s (cold) / 400 ms |
| _load_configured_gateway_platforms | 5.450 s (load_gateway_config() discovery) |
| _resolve_gateway_status | 2,8-5,1 s (liveness ladder) |
| _status_active_sessions | 287 ms |
| _advisory_pressure | 762 ms -> 31 ms |

## Perbaikan (patch di hermes_cli/web_routers/status.py, backup .bak-perf*)
- cache TTL 15 s: _status_local_reads, _status_active_sessions, _advisory_pressure
- cache TTL 5 s: _resolve_gateway_status (liveness)
- cache TTL 30 s: _resolve_restart_drain_timeout
- cache TTL 10 s: _load_configured_gateway_platforms (also in gateway/status.py)

## Hasil
/api/status lokal: cold 8,2 s (startup) -> warm **13-16 ms**
Publik hermes.dnstoreid.com/api/status: 5,96 s (cold) -> 0,6-0,7 s (warm, cache miss tiap 5-15 s)

## Catatan
- Semua layanan: dnstoreid.com 200 · api.dnstoreid.tech 200 · hermes 302 · rout 307 · mail 302 · cmd 403 · hp 401 · bot 200
- Gateway harus restart manual setelah patch: bash ~/bin/gw_restart_perf.sh (butuh ~60 s sampai stabil; tunnel 530 selama restart)
