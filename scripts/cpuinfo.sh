#!/bin/bash
echo "== core & frekuensi max =="
for c in /sys/devices/system/cpu/cpu[0-9]*; do
  n=${c##*/cpu}
  m=$(cat $c/cpufreq/cpuinfo_max_freq 2>/dev/null)
  cur=$(cat $c/cpufreq/scaling_cur_freq 2>/dev/null)
  [ -n "$m" ] && echo "  cpu$n max=$(($m/1000))MHz cur=$((${cur:-0}/1000))MHz"
done
echo "== izin CPU proses Termux (Cpus_allowed_list) =="
grep -E "Cpus_allowed_list|Mems_allowed_list" /proc/self/status
echo "== cgroup =="
cat /proc/self/cgroup 2>/dev/null | head -5
echo "== cpu.shares (cgroup v1) / cpu.weight =="
for f in /dev/cpuset/background/cpus /dev/cpuset/top-app/cpus /sys/fs/cgroup/cpuset/cpuset.cpus; do [ -r "$f" ] && echo "  $f = $(cat $f)"; done
echo "== thermal =="
for z in /sys/class/thermal/thermal_zone*/temp; do [ -r "$z" ] && printf "%s=%s " "${z##*/thermal_zone}" "$(cat $z)"; done; echo
echo "== governor =="
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null
echo "== taskset =="; command -v taskset || echo "tidak ada"