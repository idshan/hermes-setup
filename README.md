# hermes-setup — Pengurus Hermes Agent

Menu interaktif dwibahasa (Bahasa Melayu / English) untuk memasang dan mengurus
Hermes Agent pada VPS. Untuk installer awam MrDebian.

## Ciri

- **Menu interaktif** — tiada perlu hafal banyak arahan.
- **Status sebenar** — baca daripada sistem (versi, model, provider, gateway).
- **Rahsia dilindungi** — API key & token disembunyikan, permission `600`, tidak dilog.
- **Tindakan sensitif perlu pengesahan** — restart, update, uninstall.
- **Mekanisme pemulihan** — snapshot pantas sebelum restart/update.
- **Dwibahasa** — Bahasa Melayu lalai, English pilihan.
- **Idempotent** — selamat dijalankan berkali-kali tanpa merosakkan konfigurasi.

## Pemasangan (awam)

Cara paling mudah — satu arahan, pemasangan automatik tanpa prompt:

```bash
curl -fsSL https://raw.githubusercontent.com/idshan/hermes-setup/main/install.sh | sudo bash
```

Ataupun muat turun dulu (untuk semak sebelum jalan):

```bash
curl -fsSLo install.sh https://raw.githubusercontent.com/idshan/hermes-setup/main/install.sh
less install.sh
sudo bash install.sh
```

### Ciri pemasangan automatik

- **Progress bar 0–100%** — peratus berdasarkan fasa pemasangan yang benar-benar
  selesai (bukan anggaran masa).
- **Spinner beranimasi** — semasa proses lama (apt, git clone, build).
- **Progress muat turun sebenar** — `curl --progress-bar` untuk pemasang rasmi.
- **Non-interaktif** — tiada prompt "power Hermes?" / telemetri; Hermes dipasang
  dalam mod bebas (tiada akaun / API key diperlukan untuk mula).
- **Swap fallback** — sediakan swapfile 2Gi sementara bila RAM < 3Gi (elak OOM
  semasa build web UI pada VPS kecil).
- **Auto symlink** — `hermes` & `hermes-setup` terus boleh guna tanpa reload PATH.
- **Siap → terus menu** — bila dijalankan dalam terminal interaktif, installer
  buka menu pengurus secara automatik selepas 100%.

## Pemasangan (dari repo tempatan)

```bash
cd hermes-setup
chmod +x hermes-setup install.sh
./install.sh              # pasang Hermes (jika belum ada)
./hermes-setup            # buka menu pengurus
```

Untuk pasang sebagai arahan global (pilihan):

```bash
sudo ln -sf "$(pwd)/hermes-setup" /usr/local/bin/hermes-setup
hermes-setup --version
```

## Gunaan

```bash
./hermes-setup                     # menu interaktif
./hermes-setup --lang=en           # menu English
./hermes-setup status              # terus ke status
./hermes-setup doctor              # terus ke diagnostik
./hermes-setup model               # terus ke pengurusan model
./hermes-setup gateway             # terus ke pengurusan gateway
./hermes-setup backup              # terus ke backup/restore
./hermes-setup update              # terus ke kemas kini
./hermes-setup uninstall           # terus ke nyahpasang
```

## Struktur

```
hermes-setup               # skrip utama (menu)
install.sh                 # pemasang Hermes
telegram_controller.py     # kawalan Telegram owner-only (Fasa 4)
lib/
  i18n.sh                  # terjemahan ms/en
  common.sh                # utiliti (rahsia, pengesahan, menu, hx)
  detect.sh                # pengesanan sistem
  status.sh                # status & doctor (Fasa 1)
  model.sh                 # provider/model (Fasa 2)
  telegram.sh              # bot Telegram (Fasa 2)
  gateway.sh               # gateway (Fasa 3)
  backup.sh                # backup/restore (Fasa 3)
  update.sh                # update (Fasa 3)
  uninstall.sh             # uninstall (Fasa 3)
```

## Keselamatan

- Tiada secret dalam log, command line, atau fail sementara.
- `.env` sentiasa `chmod 600`.
- Log gateway ditapis sebelum dipaparkan (redaksi token).
- Fasa 4 (kawalan melalui Telegram) adalah **owner-only, deny-by-default** —
  hanya ID dalam `TELEGRAM_ALLOWED_USERS` diterima; bukan owner diabaikan sepenuhnya.
- Tindakan sensitif perlu pengesahan eksplisit (`/sah` di Telegram, `y` di CLI).

## Nota ujian (server ujian Ubuntu 24.04.5, 13.250.55.118)

Diuji penuh pemasangan sebenar Hermes v0.23.5 dan semua laluan menu.

### Isu ditemui & diperbaiki

1. **PATH sudo** — launcher Hermes di `~/.local/bin` tidak dalam PATH `sudo`.
   Diselesaikan dengan `find_hermes()` / `common__hermes_bin()` + pembungkus `hx`
   yang cari launcher secara eksplisit.
2. **cua-driver** — gagal tanpa `libXi.so.6`; `install.sh` kini pasang `libxi6`.
3. **Symlink patah** — panggilan global melalui `/usr/local/bin` tak jumpa lib;
   diselesaikan dengan `readlink -f` pada `BASH_SOURCE`.
4. **Gateway user vs system** — `hermes gateway install` lalai guna
   `systemctl --user` yang gagal pada VPS headless (tiada DBus user session).
   Diselesaikan dengan `--system` + `--run-as-user` (selaras dengan HERMES_HOME,
   elak config berpecah antara `/root/.hermes` dan `/home/<user>/.hermes`).
5. **Status gateway** — kini lapor `active`/`activating`/`inactive`/`failed`
   yang sebenar, bukan hanya aktif/tidak.

### Disahkan berfungsi (server ujian)

- `install.sh` — pemasangan penuh v0.23.5 + pengesanan pemasangan sedia ada.
- `hermes-setup status` / `doctor` — nilai sebenar, read-only.
- Semua submenu (model, telegram, gateway, backup, update, uninstall).
- `gateway install --system --run-as-user root` — service systemd dipasang & aktif.
- `gateway restart` — restart lancar dengan snapshot pantas.
- `uninstall` — nyahaktif & buang service, data pengguna dikekalkan.
- `backup --quick` — snapshot dicipta & boleh restore.
- `update --check` — lapor up-to-date.
- Panggilan global `/usr/local/bin/hermes-setup` — berfungsi selepas symlink.

### Had diketahui

- **Web UI build OOM (exit 137)** pada server RAM kecil (1.9Gi) — build web UI
  boleh gagal; pemasangan CLI tetap berjaya. Disyorkan minimum 2Gi RAM untuk
  pemasangan penuh dengan web UI.
