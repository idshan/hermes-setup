#!/usr/bin/env bash
# =============================================================================
# detect.sh — Pengesanan persekitaran (OS, versi Hermes, kaedah pemasangan)
# =============================================================================

# ---- Cari launcher Hermes (PATH sudo mungkin tak sertakan ~/.local/bin) ----------
detect__hermes_bin() {
  for cand in "$HOME/.local/bin/hermes" "/root/.local/bin/hermes" "/usr/local/bin/hermes" "/usr/bin/hermes"; do
    [[ -x "$cand" ]] && { printf '%s' "$cand"; return 0; }
  done
  PATH="$HOME/.local/bin:/root/.local/bin:$PATH" command -v hermes 2>/dev/null || true
}

# ---- Jalankan hermes dengan PATH yang betul ----------------------------------------
hermes_bin="$(detect__hermes_bin)"
_hx() { PATH="$HOME/.local/bin:/root/.local/bin:$PATH" "$hermes_bin" "$@"; }

detect__hermes_version() {
  # "Hermes Agent v0.21.3 (2026.9.14)" -> v0.21.3
  _hx --version 2>/dev/null | grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+' | head -1
}

detect__install_method() {
  # Baca daripada output --version baris "Install method: git"
  _hx --version 2>/dev/null | grep -iE 'install method' | awk -F': ' '{print $2}'
}

detect__install_dir() {
  _hx --version 2>/dev/null | grep -iE 'install directory' | awk -F': ' '{print $2}'
}

detect__python() {
  _hx --version 2>/dev/null | grep -iE '^python|python:' | awk -F': ' '{print $2}' | head -1
}

detect__model() {
  _hx config get model.default 2>/dev/null | head -1
}

detect__provider() {
  _hx config get model.provider 2>/dev/null | head -1
}

detect__os() {
  # Kembalikan nama OS ringkas
  if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    printf '%s %s' "${NAME:-unknown}" "${VERSION_ID:-}"
  else
    uname -sr
  fi
}

detect__env_perm() {
  local hh f
  hh="$(common__hermes_home)"
  f="$hh/.env"
  if [[ -f "$f" ]]; then
    stat -c '%a' "$f" 2>/dev/null
  else
    printf ''
  fi
}

detect__gateway_active() {
  # Kembalikan status sebenar (active/activating/inactive/failed/unknown).
  local s
  s="$(systemctl is-active hermes-gateway.service 2>/dev/null || true)"
  case "$s" in
    active) printf 'active' ;;
    activating) printf 'activating' ;;
    *) printf '%s' "${s:-inactive}" ;;
  esac
}

detect__gateway_uptime() {
  systemctl show hermes-gateway.service -p ActiveEnterTimestamp --value 2>/dev/null | sed 's/ CST//;s/ UTC//'
}

detect__disk_usage() {
  local hh
  hh="$(common__hermes_home)"
  du -sh "$hh" 2>/dev/null | awk '{print $1}'
}

detect__gateway_mem() {
  systemctl show hermes-gateway.service -p MemoryCurrent --value 2>/dev/null
}

# ---- Ringkasan untuk banner ------------------------------------------------------
detect__summary() {
  local ver model prov gw
  ver="$(detect__hermes_version)"
  model="$(detect__model)"
  prov="$(detect__provider)"
  gw="$(detect__gateway_active)"
  echo "  $(i18n__t status.version) : ${ver:-$(i18n__t common.unknown)}"
  echo "  $(i18n__t status.model)   : ${model:-$(i18n__t common.unknown)}"
  echo "  $(i18n__t status.provider): ${prov:-$(i18n__t common.unknown)}"
  echo "  $(i18n__t status.gateway) : ${gw:-$(i18n__t common.unknown)}"
}
