#!/usr/bin/env bash
# =============================================================================
# common.sh — Fungsi utiliti bersama
# =============================================================================

# ---- Box paparan ---------------------------------------------------------------
common__box() {
  local text="$1" len pad i
  len=${#text}
  local line=""
  for ((i=0; i<len+4; i++)); do line+="═"; done
  echo "╔$line╗"
  echo "║  $text  ║"
  echo "╚$line╝"
}

# ---- Warna terminal (auto-disable bila bukan TTY) ------------------------------
_HERMES_SETUP_COLOR=0
common__init_color() {
  if [[ -t 1 ]]; then _HERMES_SETUP_COLOR=1; fi
}
common__c() {  # common__c <code> <text>
  local code="$1" text="$2"
  if [[ "$_HERMES_SETUP_COLOR" == "1" ]]; then
    printf '\033[%sm%s\033[0m' "$code" "$text"
  else
    printf '%s' "$text"
  fi
}
common__green() { common__c "32" "$1"; }
common__red()   { common__c "31" "$1"; }
common__yellow(){ common__c "33" "$1"; }
common__bold()  { common__c "1" "$1"; }

# ---- Output berformat -----------------------------------------------------------
common__ok()   { echo "$(common__green "[$(i18n__t common.ok)]") $1"; }
common__fail() { echo "$(common__red "[$(i18n__t common.gagal)]") $1"; }
common__info() { echo "   $1"; }
common__warn() { echo "$(common__yellow "[!]") $1"; }

# ---- Pengesahan ------------------------------------------------------------------
common__require_root() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    echo "$(i18n__t err.root)" >&2
    exit 1
  fi
}

common__require_hermes() {
  if [[ -z "$(common__hermes_bin)" ]]; then
    common__fail "$(i18n__t err.hermes_notfound)"
    return 1
  fi
  return 0
}

# ---- Pengesahan ya/tidak ----------------------------------------------------------
common__confirm() {
  # Mengembalikan 0 jika pengguna pilih "ya"
  local prompt="${1:-$(i18n__t app.confirm)}"
  local ans
  read -r -p "$prompt " ans
  case "$(echo "$ans" | tr '[:upper:]' '[:lower:]')" in
    y|ya|yes|yup|ok) return 0 ;;
    *) return 1 ;;
  esac
}

# ---- Input rahsia (tersembunyi) ----------------------------------------------------
common__secret_input() {
  # Membaca satu baris tanpa gema (mask). Fallback kepada read biasa bila tiada TTY.
  local prompt="$1"
  local val=""
  if [[ -t 0 ]]; then
    read -r -s -p "$prompt " val || true
    echo >&2
  else
    # stdin bukan TTY (cth. automasi): baca secara biasa tetapi jangan log.
    read -r val || true
  fi
  printf '%s' "$val"
}

# ---- Cetak nilai yang ditapis (mask) ------------------------------------------------
common__mask() {
  # Papar hanya 4 aksara terakhir, selebihnya bintang.
  local val="$1" shown=4 len
  len=${#val}
  if [[ "$len" -le "$shown" ]]; then
    printf '%s' "$(i18n__t secret.masked)"
    return
  fi
  local stars tail
  tail="${val: -$shown}"
  stars=$(printf '%*s' "$((len - shown))" '' | tr ' ' '*')
  printf '%s%s' "$stars" "$tail"
}

# ---- Pilihan menu ------------------------------------------------------------------
common__menu_choice() {
  # $@ = senarai pilihan; mengembalikan indeks (1-based) yang dipilih, 0 untuk batal.
  local -a items=("$@")
  local i=1 sel
  for item in "${items[@]}"; do
    printf '   %d) %s\n' "$i" "$item"
    i=$((i+1))
  done
  printf '   0) %s\n' "$(i18n__t menu.exit)"
  read -r -p "> " sel
  if [[ "$sel" =~ ^[0-9]+$ ]] && (( sel >= 0 && sel <= ${#items[@]} )); then
    printf '%s' "$sel"
  else
    printf '0'
  fi
}

# ---- HERMES_HOME ---------------------------------------------------------------
common__hermes_home() {
  printf '%s' "${HERMES_HOME:-${HOME}/.hermes}"
}

# ---- Format tempoh (saat -> "M:SS" / "H:MM:SS") ----------------------------------
fmt_dur() {
  local s="${1:-0}" m h
  s=$(( s > 0 ? s : 0 ))
  h=$(( s / 3600 )); m=$(( (s % 3600) / 60 )); s=$(( s % 60 ))
  if [[ $h -gt 0 ]]; then printf '%d:%02d:%02d' "$h" "$m" "$s"; else printf '%d:%02d' "$m" "$s"; fi
}

# ---- Cari & jalankan launcher Hermes (PATH sudo mungkin tak sertakan ~/.local/bin) ----
common__hermes_bin() {
  for cand in "$HOME/.local/bin/hermes" "/root/.local/bin/hermes" "/usr/local/bin/hermes" "/usr/bin/hermes"; do
    [[ -x "$cand" ]] && { printf '%s' "$cand"; return 0; }
  done
  PATH="$HOME/.local/bin:/root/.local/bin:$PATH" command -v hermes 2>/dev/null || true
}

# hx — pembungkus seragam untuk memanggil `hermes` dengan PATH betul.
# Gunakan `hx ...` di mana-mana modul menggantikan `hermes ...` langsung.
hx() {
  PATH="$HOME/.local/bin:/root/.local/bin:$PATH" "$(common__hermes_bin)" "$@"
}

# ---- Cleanup trap -----------------------------------------------------------------
common__cleanup() {
  # Tiada fail sementara di peringkat teras buat masa ini.
  :
}

common__toggle_lang() {
  local cur="$I18N_LANG"
  if [[ "$cur" == "ms" ]]; then
    HERMES_SETUP_LANG="en"; I18N_LANG="en"
  else
    HERMES_SETUP_LANG="ms"; I18N_LANG="ms"
  fi
  i18n__t app.lang_toggled 2>/dev/null || echo "Language: $I18N_LANG"
}

common__init_color
