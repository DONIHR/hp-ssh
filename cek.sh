#!/data/data/com.termux/files/usr/bin/bash
# ══════════════════════════════════════════════════════════════════════
#  cek.sh — diagnosa cepat kenapa HP-SSH gagal
#  Pakai: bash cek.sh
#  Kirim seluruh outputnya ke admin kalau ada yang salah.
# ══════════════════════════════════════════════════════════════════════
echo "════════ DIAGNOSA HP-SSH ════════"
echo "waktu   : $(date)"
echo "arsitektur: $(uname -m)"
echo "Termux  : $([ -d /data/data/com.termux ] && echo ya || echo TIDAK)"
echo

echo "── 1. paket Termux ──"
for p in openssh proot-distro autossh sshpass curl git; do
  v=$(dpkg -s "$p" 2>/dev/null | awk '/^Version:/{print $2}')
  printf '  %-14s %s\n' "$p" "${v:-TIDAK ADA}"
done
echo "  proot-distro: $(proot-distro --version 2>/dev/null | head -1)"
echo

echo "── 2. curl sehat? ──"
curl --version >/dev/null 2>&1 && echo "  ✔ $(curl --version | head -1)" \
  || echo "  ✘ RUSAK: $(curl --version 2>&1 | head -1)"
echo

echo "── 3. lokasi rootfs (INI YANG SERING SALAH) ──"
PRD="$PREFIX/var/lib/proot-distro"
echo "  base: $PRD"
echo "  layout BARU (containers):"
ls -d "$PRD"/containers/*/rootfs 2>/dev/null | sed 's/^/     /' || echo "     (tidak ada)"
echo "  layout LAMA (installed-rootfs):"
ls -d "$PRD"/installed-rootfs/* 2>/dev/null | sed 's/^/     /' || echo "     (tidak ada)"
echo
echo "  daftar proot-distro:"
proot-distro list 2>/dev/null | head -20 | sed 's/^/     /'
echo

echo "── 4. isi rootfs ubuntu ──"
RD=""
for c in "$PRD/containers/ubuntu/rootfs" "$PRD/installed-rootfs/ubuntu"; do
  [ -d "$c" ] && { RD="$c"; break; }
done
if [ -n "$RD" ]; then
  echo "  dipakai: $RD"
  echo "  os-release: $(grep -m1 PRETTY_NAME "$RD/etc/os-release" 2>/dev/null | cut -d'"' -f2)"
  echo "  /usr/sbin/sshd: $([ -x "$RD/usr/sbin/sshd" ] && echo ADA || echo TIDAK ADA)"
  echo "  /etc/ssh: $([ -d "$RD/etc/ssh" ] && echo ADA || echo TIDAK ADA)"
  echo "  sshd_hp.conf: $([ -f "$RD/etc/ssh/sshd_hp.conf" ] && echo "$(wc -c < "$RD/etc/ssh/sshd_hp.conf") bytes" || echo TIDAK ADA)"
  echo "  sshd_config:  $([ -f "$RD/etc/ssh/sshd_config" ] && echo ADA || echo TIDAK ADA)"
  echo "  user sshd (privsep): $(grep -c '^sshd:' "$RD/etc/passwd" 2>/dev/null)"
  echo "  --- 5 baris pertama sshd_hp.conf ---"
  head -5 "$RD/etc/ssh/sshd_hp.conf" 2>/dev/null | sed 's/^/     /'
else
  echo "  ✘ rootfs ubuntu TIDAK DITEMUKAN di kedua layout"
fi
echo

echo "── 5. service di HP ini ──"
for f in sshd tunnel; do
  if [ -f "$HOME/.hp-ssh/$f.pid" ]; then
    p=$(cat "$HOME/.hp-ssh/$f.pid" 2>/dev/null)
    if [ -n "$p" ] && [ -d "/proc/$p" ]; then echo "  $f: HIDUP (pid $p)"
    else echo "  $f: pid file ada tapi proses mati"; fi
  else echo "  $f: tidak jalan"; fi
done
echo -n "  port 8022 lokal: "
(exec 3<>/dev/tcp/127.0.0.1/8022) 2>/dev/null && { echo "TERBUKA"; exec 3<&-; } || echo "tertutup"
echo

echo "── 6. kunci tunnel ──"
if [ -f "$HOME/.hp-ssh/tunnel_key.pub" ]; then
  echo "  public key (kirim ke admin):"
  sed 's/^/     /' "$HOME/.hp-ssh/tunnel_key.pub"
else
  echo "  ✘ belum dibuat"
fi
echo

echo "── 7. log terakhir ──"
tail -15 "$HOME/.hp-ssh/hp.log" 2>/dev/null | sed 's/^/  /' || echo "  (belum ada log)"
echo
echo "════════ SELESAI ════════"
