#!/usr/bin/env bash
# =============================================================================
# update.sh — Kemas kini Hermes (Fasa 3) dengan mekanisme pemulihan
# =============================================================================

update__menu() {
  common__box "$(i18n__t up.title)"
  echo
  common__require_hermes || return 0

  echo "  1) $(i18n__t up.check)"
  echo "  2) $(i18n__t up.run)"
  echo "  0) $(i18n__t menu.exit)"
  echo
  local sel
  read -r -p "> " sel
  echo
  case "$sel" in
    1) update__check ;;
    2) update__run ;;
  esac
}

update__check() {
  hx update --check 2>&1
}

update__run() {
  common__warn "$(i18n__t up.warn)"
  common__confirm || { common__info "$(i18n__t common.aborted)"; return 0; }

  # Backup penuh sebelum update (mekanisme pemulihan)
  local backup_path
  backup_path="$(update__pre_backup)"
  common__info "Backup sebelum update: ${backup_path:-automatik}"

  local rc
  hx update 2>&1
  rc=$?

  if [[ $rc -eq 0 ]]; then
    common__ok "$(i18n__t up.done)"
  else
    common__fail "Kemas kini gagal (kod $rc)."
    common__info "Mencuba memulihkan gateway..."
    hx gateway restart 2>&1 | tail -3
    if [[ -n "$backup_path" && -f "$backup_path" ]]; then
      common__warn "Backup tersedia: $backup_path (gunakan menu Backup untuk pulihkan)."
    fi
  fi
}

update__pre_backup() {
  # Cuba buat backup penuh; kalau gagal, fallback kepada quick snapshot.
  local out path
  out="$(hx backup 2>&1)"
  path="$(echo "$out" | grep -oE '/[^ ]+hermes-backup-[^ ]+\.zip' | head -1)"
  if [[ -z "$path" ]]; then
    hx backup --quick -l "pre-update-$(date +%Y%m%d-%H%M%S)" >/dev/null 2>&1
    path=""
  fi
  printf '%s' "$path"
}
