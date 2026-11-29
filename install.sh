#!/usr/bin/env bash
# =============================================================================
# install.sh — MrDebian Hermes Installer (Bahasa Melayu / English)
# -----------------------------------------------------------------------------
# Satu arahan, pemasangan automatik (non-interaktif, tanpa prompt), dengan:
#   - Progress bar 0–100% berdasarkan fasa pemasangan yang benar-benar selesai
#   - Spinner beranimasi semasa proses lama (apt, git clone, build)
#   - Progress muat turun sebenar (curl --progress-bar)
#   - Auto symlink launcher supaya `hermes` & `hermes-setup` terus boleh guna
#   - Bila siap, terus buka menu pengurus (hermes-setup)
#
# Gunaan:
#   curl -fsSL https://raw.githubusercontent.com/idshan/hermes-setup/main/install.sh | sudo bash
# =============================================================================
set -uo pipefail

# ---- Tetapan repo -------------------------------------------------------------
REPO_OWNER="idshan"
REPO_NAME="hermes-setup"
REPO_BRANCH="main"
REPO_URL="https://github.com/${REPO_OWNER}/${REPO_NAME}"
INSTALL_DIR="/opt/hermes-setup"
OFFICIAL_URL="https://hermes-agent.nousresearch.com/install.sh"
OFFICIAL_URL_FALLBACK="https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh"
LOG_DIR="/var/log/hermes-setup"

LANG_SEL="ms"

# ---- Warna & simbol -----------------------------------------------------------
if [[ -t 1 ]] && [[ -z "${NO_COLOR:-}" ]]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'
  C_RED=$'\033[31m'; C_CYAN=$'\033[36m'; C_DIM=$'\033[2m'
else
  C_RESET=""; C_BOLD=""; C_GREEN=""; C_YELLOW=""; C_RED=""; C_CYAN=""; C_DIM=""
fi
ICON_OK="✓"; ICON_FAIL="✗"; ICON_INFO="•"; ICON_WARN="!"

# ---- Fungsi output -------------------------------------------------------------
say()  { printf '%s\n' "$*"; }
info() { printf '   %s %s%s%s\n' "${C_CYAN}${ICON_INFO}${C_RESET}" "$*" "${C_DIM}" "${C_RESET}"; }
ok()   { printf ' %s %s%s%s\n' "${C_GREEN}${ICON_OK}${C_RESET}" "${C_BOLD}" "$*" "${C_RESET}"; }
fail() { printf ' %s %s%s%s\n' "${C_RED}${ICON_FAIL}${C_RESET}" "${C_BOLD}" "$*" "${C_RESET}"; }
warn() { printf ' %s %s%s%s\n' "${C_YELLOW}${ICON_WARN}${C_RESET}" "$*" "${C_RESET}"; }

# ---- Terjemahan ----------------------------------------------------------------
t() { case "$LANG_SEL" in
  en) case "$1" in
    welcome)     echo "MrDebian Hermes Installer" ;;
    root_req)    echo "This installer must run as root (use sudo)." ;;
    os_unsup)    echo "Unsupported OS: only Ubuntu/Debian are supported." ;;
    dep)         echo "Installing system dependencies..." ;;
    clone)       echo "Downloading hermes-setup (manager)..." ;;
    dl_official) echo "Downloading official Hermes installer..." ;;
    run_install) echo "Installing Hermes Agent..." ;;
    stage)       echo "Stage" ;;
    symlink)     echo "Linking launchers..." ;;
    already)     echo "Hermes is already installed:" ;;
    done)        echo "Installation complete!" ;;
    version)     echo "Hermes version" ;;
    run_menu)    echo "Now run the manager" ;;
    missing)     echo "Installation failed. See log" ;;
    err)         echo "Error" ;;
    elapsed)     echo "elapsed" ;;
    remaining)   echo "left" ;;
  esac ;;
  *) case "$1" in
    welcome)     echo "Pemasang Hermes MrDebian" ;;
    root_req)    echo "Pemasang ini mesti dijalankan sebagai root (guna sudo)." ;;
    os_unsup)    echo "OS tidak disokong: hanya Ubuntu/Debian disokong." ;;
    dep)         echo "Memasang kebergantungan sistem..." ;;
    clone)       echo "Muat turun hermes-setup (pengurus)..." ;;
    dl_official) echo "Muat turun pemasang rasmi Hermes..." ;;
    run_install) echo "Memasang Hermes Agent..." ;;
    stage)       echo "Fasa" ;;
    symlink)     echo "Menghubungkan launcher..." ;;
    already)     echo "Hermes sudah dipasang:" ;;
    done)        echo "Pemasangan selesai!" ;;
    version)     echo "Versi Hermes" ;;
    run_menu)    echo "Sekarang jalankan pengurus" ;;
    missing)     echo "Pemasangan gagal. Lihat log" ;;
    err)         echo "Ralat" ;;
    elapsed)     echo "berlalu" ;;
    remaining)   echo "lagi" ;;
  esac ;;
esac; }

# ---- Progress bar & spinner ----------------------------------------------------
# Progress SEBENAR: peratus = (langkah selesai / jumlah langkah) * 100.
# Tiada peratus palsu berdasarkan masa.
PROGRESS_CUR=0
PROGRESS_TOTAL=0
INSTALL_START="$(date +%s)"

# Format tempoh saat -> "M:SS" atau "H:MM:SS".
fmt_dur() {
  local s="$1" m h
  s=$(( s > 0 ? s : 0 ))
  h=$(( s / 3600 )); m=$(( (s % 3600) / 60 )); s=$(( s % 60 ))
  if [[ $h -gt 0 ]]; then printf '%d:%02d:%02d' "$h" "$m" "$s"; else printf '%d:%02d' "$m" "$s"; fi
}
# Masa berlalu sejak mula.
fmt_elapsed() {
  fmt_dur $(( $(date +%s) - INSTALL_START ))
}
# Anggaran baki (jujur): kadar = langkah siap / masa berlalu;
# baki saat = langkah tinggal / kadar. Makin lama berjalan, makin tepat.
eta_remaining() {
  local now elapsed remaining_steps eta_sec
  [[ "$PROGRESS_CUR" -lt 1 ]] && { printf -- '--'; return; }
  [[ "$PROGRESS_TOTAL" -le "$PROGRESS_CUR" ]] && { printf '0:00'; return; }
  now=$(date +%s)
  elapsed=$(( now - INSTALL_START ))
  [[ "$elapsed" -lt 1 ]] && elapsed=1
  remaining_steps=$(( PROGRESS_TOTAL - PROGRESS_CUR ))
  eta_sec=$(( remaining_steps * elapsed / PROGRESS_CUR ))
  fmt_dur "$eta_sec"
}

progress_init() {
  PROGRESS_CUR=0
  PROGRESS_TOTAL="$1"
  [[ "$PROGRESS_TOTAL" -lt 1 ]] && PROGRESS_TOTAL=1
  progress_draw
}
progress_draw() {
  local pct width filled bar i elapsed_str eta_str
  [[ "$PROGRESS_TOTAL" -lt 1 ]] && return 0
  pct=$(( PROGRESS_CUR * 100 / PROGRESS_TOTAL ))
  width=24
  filled=$(( pct * width / 100 ))
  bar=""
  for ((i=0; i<filled; i++)); do bar+="█"; done
  for ((i=filled; i<width; i++)); do bar+="░"; done
  if [[ -t 1 ]]; then
    elapsed_str="$(fmt_elapsed)"
    eta_str="$(eta_remaining)"
    printf '\r\033[K  %s[%s]%s %s%3d%%%s  ·  %s %s · ~%s %s' \
      "${C_CYAN}" "$bar" "${C_RESET}" "${C_BOLD}" "$pct" "${C_RESET}" \
      "$elapsed_str" "$(t elapsed)" "$eta_str" "$(t remaining)"
  fi
}
progress_step() {
  PROGRESS_CUR=$(( PROGRESS_CUR + 1 ))
  [[ "$PROGRESS_CUR" -gt "$PROGRESS_TOTAL" ]] && PROGRESS_CUR="$PROGRESS_TOTAL"
  progress_draw
}
progress_done() {
  PROGRESS_CUR="$PROGRESS_TOTAL"
  progress_draw
  [[ -t 1 ]] && printf '\n'
}

SPIN_FRAMES=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
spinner_worker() {
  local pid="$1" label="$2" i=0 el
  while kill -0 "$pid" 2>/dev/null; do
    if [[ -t 1 ]]; then
      el="$(fmt_elapsed)"
      printf '\r\033[K  %s%s%s %s  ·  %s %s' "${C_CYAN}" "${SPIN_FRAMES[i]}" "${C_RESET}" "$label" "$el" "$(t elapsed)"
    fi
    i=$(( (i+1) % ${#SPIN_FRAMES[@]} ))
    sleep 0.1
  done
  [[ -t 1 ]] && printf '\r\033[K'
}
# Jalankan command di background dengan spinner; output disalur ke log.
# Pulangkan return code command.
run_spinner() {
  local label="$1" log="$2"; shift 2
  mkdir -p "$(dirname "$log")" 2>/dev/null || true
  "$@" >"$log" 2>&1 &
  local pid=$!
  spinner_worker "$pid" "$label"
  wait "$pid"
  return $?
}

# =============================================================================
# PENGESAHAN AWAL
# =============================================================================
if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  fail "$(t root_req)"
  exit 1
fi

if [[ -f /etc/os-release ]]; then
  . /etc/os-release
  case "${ID:-}" in
    ubuntu|debian|linuxmint|pop|raspbian) : ;;
    *) fail "$(t os_unsup)"; exit 1 ;;
  esac
else
  fail "$(t os_unsup)"; exit 1
fi

mkdir -p "$LOG_DIR"
MAIN_LOG="$LOG_DIR/install.log"

# ---- Cari launcher Hermes (PATH sudo tak sertakan ~/.local/bin) ----------------
find_hermes() {
  local cand
  for cand in "$HOME/.local/bin/hermes" "/root/.local/bin/hermes" "/usr/local/bin/hermes" "/usr/bin/hermes"; do
    [[ -x "$cand" ]] && { printf '%s' "$cand"; return 0; }
  done
  PATH="$HOME/.local/bin:/root/.local/bin:$PATH" command -v hermes 2>/dev/null || true
}

# =============================================================================
# BANNER
# =============================================================================
say ""
say "============================================================"
say "  ${C_BOLD}$(t welcome)${C_RESET}"
say "============================================================"
say ""

# ---- 1. Kebergantungan ----------------------------------------------------------
run_spinner "$(t dep)" "$LOG_DIR/apt.log" apt-get update -qq
run_spinner "$(t dep)" "$LOG_DIR/apt.log" \
  bash -c 'DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl ca-certificates git libxi6 >/dev/null 2>&1'

# ---- 1b. Swap fallback (elak OOM semasa build web UI pada VPS RAM kecil) -------
# Build web UI Hermes (node) boleh guna >1.5Gi memori. Pada VPS tanpa swap,
# build ini OOM (exit 137). Sediakan swapfile sementara bila RAM < 3Gi dan
# tiada swap aktif — tidak mengganggu sistem sedia ada.
ensure_swap() {
  local ram_kb swap_kb
  ram_kb=$(awk '/MemTotal/{print $2}' /proc/meminfo 2>/dev/null || echo 0)
  swap_kb=$(awk '/SwapTotal/{print $2}' /proc/meminfo 2>/dev/null || echo 0)
  [[ "$ram_kb" -gt 0 ]] || return 0
  # Hanya jika RAM < 3Gi DAN tiada swap.
  if [[ "$ram_kb" -lt 3145728 && "$swap_kb" -lt 1048576 ]]; then
    run_spinner "Menyediakan swap sementara (elak OOM)..." "$LOG_DIR/swap.log" bash -c '
      if [[ ! -f /swapfile-hermes ]]; then
        dd if=/dev/zero of=/swapfile-hermes bs=1M count=2048 status=none 2>/dev/null
        chmod 600 /swapfile-hermes
        mkswap /swapfile-hermes >/dev/null 2>&1
        swapon /swapfile-hermes >/dev/null 2>&1 || true
      fi
    '
  fi
}
ensure_swap

# ---- 2. Klon repo hermes-setup (pengurus) --------------------------------------
run_spinner "$(t clone)" "$LOG_DIR/git.log" bash -c "
  if [[ -d '$INSTALL_DIR/.git' ]]; then
    git -C '$INSTALL_DIR' pull --ff-only -q >/dev/null 2>&1 || true
  else
    rm -rf '$INSTALL_DIR'
    git clone -q --depth 1 --branch '$REPO_BRANCH' '$REPO_URL' '$INSTALL_DIR' >/dev/null 2>&1 \
      || git clone -q --depth 1 '$REPO_URL' '$INSTALL_DIR' >/dev/null 2>&1
  fi
  chmod +x '$INSTALL_DIR/hermes-setup' '$INSTALL_DIR/install.sh' 2>/dev/null || true
"
if [[ -x "$INSTALL_DIR/hermes-setup" ]]; then
  ln -sf "$INSTALL_DIR/hermes-setup" /usr/local/bin/hermes-setup 2>/dev/null || true
fi

# ---- 3. Muat turun pemasang rasmi (progress sebenar) ---------------------------
info "$(t dl_official)"
OFFICIAL_TMP="$(mktemp -t hermes-official.XXXXXX.sh)"
curl -fsSL --progress-bar "$OFFICIAL_URL" -o "$OFFICIAL_TMP" 2>&1 \
  || curl -fsSL --progress-bar "$OFFICIAL_URL_FALLBACK" -o "$OFFICIAL_TMP" 2>&1 \
  || true
if [[ ! -s "$OFFICIAL_TMP" ]]; then
  fail "$(t missing): $LOG_DIR/install.log"
  exit 1
fi
chmod +x "$OFFICIAL_TMP"

# ---- 4. Dapatkan manifest fasa (senarai sebenar dari installer rasmi) ----------
mapfile -t STAGES_ARR < <(bash "$OFFICIAL_TMP" --manifest 2>/dev/null \
  | grep -oE '"name":"[^"]+"' | sed -E 's/"name":"([^"]+)"/\1/')
if [[ ${#STAGES_ARR[@]} -eq 0 ]]; then
  STAGES_ARR=(prerequisites repository venv python-deps config products setup gateway complete)
fi
INSTALL_STEPS="${#STAGES_ARR[@]}"

# ---- 5. Laraskan jumlah langkah (deps + clone + download + fasa + link + verify)
FIXED_STEPS=5   # deps, clone, download, link, verify
progress_init $(( FIXED_STEPS + INSTALL_STEPS ))

# ---- 6. Cari Hermes sedia ada ---------------------------------------------------
HERMES_BIN="$(find_hermes)"

if [[ -n "$HERMES_BIN" ]]; then
  # Sudah ada — langkau pemasangan, terus ke verify.
  ok "$(t already) $(PATH="$HOME/.local/bin:/root/.local/bin:$PATH" "$HERMES_BIN" --version 2>/dev/null | head -1)"
  PROGRESS_CUR=$(( PROGRESS_CUR + INSTALL_STEPS ))
  progress_draw
else
  # ---- Jalankan installer rasmi per-fasa (non-interaktif) ----------------------
  # setup & gateway perlukan input pengguna; --non-interactive skip ia secara
  # automatik supaya tiada prompt "power Hermes?" / telemetri.
  export HERMES_HOME="${HERMES_HOME:-/root/.hermes}"
  for stage in "${STAGES_ARR[@]}"; do
    stage_log="$LOG_DIR/stage-$stage.log"
    run_spinner "$(t stage): $stage" "$stage_log" \
      bash "$OFFICIAL_TMP" --stage "$stage" --non-interactive --json
    rc=$?
    # JSON `{"ok":...}` dicetak ke stdout installer (bercampur dengan log),
    # dan disimpan dalam $stage_log. Parse terus dari situ.
    ok_flag=$(grep -oE '"ok":(true|false)' "$stage_log" 2>/dev/null | head -1 | sed -E 's/"ok"://')
    reason=$(grep -oE '"reason":"[^"]*"' "$stage_log" 2>/dev/null | head -1 | sed -E 's/"reason":"([^"]*)"/\1/')

    if [[ "$ok_flag" == "true" ]]; then
      progress_step
    else
      # stage gagal
      [[ -t 1 ]] && printf '\n'
      fail "$(t err): $stage"
      if [[ -n "$reason" ]]; then warn "  Punca: $reason"; fi
      warn "  Log: $stage_log"
      fail "$(t missing): $LOG_DIR/install.log"
      exit 1
    fi
  done
fi

# ---- 7. Symlink launcher hermes supaya boleh guna tanpa reload PATH ------------
run_spinner "$(t symlink)" "$LOG_DIR/link.log" bash -c "
  for cand in /root/.local/bin/hermes \$HOME/.local/bin/hermes /usr/local/lib/hermes-agent/.hermes/bin/hermes; do
    if [[ -x \"\$cand\" ]]; then ln -sf \"\$cand\" /usr/local/bin/hermes 2>/dev/null && break; fi
  done
"
progress_step

# ---- 8. Verify & papar versi ----------------------------------------------------
HERMES_BIN="$(find_hermes)"
if [[ -n "$HERMES_BIN" && -x "$HERMES_BIN" ]]; then
  VER="$(PATH="$HOME/.local/bin:/root/.local/bin:$PATH" "$HERMES_BIN" --version 2>/dev/null | head -1)"
  progress_step
  progress_done
  say ""
  ok "$(t done)"
  ok "$(t version): ${C_BOLD}${VER:-?}${C_RESET}"
  say ""
  say "  ${C_BOLD}$(t run_menu):${C_RESET}  hermes-setup"
  say ""
  # Bila ada terminal interaktif, terus buka menu pengurus.
  if [[ -x /usr/local/bin/hermes-setup ]] && [[ -t 0 ]] && [[ -t 1 ]]; then
    exec /usr/local/bin/hermes-setup
  fi
  exit 0
else
  progress_done
  say ""
  fail "$(t missing)"
  warn "  Log: $LOG_DIR/install.log"
  exit 1
fi
