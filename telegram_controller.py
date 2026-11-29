#!/usr/bin/env python3
"""
telegram_controller.py — Kawalan hermes-setup melalui Telegram (Fasa 4)

Prinsip keselamatan:
  - OWNER-ONLY, DENY-BY-DEFAULT: hanya ID dalam TELEGRAM_ALLOWED_USERS diterima.
    Sebarang pengguna lain diabaikan sepenuhnya (tiada maklum balas).
  - Setiap tindakan sensitif mesti disahkan (butang ya/tidak) sebelum dilaksana.
  - Log tidak pernah dihantar mentah; rahsia ditapis sebelum dihantar.
  - Tiada token/API key dicetak.

Gunaan:
  python3 telegram_controller.py
  (membaca token & owner daripada ~/.hermes/.env)
"""

import os
import re
import sys
import subprocess
from pathlib import Path

# ---- Konfigurasi -----------------------------------------------------------
HERMES_HOME = Path(os.environ.get("HERMES_HOME", str(Path.home() / ".hermes")))
ENV_FILE = HERMES_HOME / ".env"

def load_env(path: Path) -> dict:
    env = {}
    if not path.exists():
        return env
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, _, v = line.partition("=")
        env[k.strip()] = v.strip()
    return env

ENV = load_env(ENV_FILE)
BOT_TOKEN = ENV.get("TELEGRAM_BOT_TOKEN", "")
OWNER_IDS = {
    x.strip()
    for x in ENV.get("TELEGRAM_ALLOWED_USERS", "").split(",")
    if x.strip()
}

if not BOT_TOKEN:
    print("[GAGAL] TELEGRAM_BOT_TOKEN tidak dijumpai dalam .env", file=sys.stderr)
    sys.exit(1)
if not OWNER_IDS:
    print("[GAGAL] TELEGRAM_ALLOWED_USERS kosong — kawalan dinyahaktifkan (deny-by-default)",
          file=sys.stderr)
    sys.exit(1)

# ---- Sekuriti: penapis rahsia -------------------------------------------------
SECRET_PATTERNS = [
    re.compile(r"\b\d{6,}:[A-Za-z0-9_-]{20,}\b"),          # token bot
    re.compile(r"\bsk-[A-Za-z0-9_-]{10,}\b"),               # API key
    re.compile(r"\b(dh_mcp|ghp|github_pat)_[A-Za-z0-9_-]{10,}\b"),
    re.compile(r"token [A-Za-z0-9_-]{10,}"),
]

def redact(text: str) -> str:
    for pat in SECRET_PATTERNS:
        text = pat.sub("***", text)
    return text

# ---- Pelaksanaan arahan (selamat) --------------------------------------------
ALLOWED_COMMANDS = {
    "status":   "status",
    "doctor":   "doctor",
    "model":    "model",
    "gateway":  "gateway",
    "backup":   "backup",
    "update":   "update",
    "uninstall": "uninstall",
    "help":     None,
}

SENSITIVE = {"restart", "update", "uninstall", "restore"}

SETUP_BIN = str(Path(__file__).resolve().parent / "hermes-setup")

def run_cmd(args) -> str:
    try:
        out = subprocess.run(
            [SETUP_BIN, *args], capture_output=True, text=True, timeout=120,
            cwd=str(Path(__file__).resolve().parent),
        )
        text = (out.stdout or "") + (out.stderr or "")
        return redact(text)[:3800]
    except subprocess.TimeoutExpired:
        return "Arahan tamat masa (120s)."
    except Exception as e:  # noqa
        return f"Ralat: {e}"

# ---- Bot (polling mudah tanpa library) -----------------------------------------
import json
import urllib.request
import urllib.parse

API = "https://api.telegram.org/bot" + BOT_TOKEN

def api(method: str, **params) -> dict:
    url = f"{API}/{method}"
    data = urllib.parse.urlencode(params).encode()
    req = urllib.request.Request(url, data=data)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode())

def send(chat_id: int, text: str):
    api("sendMessage", chat_id=chat_id, text=text[:4000])

def is_owner(user_id) -> bool:
    return str(user_id) in OWNER_IDS

def handle(update: dict):
    msg = update.get("message") or update.get("edited_message")
    if not msg:
        return
    text = (msg.get("text") or "").strip()
    user = msg.get("from", {})
    user_id = str(user.get("id", ""))

    # DENY-BY-DEFAULT: bukan owner -> abaikan sepenuhnya
    if not is_owner(user_id):
        return

    cmd = text.lstrip("/").lower().split()[0] if text.startswith("/") else text.lower()

    if cmd in ("help", "start", "menu", "mula"):
        send(int(msg["chat"]["id"]),
             "Arahan: /status /doctor /model /gateway /backup /update /uninstall")
        return

    if cmd not in ALLOWED_COMMANDS:
        send(int(msg["chat"]["id"]), "Arahan tidak dikenali. Hantar /help.")
        return

    # Pengesahan untuk tindakan sensitif
    if cmd in SENSITIVE:
        send(int(msg["chat"]["id"]), f"Tindakan '{cmd}' adalah sensitif.")
        send(int(msg["chat"]["id"]), f"Hantar /sah {cmd} untuk mengesahkan.")
        return

    out = run_cmd([cmd])
    send(int(msg["chat"]["id"]), out or "(tiada output)")

def handle_confirm(update: dict):
    msg = update.get("message")
    if not msg:
        return
    text = (msg.get("text") or "").strip()
    user_id = str(msg.get("from", {}).get("id", ""))
    if not is_owner(user_id):
        return
    parts = text.split()
    if len(parts) >= 2 and parts[0].lower() in ("/sah", "/confirm") and parts[1] in SENSITIVE:
        cmd = parts[1]
        out = run_cmd([cmd])
        send(int(msg["chat"]["id"]), out or "(tiada output)")

def main():
    offset = 0
    print("Pengawal Telegram hermes-setup aktif (owner-only).", flush=True)
    while True:
        try:
            resp = api("getUpdates", offset=offset, timeout=30)
            for upd in resp.get("result", []):
                offset = upd["update_id"] + 1
                handle(upd)
                handle_confirm(upd)
        except Exception as e:  # noqa
            # Elak gelung sibuk ketika rangkaian terganggu
            print(f"Ralat polling: {e}", file=sys.stderr, flush=True)
            import time
            time.sleep(5)

if __name__ == "__main__":
    main()
