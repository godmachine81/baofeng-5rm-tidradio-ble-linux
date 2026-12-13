#!/usr/bin/env bash
set -euo pipefail

DATA="$HOME/.local/share/baofeng-5rm-tidradio-ble-linux"
CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/baofeng-ble"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/baofeng-ble"
OLD_CACHE="$HOME/.cache/baofeng-ble"
CONF="$CFG_DIR/adapter.env"
PORT="$STATE_DIR/ttyBLE"
SCAN_ALL="$STATE_DIR/ble-scan-all.txt"
LOG="$STATE_DIR/tidradio-gatt.txt"

mkdir -p "$CFG_DIR" "$STATE_DIR"

if [ ! -f "$CONF" ] && [ -f "$OLD_CACHE/adapter.env" ]; then
  cp -n "$OLD_CACHE/adapter.env" "$CONF" || true
fi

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

SVC="${SAVED_SVC:-}"
WRITE_UUID="${SAVED_WRITE:-}"
NOTIFY_UUID="${SAVED_NOTIFY:-}"

if [ -z "$SVC" ] || [ -z "$WRITE_UUID" ] || [ -z "$NOTIFY_UUID" ] || [ "${SCAN_ONLY:-0}" = "1" ]; then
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
    "0000ff00-0000-1000-8000-00805f9b34fb",
    "0000ffe0-0000-1000-8000-00805f9b34fb",
    "0000fff0-0000-1000-8000-00805f9b34fb",
    "0000ae00-0000-1000-8000-00805f9b34fb",
    "0000ae30-0000-1000-8000-00805f9b34fb",
    "6e400001-b5a3-f393-e0a9-e50e24dcca9e",
)

services = {}
cur_svc = None
for line in text.splitlines():
    s = line.strip()
    m = uuid_re.search(s)
    if not m:
        continue
    u = m.group(1).lower()
    if s.upper().startswith("SERVICE "):
        cur_svc = u
        services.setdefault(cur_svc, [])
    elif s.upper().startswith("CHARACTERISTIC ") and cur_svc:
        services[cur_svc].append((u, s.lower()))

skip_svcs = {
    "00001800-0000-1000-8000-00805f9b34fb",
    "00001801-0000-1000-8000-00805f9b34fb",
    "0000180a-0000-1000-8000-00805f9b34fb",
    "0000180f-0000-1000-8000-00805f9b34fb",
}

ordered = [s for s in svc_pref if s in services]
ordered += [s for s in services if s not in ordered and s not in skip_svcs]

svc = ""
w_uuid = ""
n_uuid = ""
for cand in ordered:
    chars = services[cand]
    if cand == "0000ff00-0000-1000-8000-00805f9b34fb":
        by_id = {u: desc for u, desc in chars}
        w_ff = "0000ff02-0000-1000-8000-00805f9b34fb"
        n_ff = "0000ff01-0000-1000-8000-00805f9b34fb"
        if w_ff in by_id and n_ff in by_id:
            svc, w_uuid, n_uuid = cand, w_ff, n_ff
            break
    cw = ""
    cn = ""
    for u, desc in chars:
        if not cw and "write" in desc:
            cw = u
        if not cn and ("notify" in desc or "indicate" in desc):
            cn = u
    if cw and cn:
        svc, w_uuid, n_uuid = cand, cw, cn
        break

print(f"{svc} {w_uuid} {n_uuid}")
PY
)
fi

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
favs = [x.strip() for x in raw_favs.split(",") if x.strip() and not x.strip().endswith("/.cache/baofeng-ble/ttyBLE")]
if port not in favs:
    favs.insert(0, port)
cp.set("state", "favorite_ports", ", ".join(favs))
with cfg_path.open("w", encoding="utf-8") as fh:
    cp.write(fh)
PY

if [ "${SCAN_ONLY:-0}" = "1" ]; then
  echo "Detected MAC=$MAC SVC=$SVC W=$WRITE_UUID R=$NOTIFY_UUID"
  exit 0
fi

if [ -L "$PORT" ] || [ -e "$PORT" ]; then
  mv -f "$PORT" "${PORT}.prev"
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

while true; do
  "$DATA/venv/bin/ble-serial" "${ARGS[@]}" || true
  if [ -L "$PORT" ] || [ -e "$PORT" ]; then
    mv -f "$PORT" "${PORT}.prev"
  fi
  sleep 1
done
