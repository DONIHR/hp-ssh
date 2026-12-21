#!/data/data/com.termux/files/usr/bin/bash
# net_tune.sh — tuning jaringan + CPU ringan, butuh root. Idempoten.
Q="${1:-}"
su -c 'id' >/dev/null 2>&1 || { [ "$Q" = quiet ] || echo "butuh root"; exit 0; }

# --- TCP / buffer ---
su -c 'sysctl -w net.core.rmem_max=8388608 >/dev/null 2>&1
sysctl -w net.core.wmem_max=8388608 >/dev/null 2>&1
sysctl -w net.ipv4.tcp_rmem="4096 87380 6291456" >/dev/null 2>&1
sysctl -w net.ipv4.tcp_wmem="4096 65536 4194304" >/dev/null 2>&1
sysctl -w net.ipv4.tcp_fastopen=3 >/dev/null 2>&1
sysctl -w net.ipv4.tcp_slow_start_after_idle=0 >/dev/null 2>&1
sysctl -w net.ipv4.tcp_mtu_probing=1 >/dev/null 2>&1
sysctl -w net.core.netdev_max_backlog=5000 >/dev/null 2>&1
sysctl -w net.ipv4.tcp_congestion_control=cubic >/dev/null 2>&1'

# --- Wi-Fi: matikan power save (jitter turun) + scan throttle ---
su -c 'iw dev wlan0 set power_save off' >/dev/null 2>&1
su -c 'settings put global wifi_scan_throttle_enabled 0' >/dev/null 2>&1
su -c 'settings put global wifi_wakeup_enabled 0' >/dev/null 2>&1

[ "$Q" = quiet ] || {
  echo "cc=$(su -c 'sysctl -n net.ipv4.tcp_congestion_control' 2>/dev/null) rmem_max=$(su -c 'sysctl -n net.core.rmem_max' 2>/dev/null) fastopen=$(su -c 'sysctl -n net.ipv4.tcp_fastopen' 2>/dev/null)"
  echo "wifi_powersave=$(su -c 'iw dev wlan0 get power_save' 2>/dev/null | tr -d '\n')"
}