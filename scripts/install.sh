#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
DATA="$HOME/.local/share/baofeng-5rm-tidradio-ble-linux"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
PREFIX="/opt/chirp-next"

mkdir -p "$DATA" "$BIN" "$APPS" "$HOME/.local/share/icons"
mkdir -p "$HOME/.cache/baofeng-ble"

for grp in dialout uucp bluetooth; do
  if getent group "$grp" >/dev/null 2>&1; then
    if ! id -nG "$USER" | tr ' ' '\n' | grep -qx "$grp"; then
      sudo usermod -aG "$grp" "$USER"
    fi
  fi
done

if [ ! -d "$DATA/venv" ]; then
  python3 -m venv "$DATA/venv"
fi
"$DATA/venv/bin/pip" install --upgrade pip ble-serial

if command -v dnf >/dev/null 2>&1; then
  PKGS=(rpm-build python3-pip python3-setuptools python3-wheel)
  PKGS+=(python3-wxpython4 python3-pyserial python3-yattag)
  PKGS+=(python3-requests python3-lark python3-suds)
  sudo dnf install -y "${PKGS[@]}"
elif command -v apt-get >/dev/null 2>&1; then
  sudo apt-get update
  PKGS=(dpkg-dev python3-pip python3-setuptools python3-wheel)
  PKGS+=(python3-wxgtk4.0 python3-serial python3-requests)
  PKGS+=(python3-lark python3-suds)
  sudo apt-get install -y "${PKGS[@]}"
elif command -v pacman >/dev/null 2>&1; then
  PKGS=(python-pip python-setuptools python-wheel python-wxpython)
  PKGS+=(python-pyserial python-yattag python-requests)
  PKGS+=(python-lark-parser python-suds)
  sudo pacman -Sy --needed --noconfirm "${PKGS[@]}"
elif command -v zypper >/dev/null 2>&1; then
  PKGS=(rpm-build python3-pip python3-setuptools python3-wheel)
  PKGS+=(python3-wxPython python3-pyserial python3-yattag)
  PKGS+=(python3-requests python3-lark python3-suds)
  sudo zypper install -y "${PKGS[@]}"
fi

"$HERE/build-chirp-pkg.sh"

install -m 755 "$HERE/bridge.sh" "$BIN/baofeng-ble-bridge"
install -m 755 "$HERE/chirp-next" "$BIN/chirp-next"
install -m 755 "$HERE/chirp-next-tidradio" "$BIN/chirp-next-tidradio"

ICON_NAME="chirp"
FOUND_ICON="$(find "$PREFIX" /usr/share -type f \( -name 'chirp.svg' -o -name 'chirp.png' \) 2>/dev/null | head -n1 || true)"
if [ -n "$FOUND_ICON" ]; then
  EXT="${FOUND_ICON##*.}"
  DEST_ICON="$HOME/.local/share/icons/chirp-next.${EXT}"
  cp -f "$FOUND_ICON" "$DEST_ICON"
  ICON_NAME="$DEST_ICON"
fi

cat << DESKTOP > "$APPS/chirp-next.desktop"
[Desktop Entry]
Type=Application
Name=CHIRP-next (Direct)
Comment=Launch isolated CHIRP-next without BLE wrapper
Exec=${BIN}/chirp-next
Icon=${ICON_NAME}
Terminal=false
Categories=HamRadio;Utility;Network;
DESKTOP

cat << DESKTOP > "$APPS/chirp-next-tidradio.desktop"
[Desktop Entry]
Type=Application
Name=CHIRP-next (TIDRADIO BLE)
Comment=Start TIDRADIO BLE bridge and launch CHIRP-next
Exec=${BIN}/chirp-next-tidradio
Icon=${ICON_NAME}
Terminal=false
Categories=HamRadio;Utility;Network;
DESKTOP

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APPS" >/dev/null 2>&1 || true
fi

if [ -t 0 ]; then
  echo ""
  read -r -p "Power on radio + BLE adapter to configure CHIRP now? [Y/n]: " DO_SCAN
  if [ "${DO_SCAN:-Y}" != "n" ] && [ "${DO_SCAN:-Y}" != "N" ]; then
    SCAN_ONLY=1 "$BIN/baofeng-ble-bridge"
  fi
fi

echo "Setup finished. Launch CHIRP-next (TIDRADIO BLE) to sync."
