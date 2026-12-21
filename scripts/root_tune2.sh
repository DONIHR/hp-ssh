#!/data/data/com.termux/files/usr/bin/bash
# root_tune.sh — optimasi root-only untuk layanan HP. Idempoten; dipanggil watchdog.
Q="${1:-}"
su -c 'id' >/dev/null 2>&1 || { [ "$Q" = quiet ] || echo "root belum aktif"; exit 0; }

# 1) phantom-process killer
su -c 'settings put global settings_enable_monitor_phantom_procs false' 2>/dev/null
su -c 'settings put global settings_enable_monitor_phantom_procs_global false' 2>/dev/null

# 2) baterai: whitelist Termux
su -c 'cmd deviceidle whitelist +com.termux' >/dev/null 2>&1
su -c 'cmd deviceidle whitelist +com.termux.api' >/dev/null 2>&1

# 3) lindungi proses inti dari LMK + prioritas
for pat in 'gateway run' '9router -p 20128' 'node src/index.js' 'node src/server.js' 'cloudflared tunnel' 'ttyd' 'hp-agent'; do
  for p in $(pgrep -f "$pat" 2>/dev/null); do
    su -c "echo -1000 > /proc/$p/oom_score_adj" 2>/dev/null
    su -c "renice -n -5 -p $p" >/dev/null 2>&1
  done
done

# 4) CPU big core (4-7): ramp lebih cepat, min freq 825 MHz
for c in 4 5 6 7; do
  su -c "echo 40000 > /sys/devices/system/cpu/cpu$c/cpufreq/schedutil/down_rate_limit_us" 2>/dev/null
  su -c "echo 825000 > /sys/devices/system/cpu/cpu$c/cpufreq/scaling_min_freq" 2>/dev/null
done

[ "$Q" = quiet ] && exit 0
echo "phantom=$(su -c 'settings get global settings_enable_monitor_phantom_procs' 2>/dev/null)"
echo "wl=$(su -c 'cmd deviceidle whitelist' 2>/dev/null | grep -c termux)"
echo "protected=$(pgrep -f 'gateway run|9router -p 20128|node src/index.js' 2>/dev/null | wc -l)"
echo "big_min=$(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_min_freq 2>/dev/null) down_rate=$(cat /sys/devices/system/cpu/cpu4/cpufreq/schedutil/down_rate_limit_us 2>/dev/null)"