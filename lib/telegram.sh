#!/usr/bin/env bash
# =============================================================================
# telegram.sh — Pengurusan bot Telegram (Fasa 2)
# -----------------------------------------------------------------------------
# Token & owner ID disimpan dalam .env (TELEGRAM_BOT_TOKEN, TELEGRAM_ALLOWED_USERS)
# dengan permission 600. Nilai tidak pernah dicetak.
# =============================================================================

telegram__menu() {
  common__box "$(i18n__t tg.title)"
  echo
  common__require_hermes || return 0

  echo "  1) $(i18n__t tg.token_prompt)"
  echo "  2) $(i18n__t tg.owner_prompt)"
  echo "  3) $(i18n__t tg.test)"
  echo "  4) $(i18n__t tg.enable)"
  echo "  5) $(i18n__t tg.disable)"
  echo "  0) $(i18n__t menu.exit)"
  echo
  local sel
  read -r -p "> " sel
  echo
  case "$sel" in
    1) telegram__set_token ;;
    2) telegram__set_owner ;;
    3) telegram__test ;;
    4) telegram__enable ;;
    5) telegram__disable ;;
  esac
}

telegram__envfile() { printf '%s/.env' "$(common__hermes_home)"; }

telegram__set_key() {
  # $1 = NAMA_PEMBOLEHUBAH, $2 = prompt, $3 = "secret"|"plain"
  local var="$1" prompt="$2" kind="$3" val
  if [[ "$kind" == "secret" ]]; then
    val="$(common__secret_input "$prompt")"
  else
    read -r -p "$prompt " val
  fi
  [[ -z "$val" ]] && { common__warn "$(i18n__t common.aborted)"; return 1; }

  local envfile
  envfile="$(telegram__envfile)"
  if grep -qE "^${var}=" "$envfile" 2>/dev/null; then
    sed -i "s|^${var}=.*|${var}=${val}|" "$envfile"
  else
    printf '\n%s=%s\n' "$var" "$val" >> "$envfile"
  fi
  chmod 600 "$envfile"
  common__ok "$(i18n__t tg.saved) ($var)"
}

telegram__set_token() {
  telegram__set_key "TELEGRAM_BOT_TOKEN" "$(i18n__t tg.token_prompt)" "secret"
}

telegram__set_owner() {
  # Owner disimpan sebagai senarai ID dipisahkan koma dalam TELEGRAM_ALLOWED_USERS.
  local envfile cur new
  envfile="$(telegram__envfile)"
  cur="$(grep -E '^TELEGRAM_ALLOWED_USERS=' "$envfile" 2>/dev/null | cut -d= -f2-)"
  read -r -p "$(i18n__t tg.owner_prompt) " new
  [[ -z "$new" ]] && { common__warn "$(i18n__t common.aborted)"; return 1; }
  telegram__set_key "TELEGRAM_ALLOWED_USERS" "" "skip" >/dev/null 2>&1 || true
  # Tulis senarai terus (append jika sudah ada)
  if [[ -n "$cur" ]]; then
    # elak duplikasi
    if ! grep -qE "(^|,)$new(,|$)" <<< "$cur"; then
      sed -i "s|^TELEGRAM_ALLOWED_USERS=.*|TELEGRAM_ALLOWED_USERS=${cur},${new}|" "$envfile"
    fi
  else
    sed -i "s|^TELEGRAM_ALLOWED_USERS=.*|TELEGRAM_ALLOWED_USERS=${new}|" "$envfile" 2>/dev/null \
      || printf '\nTELEGRAM_ALLOWED_USERS=%s\n' "$new" >> "$envfile"
  fi
  chmod 600 "$envfile"
  common__ok "$(i18n__t tg.saved) (TELEGRAM_ALLOWED_USERS)"
}

telegram__test() {
  # Ujian melalui gateway status (baca-sahaja), tidak dedah token.
  hx gateway status 2>&1 | grep -iE 'telegram|token|bot' | sed 's/`[0-9]*:\*\*\*`/`***`/g'
}

telegram__enable()  { sed -i '/^TELEGRAM_ENABLED=/d; /^# TELEGRAM_ENABLED=/d' "$(telegram__envfile)"; printf '\nTELEGRAM_ENABLED=true\n' >> "$(telegram__envfile)"; chmod 600 "$(telegram__envfile)"; common__ok "$(i18n__t tg.enable)"; }
telegram__disable() { sed -i '/^TELEGRAM_ENABLED=/d' "$(telegram__envfile)"; printf '\nTELEGRAM_ENABLED=false\n' >> "$(telegram__envfile)"; chmod 600 "$(telegram__envfile)"; common__ok "$(i18n__t tg.disable)"; }
