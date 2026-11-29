#!/usr/bin/env bash
# =============================================================================
# status.sh — Status sistem & diagnostik (Fasa 1)
# =============================================================================

status__show() {
  common__box "$(i18n__t status.title)"
  echo
  common__require_hermes || return 0

  local ver method pydir py model prov envp gwup gwtm disk sysup sysmem
  ver="$(detect__hermes_version)"
  method="$(detect__install_method)"
  pydir="$(detect__install_dir)"
  py="$(detect__python)"
  model="$(detect__model)"
  prov="$(detect__provider)"
  envp="$(detect__env_perm)"
  gwup="$(detect__gateway_uptime)"
  gwtm="$(detect__gateway_mem)"
  disk="$(detect__disk_usage)"
  sysup="$(detect__system_uptime)"
  sysmem="$(detect__system_mem)"

  printf '  %-22s : %s\n' "$(i18n__t status.version)" "${ver:-$(i18n__t common.unknown)}"
  printf '  %-22s : %s\n' "$(i18n__t status.install)" "${method:-$(i18n__t common.unknown)}"
  printf '  %-22s : %s\n' "$(i18n__t status.python)" "${py:-$(i18n__t common.unknown)}"
  printf '  %-22s : %s\n' "$(i18n__t status.model)" "${model:-$(i18n__t common.unknown)}"
  printf '  %-22s : %s\n' "$(i18n__t status.provider)" "${prov:-$(i18n__t common.unknown)}"
  if [[ -n "$envp" ]]; then
    printf '  %-22s : %s\n' "$(i18n__t status.env)" "$(printf "$(i18n__t status.env_ok)" "$envp")"
  else
    printf '  %-22s : %s\n' "$(i18n__t status.env)" "$(i18n__t status.env_missing)"
  fi
  printf '  %-22s : %s\n' "$(i18n__t status.disk)" "$disk"
  printf '  %-22s : %s\n' "$(i18n__t status.gateway)" "$(detect__gateway_active)"
  # Uptime: gateway dahulu; bila gateway tak aktif, fallback ke uptime sistem.
  printf '  %-22s : %s\n' "$(i18n__t status.uptime)" "${gwup:-${sysup:-$(i18n__t common.unknown)}}"
  # Memori: proses gateway dahulu; bila tiada, fallback ke RAM sistem (used/total).
  if [[ -n "$gwtm" ]]; then
    printf '  %-22s : %s\n' "$(i18n__t status.mem)" "$(numfmt --to=iec <<< "$gwtm" 2>/dev/null || echo "$gwtm")"
  elif [[ -n "$sysmem" ]]; then
    printf '  %-22s : %s\n' "$(i18n__t status.mem)" "$sysmem"
  fi
  echo
  echo "  $(i18n__t status.running_jobs)"
  echo "  ───────────────────────────"
  # Senarai platform yang disambungkan (dari gateway status, tanpa rahsia)
  hx gateway status 2>/dev/null \
    | grep -E '✓|✗|⚠' \
    | grep -vE 'grep -E|├─|└─' \
    | sed -E 's/([0-9]{6,}:[^ `]+)/***/g' \
    | sed 's/^/    /'
  echo
}

status__doctor() {
  common__box "$(i18n__t doctor.title)"
  echo
  common__require_hermes || return 0
  common__info "$(i18n__t doctor.running)"
  echo
  # Jangan guna --live untuk elak panggilan rangkaian sebenar tanpa kebenaran.
  hx doctor 2>&1
  echo
}
