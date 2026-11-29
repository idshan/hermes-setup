#!/usr/bin/env bash
# =============================================================================
# gateway.sh — Pengurusan gateway (Fasa 3)
# =============================================================================

gateway__menu() {
  common__box "$(i18n__t gw.title)"
  echo
  common__require_hermes || return 0

  echo "  1) $(i18n__t gw.status)"
  echo "  2) $(i18n__t gw.start)"
  echo "  3) $(i18n__t gw.stop)"
  echo "  4) $(i18n__t gw.restart)"
  echo "  5) $(i18n__t gw.install)"
  echo "  6) $(i18n__t gw.log)"
  echo "  0) $(i18n__t menu.exit)"
  echo
  local sel
  read -r -p "> " sel
  echo
  case "$sel" in
    1) gateway__status ;;
    2) gateway__start ;;
    3) gateway__stop ;;
    4) gateway__restart ;;
    5) gateway__install ;;
    6) gateway__log ;;
  esac
}

gateway__status() {
  hx gateway status 2>&1 | grep -vE 'dh_mcp_|--token|npm exec' | sed -E 's/(token [A-Za-z0-9_]+)/token ***/g'
}

gateway__start() {
  common__confirm && { hx gateway start; common__ok "$(i18n__t common.done)"; } || common__info "$(i18n__t common.aborted)"
}

gateway__stop() {
  common__confirm && { hx gateway stop; common__ok "$(i18n__t common.done)"; } || common__info "$(i18n__t common.aborted)"
}

gateway__restart() {
  # Backup pantas sebelum restart (mekanisme pemulihan)
  common__warn "$(i18n__t gw.restart_warn)"
  common__confirm || { common__info "$(i18n__t common.aborted)"; return 0; }
  hx backup --quick -l "pre-restart-$(date +%Y%m%d-%H%M%S)" >/dev/null 2>&1
  hx gateway restart
  local rc=$?
  if [[ $rc -eq 0 ]]; then
    common__ok "$(i18n__t common.done)"
  else
    common__fail "$(printf "$(i18n__t err.cmd_failed)" "hermes gateway restart")"
  fi
}

gateway__install() {
  common__confirm || { common__info "$(i18n__t common.aborted)"; return 0; }
  # --system: pasang sebagai service peringkat sistem (start at boot) — betul
  # untuk VPS headless (tiada DBus user session untuk `systemctl --user`).
  # --run-as-user: paksa user yang sama dengan pemilik HERMES_HOME supaya
  # gateway baca config/.env yang sama dengan installer (elak HERMES_HOME
  # berpecah antara /root/.hermes dan /home/<user>/.hermes).
  local run_as
  if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    run_as="root"
  else
    run_as="$(id -un)"
  fi
  if ! systemctl list-unit-files 2>/dev/null | grep -q '^hermes-gateway.service'; then
    hx gateway install --system --run-as-user "$run_as" --start-now --if-missing
  else
    common__info "hermes-gateway.service sudah wujud."
  fi
  local rc=$?
  if [[ $rc -eq 0 ]]; then
    common__ok "$(i18n__t common.done)"
  else
    common__fail "$(printf "$(i18n__t err.cmd_failed)" "hermes gateway install --system")"
  fi
}

gateway__log() {
  # Papar log tanpa rahsia. Tapis token/API key yang mungkin bocor.
  # Cuba system service dahulu; fallback ke user service.
  local unit_log=""
  if systemctl list-unit-files 2>/dev/null | grep -q '^hermes-gateway.service'; then
    unit_log="$(journalctl -u hermes-gateway.service -n 80 --no-pager 2>/dev/null)"
  fi
  if [[ -z "$unit_log" ]]; then
    unit_log="$(journalctl --user -u hermes-gateway -n 80 --no-pager 2>/dev/null)"
  fi
  printf '%s\n' "$unit_log" \
    | sed -E 's/([A-Za-z0-9_]{20,})/**REDACTED**/g; s/(token [A-Za-z0-9_]+)/token ***/g'
}
