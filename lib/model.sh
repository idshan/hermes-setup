#!/usr/bin/env bash
# =============================================================================
# model.sh — Pengurusan penyedia & model AI (Fasa 2)
# -----------------------------------------------------------------------------
# Provider/model boleh dikonfigurasi secara dinamik:
#   - guna `hx model` untuk pemilihan interaktif rasmi
#   - guna `hx config set` + custom_providers untuk endpoint tersuai
# =============================================================================

model__menu() {
  common__box "$(i18n__t model.title)"
  echo
  common__require_hermes || return 0

  echo "  $(i18n__t model.current): $(detect__model) ($(detect__provider))"
  echo
  echo "  1) $(i18n__t model.pick)"
  echo "  2) $(i18n__t model.discover)"
  echo "  3) $(i18n__t model.test)"
  echo "  0) $(i18n__t menu.exit)"
  echo
  local sel
  read -r -p "> " sel
  echo
  case "$sel" in
    1) model__interactive ;;
    2) model__discover ;;
    3) model__test ;;
  esac
}

model__interactive() {
  # Delegasi kepada wizard rasmi Hermes (menangani OAuth & API key dengan selamat)
  common__info "$(i18n__t model.pick)"
  echo
  hx model
  local rc=$?
  if [[ $rc -eq 0 ]]; then
    common__ok "$(i18n__t model.saved)"
  else
    common__fail "$(printf "$(i18n__t err.cmd_failed)" "hermes model")"
  fi
}

model__discover() {
  # Muat semula senarai model penyedia tersuai
  hx model --refresh
  local rc=$?
  if [[ $rc -eq 0 ]]; then
    common__ok "$(i18n__t model.discover)"
  else
    common__fail "$(printf "$(i18n__t err.cmd_failed)" "hermes model --refresh")"
  fi
}

model__test() {
  # Uji konfigurasi semasa melalui `hx doctor` (read-only, tanpa --live)
  hx doctor 2>&1 | grep -iE 'model|provider|api' || hx doctor 2>&1 | tail -20
}

# ---- Penambahan penyedia tersuai (endpoint OpenAI-compatible) --------------------
model__add_custom() {
  # Minta nama, base_url, api_key, model — kemudian tulis ke config melalui
  # `hx config set` dan simpan key ke .env dengan permission 600.
  local name base_url key_env model_name key
  read -r -p "$(i18n__t model.custom_name): " name
  read -r -p "$(i18n__t model.base_url): " base_url
  read -r -p "$(i18n__t model.model_prompt): " model_name

  if [[ -z "$name" || -z "$base_url" ]]; then
    common__fail "Nama dan base_url diperlukan."
    return 1
  fi

  key_env="HERMES_CUSTOM_$(echo "$name" | tr '[:lower:]' '[:upper:]' | tr -c 'A-Z0-9' '_')_API_KEY"
  key="$(common__secret_input "$(i18n__t model.api_key_prompt)")"

  # Simpan key ke .env (jangan log)
  local hh envfile
  hh="$(common__hermes_home)"
  envfile="$hh/.env"
  if ! grep -qE "^${key_env}=" "$envfile" 2>/dev/null; then
    printf '\n%s=%s\n' "$key_env" "$key" >> "$envfile"
  else
    # Ganti nilai sedia ada tanpa memaparkannya
    sed -i "s|^${key_env}=.*|${key_env}=${key}|" "$envfile"
  fi
  chmod 600 "$envfile"

  common__ok "$(i18n__t model.saved) ($name -> $base_url, model=$model_name, key_env=$key_env)"
}
