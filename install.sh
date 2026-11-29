#!/usr/bin/env bash
# =============================================================================
# install.sh — Pemasang Hermes Agent + hermes-setup (Bahasa Melayu / English)
# -----------------------------------------------------------------------------
# Menyemak sistem, pasang kebergantungan, klon hermes-setup, pasang Hermes,
# verify. Idempotent — selamat dijalankan berkali-kali.
#
# Gunaan:
#   curl -fsSL https://raw.githubusercontent.com/idshan/hermes-setup/main/install.sh | sudo bash
# =============================================================================
set -uo pipefail

# ---- Tetapan repo (ubah jika nama akaun/repo berbeza) -------------------------
REPO_OWNER="idshan"
REPO_NAME="hermes-setup"
REPO_BRANCH="main"
REPO_URL="https://github.com/${REPO_OWNER}/${REPO_NAME}"
INSTALL_DIR="/opt/hermes-setup"

LANG_SEL="ms"

say()  { printf '%s\n' "$1"; }
info(){ printf '   %s\n' "$1"; }
ok()  { printf '[ OK ]  %s\n' "$1"; }
fail(){ printf '[GAGAL] %s\n' "$1"; }
warn(){ printf '[ ! ]   %s\n' "$1"; }

# ---- Terjemahan ringkas --------------------------------------------------------
t() { case "$LANG_SEL" in
  en) case "$1" in
    welcome)   echo "Welcome to the Hermes Agent installer" ;;
    os_unsup)  echo "Unsupported OS: only Ubuntu/Debian are supported." ;;
    root_req)  echo "This installer must run as root (use sudo)." ;;
    dep)       echo "Installing dependencies..." ;;
    clone)     echo "Downloading hermes-setup..." ;;
    dl)        echo "Downloading the official Hermes installer..." ;;
    run)       echo "Running the official installer..." ;;
    verify)    echo "Verifying installation..." ;;
    already)   echo "Hermes is already installed:" ;;
    done)      echo "Hermes Agent installed successfully." ;;
    hermes-setup)    echo "You can now run 'hermes-setup' to manage Hermes." ;;
    missing)   echo "Could not install Hermes. Check the output above." ;;
  esac ;;
  *) case "$1" in
    welcome)   echo "Selamat datang ke pemasang Hermes Agent" ;;
    os_unsup)  echo "OS tidak disokong: hanya Ubuntu/Debian disokong." ;;
    root_req)  echo "Pemasang ini mesti dijalankan sebagai root (guna sudo)." ;;
    dep)       echo "Memasang kebergantungan..." ;;
    clone)     echo "Muat turun hermes-setup..." ;;
    dl)        echo "Muat turun pemasang rasmi Hermes..." ;;
    run)       echo "Menjalankan pemasang rasmi..." ;;
    verify)    echo "Mengesahkan pemasangan..." ;;
    already)   echo "Hermes sudah dipasang:" ;;
    done)      echo "Hermes Agent berjaya dipasang." ;;
    hermes-setup)    echo "Anda kini boleh jalankan 'hermes-setup' untuk urus Hermes." ;;
    missing)   echo "Tidak dapat memasang Hermes. Semak output di atas." ;;
  esac ;;
esac; }

# ---- Pengesahan root -------------------------------------------------------------
if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  fail "$(t root_req)"
  exit 1
fi

# ---- Pengesahan OS ---------------------------------------------------------------
if [[ -f /etc/os-release ]]; then
  . /etc/os-release
  case "${ID:-}" in
    ubuntu|debian|linuxmint|pop|raspbian) : ;;
    *) fail "$(t os_unsup)"; exit 1 ;;
  esac
else
  fail "$(t os_unsup)"; exit 1
fi

say ""
say "============================================================"
say "  $(t welcome)"
say "============================================================"
say ""

# ---- Cari launcher Hermes (PATH sudo mungkin tak sertakan ~/.local/bin) ----------
find_hermes() {
  for cand in "$HOME/.local/bin/hermes" "/root/.local/bin/hermes" "/usr/local/bin/hermes" "/usr/bin/hermes"; do
    [[ -x "$cand" ]] && { printf '%s' "$cand"; return 0; }
  done
  PATH="$HOME/.local/bin:/root/.local/bin:$PATH" command -v hermes 2>/dev/null || true
}

# ---- Kebergantungan ---------------------------------------------------------------
info "$(t dep)"
apt-get update -qq >/dev/null 2>&1
# curl/ca-certificates/git — asas untuk muat turun pemasang & repo.
# libxi6 — diperlukan oleh cua-driver (computer-use) yang gagal tanpa libXi.so.6.
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
  curl ca-certificates git libxi6 >/dev/null 2>&1

# ---- Klon repo hermes-setup (SENTIASA, supaya menu pengurus tersedia) ------------
# Ini mesti berlaku SEBELUM semakan "Hermes sudah ada" supaya pengguna yang
# sudah ada Hermes tetap mendapat alat pengurusan `hermes-setup`.
info "$(t clone)"
if [[ -d "$INSTALL_DIR/.git" ]]; then
  git -C "$INSTALL_DIR" pull --ff-only -q >/dev/null 2>&1 || true
else
  rm -rf "$INSTALL_DIR"
  git clone -q --depth 1 --branch "$REPO_BRANCH" "$REPO_URL" "$INSTALL_DIR" >/dev/null 2>&1 \
    || git clone -q --depth 1 "$REPO_URL" "$INSTALL_DIR" >/dev/null 2>&1
fi
chmod +x "$INSTALL_DIR/hermes-setup" "$INSTALL_DIR/install.sh" 2>/dev/null || true

# Pasang symlink global supaya `hermes-setup` boleh dipanggil dari mana-mana.
ln -sf "$INSTALL_DIR/hermes-setup" /usr/local/bin/hermes-setup 2>/dev/null || true
if [[ -x /usr/local/bin/hermes-setup ]]; then
  ok "hermes-setup dipasang di /usr/local/bin/hermes-setup"
fi

# ---- Jika Hermes sudah wujud, langkau pemasangan (hermes-setup sudah sedia) -------
HERMES_BIN="$(find_hermes)"
if [[ -n "$HERMES_BIN" ]]; then
  ok "$(t already) $(PATH="$HOME/.local/bin:/root/.local/bin:$PATH" "$HERMES_BIN" --version 2>/dev/null | head -1)"
  info "$(t hermes-setup)"
  exit 0
fi

# ---- Muat turun & jalankan pemasang rasmi -----------------------------------------
# Selamat: muat turun dahulu, semak wujud, baru jalankan (bukan curl | bash terus).
info "$(t dl)"
INSTALL_TMP="$(mktemp -t hermes-install.XXXXXX.sh)"
curl -fsSL https://hermes-agent.nousresearch.com/install.sh -o "$INSTALL_TMP" \
  || curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh -o "$INSTALL_TMP"

if [[ ! -s "$INSTALL_TMP" ]]; then
  fail "$(t missing)"
  rm -f "$INSTALL_TMP"
  exit 1
fi

info "$(t run)"
bash "$INSTALL_TMP"
RC=$?
rm -f "$INSTALL_TMP"

# ---- Verify ------------------------------------------------------------------------
info "$(t verify)"
# Launcher rasmi Hermes boleh berada di $HOME/.local/bin (root atau user biasa).
HERMES_BIN="$(find_hermes)"

if [[ -n "$HERMES_BIN" && -x "$HERMES_BIN" ]]; then
  ok "Hermes: $(PATH="$HOME/.local/bin:/root/.local/bin:$PATH" "$HERMES_BIN" --version 2>/dev/null | head -1)"
  PATH="$HOME/.local/bin:/root/.local/bin:$PATH" "$HERMES_BIN" doctor >/dev/null 2>&1 \
    && ok "doctor: lulus" || warn "doctor: semak manual"
  say ""
  ok "$(t done)"
  info "$(t hermes-setup)"
  exit 0
else
  fail "$(t missing)"
  exit 1
fi
