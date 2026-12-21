#!/bin/bash
echo "-- magisk app: $(pm list packages -f 2>/dev/null | grep -i magisk)"
echo "-- su ada?: $(command -v su || echo tidak)"
su -c id 2>&1 | head -2
magisk -v 2>&1 | head -2
magisk -V 2>&1 | head -2
echo "-- props ROM:"
for k in ro.build.flavor ro.build.version.security_patch ro.build.host ro.system.build.version.incremental ro.lineage.version ro.modversion ro.custom.build.version ro.boot.bootloader ro.boot.warranty_bit ro.warranty_bit ro.oem_unlock_supported ro.boot.rp1 ro.boot.rp2; do printf "  %-34s %s\n" "$k" "$(getprop $k 2>/dev/null)"; done
echo "-- radio/build: $(getprop gsm.version.baseband)"
echo "-- /proc/version: $(cat /proc/version 2>/dev/null | cut -c1-110)"
echo "-- /sys/fs: selinux $(getenforce 2>/dev/null || cat /sys/fs/selinux/enforce 2>/dev/null)"
echo "-- partisi boot:"; ls -la /dev/block/by-name/boot 2>/dev/null; cat /proc/partitions 2>/dev/null | grep -i boot | head -3
echo "-- recovery:"; ls -la /dev/block/by-name/recovery 2>/dev/null | head -2