#!/usr/bin/env bash
set -euo pipefail

APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/baofeng-5rm-tidradio-ble-linux"
VENV_DIR="${CHIRP_VENV:-$APP_DIR/venv}"
mkdir -p "$APP_DIR"

has_cmd() { command -v "$1" >/dev/null 2>&1; }

install_sys_deps() {
  local os
  os="$(uname -s)"
  if [ "$os" = "Darwin" ]; then
    has_cmd brew || {
      printf 'Install Homebrew first.\n' >&2
      exit 1
    }
    brew install python@3.12 wxpython pipx || true
    return 0
  fi

  local id="" id_like=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    id="${ID:-}"
    id_like="${ID_LIKE:-}"
  fi

  case " $id $id_like " in
    *" fedora "*|*" rhel "*|*" centos "*)
      sudo dnf install -y \
        python3 python3-pip python3-virtualenv \
        python3-wxpython4 bluez dbus-libs git
      ;;
    *" debian "*|*" ubuntu "*)
      sudo apt-get update
      sudo apt-get install -y \
        python3 python3-pip python3-venv \
        python3-wxgtk4.0 bluez libdbus-1-dev git
      ;;
    *" arch "*|*" manjaro "*)
      sudo pacman -Sy --needed --noconfirm \
        python python-pip python-wxpython \
        bluez bluez-utils git
      ;;
    *" suse "*|*" opensuse "*)
      sudo zypper install -y \
        python3 python3-pip python3-wxPython \
        bluez git
      ;;
    *" alpine "*)
      sudo apk add \
        python3 py3-pip py3-wxpython bluez git
      ;;
    *)
      printf 'Unknown distro (%s); using venv.\n' \
        "${id:-unknown}"
      ;;
  esac
}

install_py_pkgs() {
  python3 -m venv --system-site-packages "$VENV_DIR"
  "$VENV_DIR/bin/pip" install --upgrade pip wheel
  "$VENV_DIR/bin/pip" install --upgrade ble-serial
  if ! has_cmd chirp && ! "$VENV_DIR/bin/python" \
    -c "import chirp" >/dev/null 2>&1; then
    "$VENV_DIR/bin/pip" install --upgrade chirp
  fi
}

install_sys_deps
install_py_pkgs

if [ "$(uname -s)" = "Linux" ] && has_cmd usermod; then
  for grp in dialout uucp bluetooth; do
    if getent group "$grp" >/dev/null 2>&1; then
      sudo usermod -aG "$grp" "$USER" || true
    fi
  done
fi

printf 'Installed CHIRP + ble-serial in %s\n' \
  "$VENV_DIR"
