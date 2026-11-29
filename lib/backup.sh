#!/usr/bin/env bash
# =============================================================================
# backup.sh — Backup & pulihkan (Fasa 3)
# =============================================================================

backup__menu() {
  common__box "$(i18n__t bk.title)"
  echo
  common__require_hermes || return 0

  echo "  1) $(i18n__t bk.create)"
  echo "  2) $(i18n__t bk.quick)"
  echo "  3) $(i18n__t bk.restore)"
  echo "  0) $(i18n__t menu.exit)"
  echo
  local sel
  read -r -p "> " sel
  echo
  case "$sel" in
    1) backup__create ;;
    2) backup__quick ;;
    3) backup__restore ;;
  esac
}

backup__create() {
  common__info "$(i18n__t bk.create)..."
  local out
  out="$(hx backup 2>&1)"
  local rc=$?
  if [[ $rc -eq 0 ]]; then
    # Cuba ekstrak laluan fail backup daripada output
    local path
    path="$(echo "$out" | grep -oE '/[^ ]+hermes-backup-[^ ]+\.zip' | head -1)"
    if [[ -n "$path" ]]; then
      common__ok "$(printf "$(i18n__t bk.created)" "$path")"
    else
      common__ok "$(i18n__t common.done)"
    fi
  else
    common__fail "$(printf "$(i18n__t err.cmd_failed)" "hermes backup")"
  fi
}

backup__quick() {
  hx backup --quick -l "manual-$(date +%Y%m%d-%H%M%S)" 2>&1 | tail -5
}

backup__restore() {
  local path
  read -r -p "$(i18n__t bk.path_prompt) " path
  [[ -z "$path" || ! -f "$path" ]] && { common__fail "$(i18n__t common.notfound)"; return 1; }
  common__warn "$(i18n__t up.warn)"
  common__confirm || { common__info "$(i18n__t common.aborted)"; return 0; }
  hx import "$path"
  local rc=$?
  [[ $rc -eq 0 ]] && common__ok "$(i18n__t common.done)" || common__fail "$(printf "$(i18n__t err.cmd_failed)" "hermes import")"
}
