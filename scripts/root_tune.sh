#!/data/data/com.termux/files/usr/bin/bash
# root_tune.sh — optimasi hanya-bisa-dengan-root untuk layanan HP.
# Dipanggil dari watchdog (tiap putaran) dan boot.
Q="${1:-}"
su -c 'id' >/dev/null 2>&1 || { [ "$Q" = quiet ] || echo "root belum aktif"; exit 0; }

# 1) matikan phantom-process killer (Android 12+ membunuh anak Termux)
su -c 'settings put global settings_enable_monitor_phantom_procs false' 2>/dev/null
su -c 'settings put global settings_enable_monitor_phantom_procs_global false' 2>/dev/null

# 2) Termux bebas dari battery optimization
su -c 'cmd deviceidle whitelist +com.termux' >/dev/null 2>&1
su -c 'cmd deviceidle whitelist +com.termux.api' >/dev/null 2>&1

# 3) lindungi proses penting dari LMK + naikkan prioritas
for pat in 'gateway run' '9router -p 20128' 'node src/index.js' 'node src/server.js' 'cloudflared tunnel' 'ttyd' 'hp-agent'; do
  for p in $(pgrep -f "$pat"); do
    su -c "echo -1000 > /proc/$p/oom_score_adj" 2>/dev/null
    su -c "renice -n -5 -p $p" >/dev/null 2>&1
  done
done

[ "$Q" = quiet ] || {
  echo "phantom_procs=$(su -c 'settings get global settings_enable_monitor_phantom_procs' 2>/dev/null)"
  echo "termux_whitelist=$(su -c 'cmd deviceidle whitelist' 2>/dev/null | grep -c termux)"
  echo "proses terlindungi: $(pgrep -f 'gateway run|9router -p 20128|node src/index.js' | wc -l)"
}