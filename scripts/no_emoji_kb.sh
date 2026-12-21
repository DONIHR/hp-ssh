#!/bin/bash
set -u
F="$HOME/bot/src/bot-navigation.js"
cp -a "$F" "$F.bak-noemoji"
python3 - "$F" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p).read()

# 1) keyboard bawah: buang emoji di label tombol
s = s.replace("['🏠 Beranda', '🛒 Toko', '🧠 Model']", "['Beranda', 'Toko', 'Model']")
s = s.replace("['💳 Dompet', '✦ Lainnya']", "['Dompet', 'Lainnya']")
s = s.replace("rows.push(['⚙️ Admin'])", "rows.push(['Admin'])")
s = s.replace("[['🧠 Model', '📖 Docs'], ['❓ Bantuan']]", "[['Model', 'Docs'], ['Bantuan']]")

# 2) label map di bot.js harus cocok dengan teks tombol
B = p.rsplit('/', 1)[0] + '/bot.js'
b = open(B).read()
old_map = "{ '🏠 Beranda': 'home', '🛒 Toko': 'shop', '🧠 Model': 'models', '👤 Profil': 'profile', '💳 Dompet': 'profile', '✦ Lainnya': 'more', '📈 Monitor': 'monitor', '🔑 API Key': 'key', '💰 Saldo': 'balance', '🕘 Riwayat': 'history', '📖 Docs': 'docs', '🧰 Tools': 'tools', '❓ Bantuan': 'help', '🎁 Bonus': 'bonus', '⚙️ Admin': 'admin' }"
new_map = "{ 'Beranda': 'home', 'Toko': 'shop', 'Model': 'models', 'Profil': 'profile', 'Dompet': 'profile', 'Lainnya': 'more', 'Monitor': 'monitor', 'API Key': 'key', 'Saldo': 'balance', 'Riwayat': 'history', 'Docs': 'docs', 'Tools': 'tools', 'Bantuan': 'help', 'Bonus': 'bonus', 'Admin': 'admin' }"
if old_map in b:
    b = b.replace(old_map, new_map)
    open(B, 'w').write(b)
    print('label map diperbarui')
else:
    # fallback: rebuild map dari isi kurung kurawal
    m = re.search(r"const labels = \{([^}]*)\}", b)
    if m:
        pairs = re.findall(r"'([^']+)'\s*:\s*'([^']+)'", m.group(1))
        stripped = ", ".join(f"'{re.sub(r'[^\w\s]', '', k).strip()}': '{v}'" for k, v in pairs)
        b = b[:m.start()] + "const labels = { " + stripped + " }" + b[m.end():]
        open(B, 'w').write(b)
        print('label map dibangun ulang:', stripped[:80])
    else:
        print('PERINGATAN: label map tidak ketemu')
open(p, 'w').write(s)
print('keyboard tanpa emoji')
PY
node --check "$F" && node --check "$HOME/bot/src/bot.js" && echo "sintaks OK"
grep -n "labels = " "$HOME/bot/src/bot.js" | cut -c1-160
grep -n "Beranda" "$F" | head -3