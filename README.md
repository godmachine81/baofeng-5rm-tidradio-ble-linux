# baofeng-5rm-tidradio-ble-linux

Shell helpers and desktop launchers for programming a Baofeng 5RM (and other K1-connector radios) on Linux over Bluetooth Low Energy using a TIDRADIO TD-BL-1 adapter, `ble-serial`, and a side-by-side build of CHIRP-next.

Everything lives under standard XDG directories and `/opt/chirp-next`. Your distribution's `/usr/bin/chirp` package and system Python stay untouched.

## What this repo is (and is not)

This repository only provides glue scripts, packaging wrappers, desktop entries, and setup notes written by Ricky Lance Poore (`godmachine81`, `tekpros@proton.me`). It does not include or claim authorship of any radio driver, serial bridge, Bluetooth stack, or GUI toolkit. Credit for those goes directly to their upstream projects:

- CHIRP / CHIRP-next: https://chirpmyradio.com and https://github.com/kk7ds/chirp
- ble-serial: https://github.com/Jakeler/ble-serial
- Bleak: https://github.com/hbldh/bleak
- BlueZ: https://www.bluez.org
- wxPython: https://wxpython.org
- pyserial: https://github.com/pyserial/pyserial

Helper scripts and documentation here are licensed under `GPL-3.0-or-later` (see `LICENSE`). Citation metadata covering only these helpers is in `CITATION.cff`.

## Requirements

- Linux with BlueZ (`bluetoothd` running) and a working BLE adapter
- Python 3 with `venv` and `pip`
- `git` and `curl`
- `sudo` access for group membership and optional package installation

The installer handles distro build and runtime dependencies across `dnf` (Fedora), `apt-get` (Debian/Ubuntu), `pacman` (Arch), and `zypper` (openSUSE).

## Install

Clone the repository and run the installer from inside it:

    git clone https://github.com/godmachine81/baofeng-5rm-tidradio-ble-linux.git

    cd baofeng-5rm-tidradio-ble-linux
    ./scripts/install.sh

What `./scripts/install.sh` does step by step:

1. Adds your user to `dialout`, `uucp`, and `bluetooth` (skipping any group that does not exist on your distro).
2. Creates a dedicated virtual environment for `ble-serial` so system Python packages are not modified.
3. Installs Python/wxWidgets/packaging prerequisites for your package manager.
4. Asks whether to build a native package (`[1]`, `.rpm` or `.deb` targeting `/opt/chirp-next`) or install straight into `/opt/chirp-next` (`[2]`).
5. Installs CLI commands to `$HOME/.local/bin` and two application menu entries to `${XDG_DATA_HOME:-$HOME/.local/share}/applications`.
6. Offers to scan for your powered-on radio and BLE adapter right away, saves the detected MAC and GATT UUIDs, backs up any existing `$HOME/.chirp/chirp.config` to `chirp.config.bak`, and sets `ttyBLE` as the default port.

If the installer added you to a new group, log out and back in once before using serial or Bluetooth devices. Make sure `$HOME/.local/bin` is on your `PATH`.

## Usage

### Programming over BLE (TIDRADIO TD-BL-1)

1. Plug the TD-BL-1 into the radio's K1 port and power both on.
2. Launch **CHIRP-next (TIDRADIO BLE)** from your app menu, or run:

       chirp-next-tidradio

   To override the saved adapter address for a single run:

       TIDRADIO_MAC=XX:XX:XX:XX:XX:XX chirp-next-tidradio

3. In CHIRP-next, open **Radio -> Download From Radio** or **Radio -> Upload To Radio**, verify the port points to `${XDG_STATE_HOME:-$HOME/.local/state}/baofeng-ble/ttyBLE`, and pick your radio vendor and model.
4. Radios typically reboot right after a write, which drops the BLE link. `baofeng-ble-bridge` loops and recreates `ttyBLE` automatically after a short pause, so wait a couple of seconds before starting another transfer.
5. Closing CHIRP-next stops the background bridge process cleanly.

### Programming with a USB cable

Launch **CHIRP-next (Direct)** from your app menu, or run `chirp-next`, and choose your kernel serial device (usually `/dev/ttyUSB0` or `/dev/ttyACM0`). No BLE bridge is started.

### Running the bridge by itself

If you want to attach another serial tool or watch connection output directly:

    baofeng-ble-bridge
    baofeng-ble-bridge XX:XX:XX:XX:XX:XX
    SCAN_ONLY=1 baofeng-ble-bridge

`SCAN_ONLY=1` runs discovery, refreshes saved GATT UUIDs and `$HOME/.chirp/chirp.config`, and exits without opening the PTY.

### Updating CHIRP-next

    ./scripts/build-chirp-pkg.sh

Set `INSTALL_MODE=package` or `INSTALL_MODE=direct` to skip the prompt. The script checks `https://chirpmyradio.com` first (verifying `SHA256SUM` when reachable) and falls back to `https://github.com` if the archive host rejects `curl` with HTTP 403. Only `/opt/chirp-next` is updated.

## File locations

No usernames, hostnames, or adapter addresses are hardcoded in the scripts:

- Saved adapter MAC and GATT UUIDs:
  `${XDG_CONFIG_HOME:-$HOME/.config}/baofeng-ble/adapter.env`
- Virtual serial symlink and logs:
  `${XDG_STATE_HOME:-$HOME/.local/state}/baofeng-ble/ttyBLE`
  `${XDG_STATE_HOME:-$HOME/.local/state}/baofeng-ble/bridge-session.log`
  `${XDG_STATE_HOME:-$HOME/.local/state}/baofeng-ble/tidradio-gatt.txt`
- `ble-serial` virtual environment:
  `${XDG_DATA_HOME:-$HOME/.local/share}/baofeng-5rm-tidradio-ble-linux/venv`
- Side-by-side CHIRP-next tree:
  `/opt/chirp-next`
- Launchers:
  `$HOME/.local/bin/chirp-next`
  `$HOME/.local/bin/chirp-next-tidradio`
  `$HOME/.local/bin/baofeng-ble-bridge`
- Desktop entries:
  `${XDG_DATA_HOME:-$HOME/.local/share}/applications/chirp-next.desktop`
  `${XDG_DATA_HOME:-$HOME/.local/share}/applications/chirp-next-tidradio.desktop`
- CHIRP settings (original preserved at `$HOME/.chirp/chirp.config.bak`):
  `$HOME/.chirp/chirp.config`

## Troubleshooting

- **Permission denied on `/dev/ttyS0`:** `/dev/ttyS0` is an onboard motherboard serial port, not the radio. Use `${XDG_STATE_HOME:-$HOME/.local/state}/baofeng-ble/ttyBLE` for BLE or `/dev/ttyUSB*` / `/dev/ttyACM*` for USB cables.
- **Wrong or stale GATT UUIDs:** Re-run `SCAN_ONLY=1 baofeng-ble-bridge` with the adapter powered on and inspect `tidradio-gatt.txt` in `${XDG_STATE_HOME:-$HOME/.local/state}/baofeng-ble/`. On the TD-BL-1, the parser prefers service `0000ff00` with write `0000ff02` and notify `0000ff01`.
- **Transfers hang or drop mid-write:** Check `bridge-session.log` in `${XDG_STATE_HOME:-$HOME/.local/state}/baofeng-ble/`. `ble-serial` runs with `-m 20` (20-byte MTU) for compatibility with K1 BLE dongles; keep the adapter close to the host Bluetooth radio during writes.
- **GUI fails to open from a remote shell:** `chirp-next` falls back to `DISPLAY=:0` when `/tmp/.X11-unix/X0` is present, but Wayland sessions should launch from the desktop menu or a terminal inside the graphical session.
