#!/data/data/com.termux/files/usr/bin/bash
# ══════════════════════════════════════════════════════════════════════
#  fix-curl.sh — perbaiki curl Termux yang error "cannot locate symbol"
#
#  Gejala:
#    CANNOT LINK EXECUTABLE "curl": cannot locate symbol
#    "SSL_set_quic_tls_early_data_enabled" referenced by ".../libcurl.so"
#
#  Sebab: paket libcurl sudah versi baru, tapi paket openssl masih lama,
#         sehingga simbol SSL yang diminta belum tersedia.
#
#  Pakai:  bash fix-curl.sh
# ══════════════════════════════════════════════════════════════════════
set -u

if [ -t 1 ]; then
  OK=$'\033[1;32m'; ER=$'\033[1;31m'; IN=$'\033[1;36m'; WR=$'\033[1;33m'; EN=$'\033[0m'
else
  OK=""; ER=""; IN=""; WR=""; EN=""
fi
ok(){   printf '%s  ✔%s %s\n' "$OK" "$EN" "$*"; }
info(){ printf '%s  →%s %s\n' "$IN" "$EN" "$*"; }
warn(){ printf '%s  !%s %s\n' "$WR" "$EN" "$*"; }
err(){  printf '%s  ✘%s %s\n' "$ER" "$EN" "$*"; }

[ -d "/data/data/com.termux" ] || { err "Jalankan ini di Termux."; exit 1; }

curl_ok(){
  curl --version >/dev/null 2>&1
}

echo "  ── fix-curl ──────────────────────────────────"

# 0. sudah sehat?
if curl_ok; then
  ok "curl sudah normal: $(curl --version 2>/dev/null | head -1)"
  exit 0
fi

err "curl rusak: $(curl --version 2>&1 | head -1)"
echo

# 1. perbarui indeks. apt pakai GnuTLS, jadi tetap jalan walau libcurl rusak.
info "memperbarui indeks paket (apt memakai GnuTLS, aman)…"
apt update 2>&1 | tail -3

# 2. pasang ulang openssl -> menyediakan simbol SSL yang hilang
info "memasang ulang openssl…"
# PIPESTATUS: tanpa ini kegagalan apt tertutup oleh 'tail' dan fallback tak jalan
apt install -y --reinstall openssl 2>&1 | tail -4
APTRC=${PIPESTATUS[0]}
if [ "$APTRC" -eq 0 ]; then
  :
else
  warn "cara apt gagal (kode $APTRC), mencoba unduh manual…"
  DL=$(mktemp -d /tmp/openssl-fix.XXXXXX) || { err "tidak bisa membuat direktori sementara"; exit 1; }
  cd "$DL" || exit 1
  if apt download openssl 2>&1 | tail -2; then
    # nama berkas memakai titik dua versi, mis. openssl_1:3.6.5_aarch64.deb
    DEB=$(ls -1 openssl_*.deb 2>/dev/null | head -1)
    if [ -n "$DEB" ]; then
      info "memasang $DEB…"
      dpkg -i "$DEB" 2>&1 | tail -3
      apt install -yf 2>&1 | tail -3
    else
      err "berkas .deb tidak ditemukan setelah diunduh"
    fi
  else
    err "apt download juga gagal — periksa koneksi internet"
  fi
fi

# 3. verifikasi
echo
if curl_ok; then
  ok "BERHASIL — $(curl --version 2>/dev/null | head -1)"
  echo
  info "lanjutkan instalasi:"
  echo "       curl -sL https://raw.githubusercontent.com/DONIHR/hp-ssh/main/setup.sh -o setup.sh"
  echo "       bash setup.sh"
  exit 0
fi

err "curl masih bermasalah:"
curl --version 2>&1 | head -2
echo
warn "coba langkah manual ini, lalu jalankan ulang skrip ini:"
cat <<'EOF'
       pkg update -y
       pkg upgrade -y
       apt install --reinstall openssl libcurl curl
EOF
echo
warn "kalau masih gagal, cek paket yang tertinggal:"
cat <<'EOF'
       pkg list-installed | grep -E "openssl|curl"
       apt install -f
EOF
exit 1
