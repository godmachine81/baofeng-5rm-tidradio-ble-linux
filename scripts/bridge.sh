#!/usr/bin/env bash
set -euo pipefail

DATA="$HOME/.local/share/baofeng-5rm-tidradio-ble-linux"
CACHE="$HOME/.cache/baofeng-ble"
CONF="$CACHE/adapter.env"
PORT="$CACHE/ttyBLE"
SCAN_ALL="$CACHE/ble-scan-all.txt"
LOG="$CACHE/tidradio-gatt.txt"

mkdir -p "$CACHE"

if [ -f "$CONF" ]; then
  source "$CONF"
fi

MAC="${1:-${TIDRADIO_MAC:-${SAVED_MAC:-}}}"
if [ -z "$MAC" ]; then
  if [ -t 0 ]; then
    read -r -p "Power on radio + BLE adapter, press Enter: " _
  fi
  "$DATA/venv/bin/ble-scan" | tee "$SCAN_ALL"
  PAT_NAME='TIDRADIO|TD-BL|BLE|KIT'
  PAT_MAC='([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}'
  MAC="$(grep -iE "$PAT_NAME" "$SCAN_ALL" | grep -oE "$PAT_MAC" | head -n1 || true)"
  if [ -z "$MAC" ] && [ -t 0 ]; then
    read -r -p "Enter BLE adapter MAC address: " MAC
  fi
fi

if [ -z "$MAC" ]; then
  echo "No BLE adapter MAC detected."
  exit 1
fi

"$DATA/venv/bin/ble-scan" -d "$MAC" | tee "$LOG"

if command -v wl-copy >/dev/null 2>&1; then
  wl-copy < "$LOG"
fi

read -r SVC WRITE_UUID NOTIFY_UUID < <(python3 - "$LOG" << 'PY'
import pathlib, re, sys

text = pathlib.Path(sys.argv[1]).read_text(
    encoding="utf-8", errors="ignore"
)
u_pat = (
    r"([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-"
    r"[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})"
)
uuid_re = re.compile(u_pat)
svc_pref = (
    "0000ffe0-0000-1000-8000-00805f9b34fb",
    "0000fff0-0000-1000-8000-00805f9b34fb",
    "0000ae30-0000-1000-8000-00805f9b34fb",
    "6e400001-b5a3-f393-e0a9-e50e24dcca9e",
)

svc = ""
w_uuid = ""
n_uuid = ""
low = text.lower()
for cand in svc_pref:
    if cand in low:
        svc = cand
        break

skip = ("00001800-", "00001801-", "0000180a-", "00002a")
for line in text.splitlines():
    m = uuid_re.search(line)
    if not m:
        continue
    u = m.group(1).lower()
    if u.startswith(skip):
        continue
    ll = line.lower()
    if not w_uuid and (
        "write-without-response" in ll or "write" in ll
    ):
        w_uuid = u
    if not n_uuid and ("notify" in ll or "indicate" in ll):
        n_uuid = u

print(f"{svc} {w_uuid} {n_uuid}")
PY
)

cat << ENV > "$CONF"
SAVED_MAC="${MAC}"
SAVED_SVC="${SVC}"
SAVED_WRITE="${WRITE_UUID}"
SAVED_NOTIFY="${NOTIFY_UUID}"
ENV

CHIRP_CFG="$HOME/.chirp/chirp.config"
mkdir -p "$HOME/.chirp"
if [ -f "$CHIRP_CFG" ]; then
  cp -n "$CHIRP_CFG" "${CHIRP_CFG}.bak" || true
fi
python3 - "$CHIRP_CFG" "$PORT" << 'PY'
import configparser, pathlib, sys

cfg_path = pathlib.Path(sys.argv[1])
port = sys.argv[2]
cp = configparser.RawConfigParser()
if cfg_path.is_file():
    cp.read(cfg_path, encoding="utf-8")
if not cp.has_section("state"):
    cp.add_section("state")
cp.set("state", "last_port", port)
cp.set("state", "last_vendor", "Baofeng")
cp.set("state", "last_model", "5RM")
raw_favs = cp.get("state", "favorite_ports", fallback="")
favs = [x.strip() for x in raw_favs.split(",") if x.strip()]
if port not in favs:
    favs.insert(0, port)
cp.set("state", "favorite_ports", ", ".join(favs))
with cfg_path.open("w", encoding="utf-8") as fh:
    cp.write(fh)
PY

if [ "${SCAN_ONLY:-0}" = "1" ]; then
  echo "Detected MAC=$MAC and updated $CHIRP_CFG"
  exit 0
fi

ARGS=(-d "$MAC" -p "$PORT" -m 20)
if [ -n "$SVC" ]; then
  ARGS+=(-s "$SVC")
fi
if [ -n "$WRITE_UUID" ]; then
  ARGS+=(-w "$WRITE_UUID")
fi
if [ -n "$NOTIFY_UUID" ]; then
  ARGS+=(-r "$NOTIFY_UUID")
fi

exec "$DATA/venv/bin/ble-serial" "${ARGS[@]}"
