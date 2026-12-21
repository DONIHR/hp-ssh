#!/bin/bash
set -u
echo "== sebelum: $(df -h /data/user/0 | awk 'NR==2{print $3" digunakan, "$4" sisa"}')"
echo "== hapus proot ubuntu (2.3G, tak dipakai) =="
command -v proot-distro >/dev/null && proot-distro remove ubuntu >/dev/null 2>&1 && echo "proot ubuntu dihapus"
echo "== hapus backup & tarball =="
rm -rf "$HOME/.hermes-bak-canary" "$PREFIX/lib/hermes-agent/app.bak-canary" "$HOME/bot-bak-vps" "$HOME/.9router-proot-bak"
rm -f "$HOME/hermes-state.tgz" "$HOME/hermes-app-0.23.5.tgz" "$HOME/bot-migrate.tgz" "$HOME/final-sync.tgz" "$HOME/9r-data.tgz" "$HOME/hermes-env.tgz" "$HOME/dnmail.tgz"
rm -rf "$HOME/.hermes/pre-final-bak"
echo "== bersihkan cache & log =="
rm -rf "$HOME/.hermes/cache"/* 2>/dev/null
rm -f "$HOME"/npm9r*.log "$HOME/webapp-build.log" "$HOME"/dl-*.log "$HOME/router-run.log" "$HOME/9r*.log" "$HOME/bot-run.log.1" 2>/dev/null
: > "$HOME/router-termux.log" 2>/dev/null || true
echo "== sesudah =="
df -h /data/user/0 | tail -1
du -sh "$HOME/.hermes" "$HOME/.9router" "$HOME/bot" 2>/dev/null