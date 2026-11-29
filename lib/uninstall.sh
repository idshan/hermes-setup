#!/usr/bin/env bash
# =============================================================================
# uninstall.sh — Buang Hermes (Fasa 3)
# -----------------------------------------------------------------------------
# Menyahpasang pemasangan Hermes TANPA memadam data pengguna (~/.hermes).
# Data hanya dipadam jika pengguna menaip pengesahan eksplisit.
# =============================================================================

uninstall__menu() {
  common__box "$(i18n__t un.title)"
  echo
  common__require_hermes || return 0

  common__warn "$(i18n__t un.warn)"
  echo
  local ans
  read -r -p "$(i18n__t un.confirm) " ans
  if [[ "$ans" != "YA" ]]; then
    common__info "$(i18n__t common.aborted)"
    return 0
  fi

  # 1. Hentikan dan buang service gateway
  if systemctl list-unit-files 2>/dev/null | grep -q '^hermes-gateway.service'; then
    common__info "Menghentikan & membuang hermes-gateway.service..."
    systemctl disable --now hermes-gateway.service >/dev/null 2>&1
    rm -f /etc/systemd/system/hermes-gateway.service
    rm -f /etc/systemd/system/multi-user.target.wants/hermes-gateway.service
    systemctl daemon-reload >/dev/null 2>&1
  fi

  # 2. Cuba gunakan uninstall rasmi jika wujud (gateway uninstall hanya untuk service)
  hx gateway uninstall >/dev/null 2>&1 || true

  # 3. Buang launcher hermes (cari lokasi sebenar, bukan command -v)
  local bin
  bin="$(common__hermes_bin 2>/dev/null || true)"
  common__info "Launcher Hermes: ${bin:-tidak dijumpai}"
  # Kami TIDAK padam /usr/local/lib/hermes-agent secara automatik bagi keselamatan;
  # pengguna boleh padam secara manual. Maklumkan sahaja.
  common__warn "Direktori pemasangan (cth. /usr/local/lib/hermes-agent) TIDAK dipadam secara automatik."
  common__info "Data pengguna kekal di: $(common__hermes_home)"
  common__ok "$(i18n__t common.done)"
}
