#!/bin/bash
for k in ro.product.manufacturer ro.product.model ro.product.device ro.product.cpu.abi ro.build.version.release ro.build.version.sdk ro.build.display.id ro.build.fingerprint ro.boot.verifiedbootstate ro.boot.flash.locked ro.boot.vbmeta.device_state ro.boot.hardware ro.product.first_api_level; do
  printf "%-32s %s\n" "$k" "$(getprop $k 2>/dev/null)"
done
echo "-- pm magisk: $(pm list packages 2>/dev/null | grep -iE 'magisk|topjohnwu|kernelsu|apatch' | tr '\n' ' ')"
echo "-- file magisk di storage:"; ls -la /sdcard/Download 2>/dev/null | grep -iE 'magisk|boot|patched|img' | head -6
ls -la /sdcard 2>/dev/null | grep -iE 'magisk|boot|img' | head -5
echo "-- kernel: $(uname -r)"
echo "-- slot: $(getprop ro.boot.slot_suffix)"
echo "-- unlocked?: $(getprop ro.boot.flash.locked) (1=locked 0=unlocked)"