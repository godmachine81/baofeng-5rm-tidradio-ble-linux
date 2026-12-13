# baofeng-5rm-tidradio-ble-linux

Program a Baofeng 5RM on Fedora Linux over BLE using
the TIDRADIO KIT (TD-BL-1) K1 dongle and CHIRP.

## Persistence Layout

- `~/.local/share/baofeng-5rm-tidradio-ble-linux/venv`:
  persistent Python virtual environment (`ble-serial`).
- `~/.local/bin/baofeng-ble-bridge`:
  installed bridge command on `PATH`.
- `~/.cache/baofeng-ble/`:
  persistent logs (`tidradio-gatt.txt`) and `ttyBLE` PTY.
- System package (`chirp` via `dnf`):
  permanent system binary.

## Install

```bash
./scripts/install.sh
```

## Usage

1. Power on the radio and plug in `TIDRADIO KIT`.
2. Start the bridge (defaults to `15:8F:2E:AC:E7:15`):

```bash
baofeng-ble-bridge 15:8F:2E:AC:E7:15
```

3. Open CHIRP -> **Radio > Download From Radio**:
   - Port: `/home/<user>/.cache/baofeng-ble/ttyBLE`
   - Vendor: `Baofeng`
   - Model: `5RM`
4. Restart `baofeng-ble-bridge` after each write,
   since the radio reboots and drops the BLE link.

## Troubleshooting

- The GATT tree is saved to
  `~/.cache/baofeng-ble/tidradio-gatt.txt` and copied
  via `wl-copy` on Wayland.
- If `ble-serial` connects without moving bytes,
  pin write/notify characteristics with `-w <UUID>`
  and `-r <UUID>`.
