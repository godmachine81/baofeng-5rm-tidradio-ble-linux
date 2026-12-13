#!/usr/bin/env bash
set -euo pipefail

MAC="${1:-15:8F:2E:AC:E7:15}"
DATA="$HOME/.local/share/baofeng-5rm-tidradio-ble-linux"
CACHE="$HOME/.cache/baofeng-ble"
PORT="$CACHE/ttyBLE"
LOG="$CACHE/tidradio-gatt.txt"

mkdir -p "$CACHE"
"$DATA/venv/bin/ble-scan" -d "$MAC" | tee "$LOG"

if command -v wl-copy >/dev/null 2>&1; then
  wl-copy < "$LOG"
fi

PAT='0000(ffe0|fff0|ae30)-0000-1000-8000-00805f9b34fb'
PAT="${PAT}|6e400001-b5a3-f393-e0a9-e50e24dcca9e"
SVC="$(grep -ioE "$PAT" "$LOG" | head -n1 || true)"

ARGS=(-d "$MAC" -p "$PORT" -m 20)
if [ -n "$SVC" ]; then
  ARGS+=(-s "$SVC")
fi

exec "$DATA/venv/bin/ble-serial" "${ARGS[@]}"
