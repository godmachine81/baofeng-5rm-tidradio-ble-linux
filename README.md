# baofeng-5rm-tidradio-ble-linux

Program a Baofeng 5RM on Linux over BLE using the
TIDRADIO KIT (TD-BL-1) K1 dongle and CHIRP-next.

## Persistence Layout

- `~/.local/share/baofeng-5rm-tidradio-ble-linux/venv`:
  persistent Python virtual environment (`ble-serial`).
- `~/.local/bin/baofeng-ble-bridge`:
  installed bridge command on `PATH`.
- `~/.cache/chirp-next-build/`:
  cached source tarballs, `SHA256SUM`, wheels, and
  built `.rpm` / `.deb` packages.
- `~/.cache/baofeng-ble/`:
  GATT logs (`tidradio-gatt.txt`) and `ttyBLE` PTY.
- System package (`chirp` upgraded via local package):
  built from official `archive.chirpmyradio.com`
  `chirp_next` source for the host CPU architecture.

## Install & Upgrade CHIRP-next

```bash
./scripts/install.sh
```

To rebuild and upgrade only CHIRP-next later:

```bash
./scripts/build-chirp-pkg.sh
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
