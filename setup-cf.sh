#!/data/data/com.termux/files/usr/bin/bash
# HP-VPS Cloudflare Tunnel installer (Termux) - terminal web, tanpa relay VPS.
# Idempoten: aman dijalankan ulang. Tidak menyimpan token di repo/skrip.
set -Eeuo pipefail

VERSION="2026.06.09-cf4"
BASE="$HOME/hp-vps"
DISTRO="ubuntu"
PORT="7681"
LOG="$BASE/hp-vps.log"
TTYD_PID="$BASE/ttyd.pid"
CF_PID="$BASE/cloudflared.pid"
TOKEN_FILE="$BASE/tunnel.token"
CREDS_FILE="$BASE/web.creds"
BOOT="$HOME/.termux/boot/hp-vps-boot.sh"

msg(){ printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
warn(){ printf '[PERINGATAN] %s\n' "$*" >&2; }
have(){ command -v "$1" >/dev/null 2>&1; }

diagnosa(){
  set +e
  echo "========== DIAGNOSA HP-VPS CF =========="
  echo "versi_script=$VERSION"
  echo "tanggal=$(date -Is 2>/dev/null || date)"
  echo "uname=$(uname -a 2>/dev/null)"
  echo "prefix=${PREFIX:-} home=$HOME"
  echo "-- paket --"
  for p in cloudflared ttyd curl openssl proot-distro ssh openssh; do
    if command -v "$p" >/dev/null 2>&1; then printf '  %s: ada (%s)\n' "$p" "$(command -v "$p")"; else printf '  %s: TIDAK ADA\n' "$p"; fi
  done
  echo "-- berkas --"
  for f in "$TOKEN_FILE" "$CREDS_FILE" "$TTYD_PID" "$CF_PID" "$BOOT" "$LOG"; do
    if [ -e "$f" ]; then printf '  %s ada size=%s perm=%s\n' "$f" "$(wc -c < "$f" 2>/dev/null || echo ?)" "$(ls -ld "$f" 2>/dev/null | awk '{print $1}')"; else printf '  %s TIDAK ADA\n' "$f"; fi
  done
  echo "-- proses/port --"
  (ss -ltnp 2>/dev/null || netstat -ltnp 2>/dev/null || busybox netstat -ltnp 2>/dev/null) | grep ":$PORT" || echo "  port $PORT tidak listen"
  for pf in "$TTYD_PID" "$CF_PID"; do
    if [ -f "$pf" ]; then pid=$(cat "$pf" 2>/dev/null||true); echo "  pidfile $pf => $pid"; [ -n "${pid:-}" ] && [ -d "/proc/$pid" ] && tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null && echo; fi
  done
  echo "-- log (40 baris akhir) --"
  tail -n 40 "$LOG" 2>/dev/null || echo "  (belum ada log)"
  echo "========================================="
}

die(){ echo; echo "[GAGAL] $*" >&2; diagnosa; exit 1; }
trap 'rc=$?; [ $rc -eq 0 ] || { echo "[GAGAL] perintah gagal (exit $rc) di baris $LINENO" >&2; diagnosa; }; exit $rc' ERR

cmd_of(){
  local pid="$1"
  [ -r "/proc/$pid/cmdline" ] || return 1
  local out= c
  while IFS= read -r -d '' c; do out+="$c "; done < "/proc/$pid/cmdline" 2>/dev/null || true
  [ -n "$out" ] && printf '%s' "$out"
}

pid_alive_match(){
  local pf="$1" pat="$2" pid
  [ -f "$pf" ] || return 1
  pid=$(cat "$pf" 2>/dev/null || true)
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  [ -d "/proc/$pid" ] || return 1
  cmd_of "$pid" | grep -Fq "$pat"
}

kill_tree(){
  local pid="$1" sig="${2:-TERM}" child
  case "$pid" in ''|*[!0-9]*) return 0 ;; esac
  [ -d "/proc/$pid" ] || return 0
  if [ -r "/proc/$pid/task/$pid/children" ]; then
    for child in $(cat "/proc/$pid/task/$pid/children" 2>/dev/null); do
      kill_tree "$child" "$sig"
    done
  fi
  kill "-$sig" "$pid" 2>/dev/null || true
}

port_open(){
  local p="$1"
  (echo >/dev/tcp/127.0.0.1/"$p") >/dev/null 2>&1
}

wait_port(){
  local p="$1" n="${2:-20}" i
  for i in $(seq 1 "$n"); do
    port_open "$p" && return 0
    sleep 1
  done
  return 1
}

rootfs_dir(){
  local base="$PREFIX/var/lib/proot-distro"
  local baru="$base/installed-rootfs/$DISTRO"
  local lama="$base/dlcache/..//installed-rootfs/$DISTRO" # not used
  local c
  for c in "$base/installed-rootfs/$DISTRO" "$base/containers/$DISTRO/rootfs"; do
    [ -f "$c/etc/os-release" ] && { printf '%s' "$c"; return 0; }
  done
  for c in "$base/installed-rootfs/$DISTRO" "$base/containers/$DISTRO/rootfs"; do
    [ -d "$c/bin" ] && { printf '%s' "$c"; return 0; }
  done
  printf '%s' "$base/installed-rootfs/$DISTRO"
}

need_pkg(){
  local miss=()
  local p
  for p in "$@"; do
    have "$p" || miss+=("$p")
  done
  if [ ${#miss[@]} -eq 0 ]; then
    msg "Paket sudah ada: $* (dilewati)"
    return 0
  fi
  msg "Pasang paket: ${miss[*]}"
  pkg update -y >/dev/null 2>&1 || pkg update -y || true
  pkg install -y "${miss[@]}" || die "gagal memasang paket: ${miss[*]}"
}

ensure_termux_storage_hint(){ :; }

step_clean(){
  msg "Bersih-bersih proses lama HP-VPS (hanya milik HP-VPS ini)"
  local pf pid
  for pf in "$TTYD_PID" "$CF_PID"; do
    if [ -f "$pf" ]; then
      pid=$(cat "$pf" 2>/dev/null || true)
      if [ -n "${pid:-}" ]; then
        if [ -d "/proc/$pid" ]; then
          local c; c=$(cmd_of "$pid" || true)
          if echo "$c" | grep -Fq "$BASE"; then
            msg "Hentikan proses lama pid=$pid ($pf)"
            kill_tree "$pid" TERM; sleep 1; kill_tree "$pid" KILL || true
          else
            msg "PID $pid bukan milik HP-VPS ini, dilewati"
          fi
        fi
      fi
      rm -f "$pf"
    fi
  done
  # sapu yatim yang jelas milik kita saja (cmdline memuat BASE)
  local p cmd
  for p in /proc/[0-9]*/cmdline; do
    [ -r "$p" ] || continue
    cmd=$(tr '\0' ' ' < "$p" 2>/dev/null || true)
    case "$cmd" in
      *"$BASE"*"ttyd"*|*"$BASE"*"cloudflared"*)
        local pid="${p#/proc/}"; pid="${pid%%/*}"
        [ "$pid" = "$$" ] && continue
        msg "Hentikan sisa proses pid=$pid"
        kill_tree "$pid" TERM || true
        ;;
    esac
  done
  sleep 1
}

step_base(){
  msg "Siapkan direktori kerja $BASE"
  mkdir -p "$BASE" "$HOME/.termux/boot"
  chmod 700 "$BASE"
}

step_packages(){
  msg "Cek/pasang paket Termux"
  need_pkg curl openssl proot-distro
  # ttyd dan cloudflared nama paketnya persis ini di Termux
  if ! have ttyd; then msg "Pasang ttyd"; pkg install -y ttyd || die "gagal pasang ttyd"; else msg "ttyd sudah ada, dilewati"; fi
  if ! have cloudflared; then msg "Pasang cloudflared"; pkg install -y cloudflared || die "gagal pasang cloudflared"; else msg "cloudflared sudah ada, dilewati"; fi
  # termux-api/wakelock opsional
  if have termux-wake-lock; then msg "termux-wake-lock tersedia"; else
    pkg install -y termux-tools >/dev/null 2>&1 || true
  fi
}

step_ubuntu(){
  local rd
  rd=$(rootfs_dir)
  if [ -f "$rd/etc/os-release" ]; then
    local name
    name=$(grep -m1 '^PRETTY_NAME=' "$rd/etc/os-release" 2>/dev/null | cut -d= -f2- | tr -d '"')
    msg "Ubuntu/proot sudah ada ($name), dilewati. rootfs=$rd"
    return 0
  fi
  msg "Pasang Ubuntu (proot-distro) - ini bisa beberapa menit"
  proot-distro install ubuntu || die "gagal install ubuntu (proot-distro)"
  rd=$(rootfs_dir)
  [ -f "$rd/etc/os-release" ] || die "rootfs ubuntu tidak ditemukan setelah install"
  msg "Ubuntu terpasang: $(grep -m1 '^PRETTY_NAME=' "$rd/etc/os-release" | cut -d= -f2- | tr -d '"')"
}

step_token(){
  if [ -s "$TOKEN_FILE" ]; then
    chmod 600 "$TOKEN_FILE"
    msg "Token tunnel sudah ada ($TOKEN_FILE), dilewati (hapus file itu jika mau ganti)"
    return 0
  fi
  echo
  echo "=== Token Cloudflare Tunnel ==="
  echo "Tempel token tunnel (dari Zero Trust > Tunnels > token). Input disembunyikan."
  echo "Token disimpan lokal di $TOKEN_FILE (chmod 600), tidak dikirim ke mana pun."
  local tok=""
  if [ -t 0 ]; then
    printf "Token: "
    stty -echo 2>/dev/null || true
    IFS= read -r tok || true
    stty echo 2>/dev/null || true
    echo
  else
    # non-interaktif: baca dari env
    tok="${TUNNEL_TOKEN:-}"
  fi
  # trim whitespace
  tok=$(printf '%s' "$tok" | tr -d '\r\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  if [ -z "$tok" ]; then
    die "token kosong. Jalankan ulang secara interaktif, atau set env TUNNEL_TOKEN=... bash setup.sh"
  fi
  # validasi ringan: token cloudflared biasanya base64/json eyJ...
  case "$tok" in
    *" "* ) warn "token mengandung spasi - pastikan yang ditempel hanya token" ;;
  esac
  umask 077
  printf '%s' "$tok" > "$TOKEN_FILE"
  chmod 600 "$TOKEN_FILE"
  msg "Token disimpan (chmod 600)."
}

step_password(){
  if [ -s "$CREDS_FILE" ]; then
    chmod 600 "$CREDS_FILE"
    msg "Password web sudah ada ($CREDS_FILE), dilewati (jalankan $BASE/pass.sh untuk ganti)"
    return 0
  fi
  echo
  echo "=== Password terminal web ==="
  echo "Set user/password untuk halaman terminal (browser)."
  local user="hp" pass="" pass2=""
  if [ -t 0 ]; then
    printf "Username [hp]: "
    IFS= read -r user || true
    user=${user:-hp}
    printf "Password baru: "
    stty -echo 2>/dev/null || true
    IFS= read -r pass || true
    stty echo 2>/dev/null || true
    echo
    printf "Ulangi password: "
    stty -echo 2>/dev/null || true
    IFS= read -r pass2 || true
    stty echo 2>/dev/null || true
    echo
  else
    user="${WEB_USER:-hp}"
    pass="${WEB_PASS:-}"
    pass2="$pass"
  fi
  [ -n "$pass" ] || die "password kosong"
  [ "$pass" = "$pass2" ] || die "password tidak sama"
  case "$user" in *:*|*' '*) die "username tidak boleh mengandung spasi atau ':'" ;; esac
  umask 077
  printf 'WEB_USER=%s\nWEB_PASS=%s\n' "$user" "$pass" > "$CREDS_FILE"
  chmod 600 "$CREDS_FILE"
  msg "Password web disimpan (chmod 600)."
}

write_start(){
  cat > "$BASE/start.sh" << 'START'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
BASE="$HOME/hp-vps"
PORT="7681"
LOG="$BASE/hp-vps.log"
TTYD_PID="$BASE/ttyd.pid"
CF_PID="$BASE/cloudflared.pid"
TOKEN_FILE="$BASE/tunnel.token"
CREDS_FILE="$BASE/web.creds"
DISTRO="ubuntu"

msg(){ printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
cmd_of(){ local pid="$1"; [ -r "/proc/$pid/cmdline" ] || return 1; local out= c; while IFS= read -r -d '' c; do out+="$c "; done < "/proc/$pid/cmdline" 2>/dev/null || true; [ -n "$out" ] && printf '%s' "$out"; }
pid_alive_match(){ local pf="$1" pat="$2" pid; [ -f "$pf" ] || return 1; pid=$(cat "$pf" 2>/dev/null||true); case "$pid" in ''|*[!0-9]*) return 1;; esac; [ -d "/proc/$pid" ] || return 1; cmd_of "$pid" | grep -Fq "$pat"; }
port_open(){ (echo >/dev/tcp/127.0.0.1/"$1") >/dev/null 2>&1; }
wait_port(){ local p="$1" n="${2:-20}" i; for i in $(seq 1 "$n"); do port_open "$p" && return 0; sleep 1; done; return 1; }
kill_tree(){ local pid="$1" sig="${2:-TERM}" child; case "$pid" in ''|*[!0-9]*) return 0;; esac; [ -d "/proc/$pid" ] || return 0; if [ -r "/proc/$pid/task/$pid/children" ]; then for child in $(cat "/proc/$pid/task/$pid/children" 2>/dev/null); do kill_tree "$child" "$sig"; done; fi; kill "-$sig" "$pid" 2>/dev/null || true; }
# bunuh proses yang cmdline-nya memuat SEMUA pola (kecuali diri sendiri)
kill_pat(){ local pat ok pid c p; for p in /proc/[0-9]*/cmdline; do [ -r "$p" ] || continue; c=$(tr '\0' ' ' <"$p" 2>/dev/null || true); [ -n "$c" ] || continue; ok=1; for pat in "$@"; do case "$c" in *"$pat"*) : ;; *) ok=0 ;; esac; done; [ "$ok" = 1 ] || continue; pid="${p#/proc/}"; pid="${pid%%/*}"; [ "$pid" = "$$" ] && continue; echo "    bunuh pemakai port lama pid=$pid: $c"; kill_tree "$pid" TERM; done; }

mkdir -p "$BASE"
touch "$LOG"
# wakelock (opsional)
if command -v termux-wake-lock >/dev/null 2>&1; then termux-wake-lock >/dev/null 2>&1 || true; fi

# start ttyd
if pid_alive_match "$TTYD_PID" "ttyd" && port_open "$PORT"; then
  msg "ttyd sudah jalan (pid $(cat "$TTYD_PID"))"
else
  rm -f "$TTYD_PID"
  # port mungkin dipegang ttyd dari instalasi lain (mis. ~/.hp-web). bersihkan dulu.
  if port_open "$PORT"; then
    msg "port $PORT sudah dipakai - bersihkan pemakai lama"
    kill_pat "ttyd"; kill_pat "proot-distro" "login"; sleep 2
    if port_open "$PORT"; then msg "port $PORT masih dipakai, coba lanjut (akan gagal bila tetap)"; fi
  fi
  if [ ! -s "$CREDS_FILE" ]; then echo "Kredensial web belum ada. Jalankan setup.sh / pass.sh" >&2; exit 1; fi
  # shellcheck disable=SC1090
  . "$CREDS_FILE"
  : "${WEB_USER:?}" "${WEB_PASS:?}"
  msg "Mulai ttyd di 127.0.0.1:$PORT ..."
  # -W wajib untuk ttyd >=1.7.4 (default read-only). ttyd menjalankan launcher yg selalu ada output.
  nohup ttyd -W -i 127.0.0.1 -p "$PORT" -c "${WEB_USER}:${WEB_PASS}" \
    "$BASE/shell.sh" >>"$LOG" 2>&1 &
  echo $! > "$TTYD_PID"
  if wait_port "$PORT" 20; then
    msg "ttyd listen (pid $(cat "$TTYD_PID"))"
  else
    echo "ttyd gagal listen di port $PORT. Log:" >&2
    tail -n 40 "$LOG" >&2 || true
    exit 1
  fi
  # pastikan tidak langsung mati setelah listen (command login gagal -> ttyd exit)
  sleep 2
  if ! pid_alive_match "$TTYD_PID" "ttyd" || ! port_open "$PORT"; then
    echo "ttyd mati setelah start (command login gagal?). Log:" >&2
    tail -n 60 "$LOG" >&2 || true
    exit 1
  fi
  msg "ttyd OK (pid $(cat "$TTYD_PID"))"
fi

# start cloudflared
if [ ! -s "$TOKEN_FILE" ]; then
  echo "Token tunnel belum ada ($TOKEN_FILE). Jalankan setup.sh" >&2
  exit 1
fi
if pid_alive_match "$CF_PID" "cloudflared"; then
  msg "cloudflared sudah jalan (pid $(cat "$CF_PID"))"
else
  rm -f "$CF_PID"
  msg "Mulai cloudflared tunnel ..."
  # paksa edge ipv4 agar tidak nyangkut di IPv6 yang sering bermasalah di jaringan seluler
  nohup cloudflared tunnel --no-autoupdate --edge-ip-version 4 run --token-file "$TOKEN_FILE" >>"$LOG" 2>&1 &
  echo $! > "$CF_PID"
  sleep 3
  if pid_alive_match "$CF_PID" "cloudflared"; then
    msg "cloudflared jalan (pid $(cat "$CF_PID"))"
  else
    echo "cloudflared gagal start. Lihat log: $LOG" >&2
    tail -n 30 "$LOG" >&2 || true
    exit 1
  fi
fi

# ringkasan
echo
echo "=== STATUS HP-VPS ==="
echo "ttyd       : $(pid_alive_match \"$TTYD_PID\" ttyd && echo \"HIDUP pid $(cat \"$TTYD_PID\")\" || echo \"MATI\")"
echo "cloudflared: $(pid_alive_match \"$CF_PID\" cloudflared && echo \"HIDUP pid $(cat \"$CF_PID\")\" || echo \"MATI\")"
echo "port lokal : $(port_open \"$PORT\" && echo \"127.0.0.1:$PORT terbuka\" || echo \"tertutup\")"
echo "log        : $LOG"
echo "catatan    : cek log untuk 'Registered tunnel connection' = tunnel terdaftar ke Cloudflare."
echo "             buka https://<subdomain-kamu> dari browser."
if ! pid_alive_match "$TTYD_PID" ttyd || ! port_open "$PORT"; then
  echo
  echo "[GAGAL] ttyd tidak hidup. Log terakhir:" >&2
  tail -n 60 "$LOG" >&2 || true
  exit 1
fi"
START
  chmod 700 "$BASE/start.sh"
}

write_stop(){
  cat > "$BASE/stop.sh" << 'STOP'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
BASE="$HOME/hp-vps"
TTYD_PID="$BASE/ttyd.pid"
CF_PID="$BASE/cloudflared.pid"
cmd_of(){ local pid="$1"; [ -r "/proc/$pid/cmdline" ] || return 1; local out= c; while IFS= read -r -d '' c; do out+="$c "; done < "/proc/$pid/cmdline" 2>/dev/null || true; [ -n "$out" ] && printf '%s' "$out"; }
kill_tree(){ local pid="$1" sig="${2:-TERM}" child; case "$pid" in ''|*[!0-9]*) return 0;; esac; [ -d "/proc/$pid" ] || return 0; if [ -r "/proc/$pid/task/$pid/children" ]; then for child in $(cat "/proc/$pid/task/$pid/children" 2>/dev/null); do kill_tree "$child" "$sig"; done; fi; kill "-$sig" "$pid" 2>/dev/null || true; }

stop_one(){
  local pf="$1" name="$2"
  if [ -f "$pf" ]; then
    local pid; pid=$(cat "$pf" 2>/dev/null||true)
    if [ -n "${pid:-}" ] && [ -d "/proc/$pid" ]; then
      local c; c=$(cmd_of "$pid" || true)
      if echo "$c" | grep -Fq "$BASE"; then
        echo "Hentikan $name pid=$pid"
        kill_tree "$pid" TERM; sleep 1; kill_tree "$pid" KILL || true
      else
        echo "PID $pid bukan milik HP-VPS, dilewati"
      fi
    fi
    rm -f "$pf"
  else
    echo "$name: tidak ada pidfile"
  fi
}
stop_one "$CF_PID" "cloudflared"
stop_one "$TTYD_PID" "ttyd"
# sapu sisa milik BASE saja
for p in /proc/[0-9]*/cmdline; do
  [ -r "$p" ] || continue
  cmd=$(tr '\0' ' ' < "$p" 2>/dev/null || true)
  case "$cmd" in
    *"$BASE"*"ttyd"*|*"$BASE"*"cloudflared"*)
      pid="${p#/proc/}"; pid="${pid%%/*}"; [ "$pid" = "$$" ] && continue
      echo "Hentikan sisa pid=$pid"; kill_tree "$pid" TERM || true ;;
  esac
done
echo "Selesai."
STOP
  chmod 700 "$BASE/stop.sh"
}

write_status(){
  cat > "$BASE/status.sh" << 'STATUS'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
BASE="$HOME/hp-vps"
PORT="7681"
TTYD_PID="$BASE/ttyd.pid"
CF_PID="$BASE/cloudflared.pid"
LOG="$BASE/hp-vps.log"
cmd_of(){ local pid="$1"; [ -r "/proc/$pid/cmdline" ] || return 1; local out= c; while IFS= read -r -d '' c; do out+="$c "; done < "/proc/$pid/cmdline" 2>/dev/null || true; [ -n "$out" ] && printf '%s' "$out"; }
pid_alive_match(){ local pf="$1" pat="$2" pid; [ -f "$pf" ] || return 1; pid=$(cat "$pf" 2>/dev/null||true); case "$pid" in ''|*[!0-9]*) return 1;; esac; [ -d "/proc/$pid" ] || return 1; cmd_of "$pid" | grep -Fq "$pat"; }
port_open(){ (echo >/dev/tcp/127.0.0.1/"$1") >/dev/null 2>&1; }

echo "=== HP-VPS status ==="
if pid_alive_match "$TTYD_PID" ttyd; then echo "ttyd       : HIDUP pid $(cat "$TTYD_PID")"; else echo "ttyd       : MATI"; fi
if pid_alive_match "$CF_PID" cloudflared; then echo "cloudflared: HIDUP pid $(cat "$CF_PID")"; else echo "cloudflared: MATI"; fi
if port_open "$PORT"; then echo "port lokal : 127.0.0.1:$PORT TERBUKA"; else echo "port lokal : 127.0.0.1:$PORT tertutup"; fi
echo "-- log terakhir --"
tail -n 15 "$LOG" 2>/dev/null || echo "(belum ada log)"
echo
echo "Tanda tunnel OK: ada baris 'Registered tunnel connection' di log."
echo "Tes dari browser: buka https://<subdomain-kamu>"
STATUS
  chmod 700 "$BASE/status.sh"
}

write_pass(){
  cat > "$BASE/pass.sh" << 'PASS'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
BASE="$HOME/hp-vps"
CREDS_FILE="$BASE/web.creds"
echo "Ganti password terminal web (ttyd)."
user="hp"
if [ -t 0 ]; then
  printf "Username [hp]: "; IFS= read -r user || true; user=${user:-hp}
  printf "Password baru: "; stty -echo 2>/dev/null||true; IFS= read -r pass || true; stty echo 2>/dev/null||true; echo
  printf "Ulangi password: "; stty -echo 2>/dev/null||true; IFS= read -r pass2 || true; stty echo 2>/dev/null||true; echo
else
  echo "Butuh TTY interaktif." >&2; exit 1
fi
[ -n "${pass:-}" ] || { echo "password kosong" >&2; exit 1; }
[ "$pass" = "${pass2:-}" ] || { echo "password tidak sama" >&2; exit 1; }
case "$user" in *:*|*' '*) echo "username tidak boleh spasi/':'" >&2; exit 1;; esac
umask 077
printf 'WEB_USER=%s\nWEB_PASS=%s\n' "$user" "$pass" > "$CREDS_FILE"
chmod 600 "$CREDS_FILE"
echo "Tersimpan. Jalankan ~/hp-vps/stop.sh lalu ~/hp-vps/start.sh agar berlaku."
PASS
  chmod 700 "$BASE/pass.sh"
}

write_shell(){
  cat > "$BASE/shell.sh" << 'SHELL_S'
#!/data/data/com.termux/files/usr/bin/bash
# Launcher terminal web. Selalu menghasilkan output (tidak pernah halaman kosong).
BASE="$HOME/hp-vps"
DISTRO="ubuntu"
clear 2>/dev/null || true
printf 'HP-VPS web terminal\n'
printf 'waktu : %s\n' "$(date '+%Y-%m-%d %H:%M:%S')"
printf 'user  : %s\n' "$(whoami 2>/dev/null || echo -)"
printf -- '----------------------------------------------\n'
if [ -f "$BASE/.debug" ]; then
  printf 'LOG (%s) - 30 baris akhir:\n' "$BASE/hp-vps.log"
  tail -n 30 "$BASE/hp-vps.log" 2>/dev/null || echo '(belum ada log)'
  printf -- '----------------------------------------------\n'
  printf 'hapus ~/hp-vps/.debug untuk mematikan tampilan log ini\n'
  printf -- '----------------------------------------------\n'
fi
printf 'buka beberapa perintah di bawah bila shell tampak kosong.\n'
printf '\n'
if command -v proot-distro >/dev/null 2>&1; then
  printf '[..] masuk Ubuntu (proot)...\n'
  if proot-distro login "$DISTRO" -- /bin/bash -l; then
    exit 0
  fi
  printf '\n[!] login Ubuntu gagal. pesan di atas penyebabnya.\n'
else
  printf '[!] proot-distro tidak ada.\n'
fi
printf '[i] fallback: masuk shell Termux.\n\n'
exec bash -l
SHELL_S
  chmod 700 "$BASE/shell.sh"
  msg "Launcher terminal ditulis: $BASE/shell.sh"
  : > "$BASE/.debug"
  chmod 600 "$BASE/.debug" 2>/dev/null || true
}

write_boot(){
  mkdir -p "$HOME/.termux/boot"
  cat > "$BOOT" << 'BOOT'
#!/data/data/com.termux/files/usr/bin/bash
# Autostart HP-VPS saat boot (butuh app Termux:Boot + baterai tidak dioptimasi)
sleep 25
export PATH="$HOME/.local/bin:/data/data/com.termux/files/usr/bin:/data/data/com.termux/files/usr/bin/applets:$PATH"
if command -v termux-wake-lock >/dev/null 2>&1; then termux-wake-lock >/dev/null 2>&1 || true; fi
[ -x "$HOME/hp-vps/start.sh" ] && "$HOME/hp-vps/start.sh" >> "$HOME/hp-vps/boot.log" 2>&1 || true
BOOT
  chmod 700 "$BOOT"
  msg "Autostart boot dipasang: $BOOT (butuh app Termux:Boot + matikan optimasi baterai Termux)"
}

main(){
  echo "=== HP-VPS Cloudflare Tunnel setup v$VERSION ==="
  echo "Mode: terminal web via Cloudflare Tunnel (tanpa relay VPS sendiri)."
  echo "Target: Termux Android. Idempoten."
  step_base
  step_clean
  step_packages
  step_ubuntu
  step_token
  step_password
  write_shell
  write_start
  write_stop
  write_status
  write_pass
  write_boot

  msg "Mulai layanan..."
  bash "$BASE/start.sh" || { warn "start gagal; lihat log $LOG"; diagnosa; exit 1; }

  echo
  echo "============================================"
  echo "SELESAI (setup lokal)."
  echo "Versi      : $VERSION"
  echo "Direktori  : $BASE"
  echo "Start/Stop : $BASE/start.sh | $BASE/stop.sh"
  echo "Status     : $BASE/status.sh"
  echo "Ganti pass : $BASE/pass.sh"
  echo "Log        : $LOG"
  echo
  echo "PENTING:"
  echo " - Buka URL tunnel kamu (subdomain yang kamu set di Cloudflare) dari browser."
  echo " - Tanda sukses di log: 'Registered tunnel connection'."
  echo " - HP harus nyala+online. Aktifkan wakelock & matikan optimasi baterai Termux."
  echo " - Untuk autostart: install app Termux:Boot (F-Droid) lalu buka sekali."
  echo " - Ini terminal web (bukan SSH Termius). Akses publik = siapa pun yang tahu URL+password."
  echo "============================================"
}

main "$@"
