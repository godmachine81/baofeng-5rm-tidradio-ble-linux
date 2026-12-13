#!/usr/bin/env bash
set -euo pipefail

DATA="$HOME/.local/share/baofeng-5rm-tidradio-ble-linux"
BIN="$HOME/.local/bin"
mkdir -p "$DATA" "$BIN" "$HOME/.cache/baofeng-ble"

if [ ! -d "$DATA/venv" ]; then
  python3 -m venv "$DATA/venv"
fi
"$DATA/venv/bin/pip" install --upgrade pip ble-serial

if ! command -v chirp >/dev/null 2>&1; then
  if command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y chirp
  fi
fi

install -m 755 "$(dirname "$0")/bridge.sh" \
  "$BIN/baofeng-ble-bridge"
echo "Installed to $DATA and $BIN/baofeng-ble-bridge"
