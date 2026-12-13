#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
DATA="$HOME/.local/share/baofeng-5rm-tidradio-ble-linux"
BIN="$HOME/.local/bin"
mkdir -p "$DATA" "$BIN" "$HOME/.cache/baofeng-ble"

if [ ! -d "$DATA/venv" ]; then
  python3 -m venv "$DATA/venv"
fi
"$DATA/venv/bin/pip" install --upgrade pip ble-serial

if command -v dnf >/dev/null 2>&1; then
  sudo dnf install -y rpm-build python3-pip \
    python3-setuptools python3-wheel \
    python3-wxpython4 python3-pyserial python3-yattag
elif command -v apt-get >/dev/null 2>&1; then
  sudo apt-get update
  sudo apt-get install -y dpkg-dev python3-pip \
    python3-setuptools python3-wheel \
    python3-wxgtk4.0 python3-serial
fi

"$HERE/build-chirp-pkg.sh"
install -m 755 "$HERE/bridge.sh" \
  "$BIN/baofeng-ble-bridge"
echo "Installed to $DATA and $BIN/baofeng-ble-bridge"
