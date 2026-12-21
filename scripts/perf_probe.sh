#!/bin/bash
echo "== governor tersedia =="; cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_available_governors 2>/dev/null
echo "gov cpu0=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null) cpu4=$(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor 2>/dev/null)"
echo "min cpu0=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_min_freq 2>/dev/null) cpu4=$(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_min_freq 2>/dev/null)"
echo "== schedtune/stune =="; ls -d /dev/stune/* 2>/dev/null | head -5; for f in /dev/stune/*/schedtune.boost; do [ -r "$f" ] && echo "  $f=$(cat $f)"; done 2>/dev/null
echo "== tcp =="; sysctl net.ipv4.tcp_congestion_control net.core.rmem_max net.core.wmem_max net.ipv4.tcp_fastopen 2>/dev/null
echo "== bbr tersedia: $(sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null)"
echo "== wifi =="; command -v iw >/dev/null && { su -c 'iw dev wlan0 link' 2>/dev/null | head -8; su -c 'iw dev wlan0 get power_save' 2>/dev/null; } || echo "iw tidak ada"
echo "== thermal trip =="; for z in /sys/class/thermal/thermal_zone*/; do t=$(cat $z/type 2>/dev/null); [ -n "$t" ] && echo "  $t=$(cat $z/temp 2>/dev/null)"; done | head -5