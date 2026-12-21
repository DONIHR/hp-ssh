#!/system/bin/sh
# Disable third-party RRO overlays that crash SystemUI on this Samsung-10 vendor GSI.
# (cmd overlay disable is runtime-only; this makes it persistent across reboots.)
for o in \
  com.iron.pitchblacksystem \
  com.iron.pitchblacksystemui \
  com.iron.pitchblacksettings \
  com.krypton.overlay.systemui.navbar.gestural \
  com.tenx.systemui.wifibar_d \
  com.google.android.apps.nexuslauncher.custom.overlay ; do
  cmd overlay disable "$o" >/dev/null 2>&1
done
