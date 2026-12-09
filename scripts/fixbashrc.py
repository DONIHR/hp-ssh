import base64, pathlib
p = pathlib.Path.home() / ".bashrc"
lines = [l for l in p.read_text().splitlines() if "HP_AUTOSTART" not in l and "hp-autostart" not in l]
add = ('# hp-autostart: pulihkan layanan saat Termux dibuka\n'
       'if [ -z "$HP_AUTOSTART" ]; then export HP_AUTOSTART=1; '
       '[ -x "$HOME/bin/watchdog.sh" ] && bash "$HOME/bin/watchdog.sh" ensure >/dev/null 2>&1; fi\n')
p.write_text("\n".join(lines).rstrip() + "\n\n" + add)
print("ok", len(p.read_text()))
