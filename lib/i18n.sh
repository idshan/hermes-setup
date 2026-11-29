#!/usr/bin/env bash
# =============================================================================
# i18n.sh — Sistem terjemahan dwibahasa (ms / en)
# =============================================================================

declare -A I18N_MS=()
declare -A I18N_EN=()
I18N_LANG="ms"

i18n__set() {
  local key="$1" ms="$2" en="$3"
  I18N_MS["$key"]="$ms"
  I18N_EN["$key"]="$en"
}

i18n__init() {
  I18N_LANG="${1:-ms}"
  case "$I18N_LANG" in
    ms|en) ;;
    *) I18N_LANG="ms" ;;
  esac
  _i18n_load_ms
  _i18n_load_en
}

i18n__t() {
  local key="$1"
  if [[ "$I18N_LANG" == "en" ]]; then
    printf '%s' "${I18N_EN[$key]:-${I18N_MS[$key]:-$key}}"
  else
    printf '%s' "${I18N_MS[$key]:-$key}"
  fi
}

# ---- String Bahasa Melayu ------------------------------------------------------
_i18n_load_ms() {
  i18n__set app.title "MRDEBIAN · PENGURUS HERMES AGENT" "MRDEBIAN · HERMES AGENT MANAGER"
  i18n__set app.subtitle "Installer & pengurus awam MrDebian" "MrDebian public installer & manager"
  i18n__set app.prompt "Sila pilih tindakan:" "Please choose an action:"
  i18n__set app.continue "Tekan Enter untuk kembali ke menu..." "Press Enter to return to menu..."
  i18n__set app.bye "Keluar. Jumpa lagi!" "Goodbye!"
  i18n__set app.invalid_choice "Pilihan tidak sah." "Invalid choice."
  i18n__set app.confirm "Teruskan? [Y/t]:" "Proceed? [Y/n]:"

  i18n__set menu.status "Semak status sistem" "Check system status"
  i18n__set menu.doctor "Diagnostik penuh (doctor)" "Full diagnostics (doctor)"
  i18n__set menu.model "Sediakan / tukar model AI" "Set up / change AI model"
  i18n__set menu.telegram "Pengurusan bot Telegram" "Telegram bot management"
  i18n__set menu.gateway "Pengurusan gateway" "Gateway management"
  i18n__set menu.backup "Backup & pulihkan" "Backup & restore"
  i18n__set menu.update "Kemas kini Hermes" "Update Hermes"
  i18n__set menu.uninstall "Buang Hermes" "Uninstall Hermes"
  i18n__set menu.lang "Tukar bahasa (ms/en)" "Switch language (ms/en)"
  i18n__set menu.exit "Keluar" "Exit"

  i18n__set common.ok "OK" "OK"
  i18n__set common.gagal "GAGAL" "FAILED"
  i18n__set common.yes "y" "y"
  i18n__set common.no "t" "n"
  i18n__set common.done "Selesai." "Done."
  i18n__set common.notfound "Tidak dijumpai" "Not found"
  i18n__set common.running "Aktif" "Running"
  i18n__set common.stopped "Berhenti" "Stopped"
  i18n__set common.unknown "Tidak diketahui" "Unknown"
  i18n__set common.aborted "Dibatalkan." "Aborted."

  i18n__set err.root "Skrip ini mesti dijalankan sebagai root." "This script must run as root."
  i18n__set err.hermes_notfound "Perintah 'hermes' tidak dijumpai. Sila pasang Hermes dahulu." "'hermes' command not found. Install Hermes first."
  i18n__set err.cmd_failed "Arahan gagal: %s" "Command failed: %s"

  i18n__set status.title "STATUS SISTEM" "SYSTEM STATUS"
  i18n__set status.version "Versi Hermes" "Hermes version"
  i18n__set status.install "Kaedah pemasangan" "Install method"
  i18n__set status.python "Python" "Python"
  i18n__set status.model "Model semasa" "Current model"
  i18n__set status.provider "Penyedia" "Provider"
  i18n__set status.gateway "Gateway" "Gateway"
  i18n__set status.env "Fail .env" ".env file"
  i18n__set status.env_ok "Wujud (permission %s)" "Exists (perm %s)"
  i18n__set status.env_missing "Tiada" "Missing"
  i18n__set status.disk "Cakera HERMES_HOME" "HERMES_HOME disk"
  i18n__set status.mem "Memori proses" "Process memory"
  i18n__set status.uptime "Masa aktif" "Uptime"
  i18n__set status.running_jobs "Tindakan:" "Actions:"

  i18n__set doctor.title "DIAGNOSTIK HERMES (doctor)" "HERMES DIAGNOSTICS (doctor)"
  i18n__set doctor.running "Menjalankan diagnostik... (mungkin mengambil masa)" "Running diagnostics... (may take a while)"

  i18n__set model.title "PENYEDIA MODEL AI" "AI MODEL PROVIDER"
  i18n__set model.current "Model semasa" "Current model"
  i18n__set model.pick "Pilih penyedia:" "Choose a provider:"
  i18n__set model.custom_name "Nama penyedia" "Provider name"
  i18n__set model.base_url "URL asas (base_url)" "Base URL"
  i18n__set model.api_key "API key" "API key"
  i18n__set model.api_key_prompt "Masukkan API key (input disembunyikan):" "Enter API key (input hidden):"
  i18n__set model.model_prompt "Masukkan nama model:" "Enter model name:"
  i18n__set model.saved "Konfigurasi model disimpan." "Model configuration saved."
  i18n__set model.test "Uji sambungan" "Test connection"
  i18n__set model.discover "Cari model (discover)" "Discover models"

  i18n__set tg.title "PENGURUSAN BOT TELEGRAM" "TELEGRAM BOT MANAGEMENT"
  i18n__set tg.token_prompt "Masukkan token bot (input disembunyikan):" "Enter bot token (input hidden):"
  i18n__set tg.owner_prompt "Masukkan ID pemilik (owner):" "Enter owner ID:"
  i18n__set tg.saved "Tetapan Telegram disimpan." "Telegram settings saved."
  i18n__set tg.test "Uji bot" "Test bot"
  i18n__set tg.enable "Aktifkan bot" "Enable bot"
  i18n__set tg.disable "Nyahaktifkan bot" "Disable bot"

  i18n__set gw.title "PENGURUSAN GATEWAY" "GATEWAY MANAGEMENT"
  i18n__set gw.restart_warn "Gateway akan dimulakan semula. Snapshot pantas dibuat dahulu." "Gateway will restart. A quick snapshot is taken first."
  i18n__set gw.status "Status gateway" "Gateway status"
  i18n__set gw.start "Mula gateway" "Start gateway"
  i18n__set gw.stop "Henti gateway" "Stop gateway"
  i18n__set gw.restart "Mula semula gateway" "Restart gateway"
  i18n__set gw.install "Pasang gateway sebagai service" "Install gateway as a service"
  i18n__set gw.log "Lihat log" "View logs"

  i18n__set bk.title "BACKUP & PULIHKAN" "BACKUP & RESTORE"
  i18n__set bk.create "Cipta backup penuh" "Create full backup"
  i18n__set bk.quick "Cipta snapshot pantas" "Create quick snapshot"
  i18n__set bk.restore "Pulihkan daripada backup" "Restore from backup"
  i18n__set bk.path_prompt "Laluan fail backup (.zip):" "Backup file path (.zip):"
  i18n__set bk.created "Backup dicipta: %s" "Backup created: %s"

  i18n__set up.title "KEMAS KINI HERMES" "UPDATE HERMES"
  i18n__set up.check "Semak kemas kini tersedia" "Check for available updates"
  i18n__set up.run "Jalankan kemas kini" "Run update"
  i18n__set up.warn "Kemas kini akan memulakan semula gateway. Backup automatik dibuat." "Update restarts the gateway. Automatic backup is taken."
  i18n__set up.done "Kemas kini selesai." "Update complete."

  i18n__set un.title "BUANG HERMES" "UNINSTALL HERMES"
  i18n__set un.warn "Ini akan membuang pemasangan Hermes. Data pengguna TIDAK dipadam." "This removes the Hermes installation. User data is NOT deleted."
  i18n__set un.confirm "Taip 'YA' untuk mengesahkan:" "Type 'YES' to confirm:"

  i18n__set secret.masked "*****" "*****"
}

_i18n_load_en() {
  # English strings are already stored via i18n__set third arg; nothing extra.
  :
}
