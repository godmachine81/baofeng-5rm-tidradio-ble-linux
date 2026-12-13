# Baofeng 5RM Wireless Programming (BLE + CHIRP)

Program a **Baofeng 5RM** radio wirelessly using a
**TIDRADIO TD-BL-1** Bluetooth Low Energy (BLE) adapter
and **CHIRP**. No cables and no hardcoded Bluetooth
addresses are required.

## What You Need

1. A Baofeng 5RM radio with a charged battery.
2. A TIDRADIO TD-BL-1 (or compatible) BLE adapter.
3. A computer running Linux (Fedora, Ubuntu/Debian,
   Arch, openSUSE, or Alpine) or macOS with Bluetooth.

## Step 1: Download This Repo

```bash
git clone https://github.com/godmachine81/baofeng-5rm-tidradio-ble-linux.git
cd baofeng-5rm-tidradio-ble-linux
```

## Step 2: Install CHIRP and BLE Tools

Run the installer once. It detects your OS and installs
system packages, `ble-serial`, and `CHIRP` inside
`~/.local/share/baofeng-5rm-tidradio-ble-linux/venv`:

```bash
./scripts/install-chirp.sh
```

On Linux, log out and log back in once after installing
so your new `dialout`/`uucp` and `bluetooth` group
permissions take effect.

## Step 3: Plug In and Power On

1. Plug the BLE adapter firmly into the side jack of
   the Baofeng 5RM.
2. Turn on the radio and turn up the volume slightly.
3. Turn on Bluetooth on your computer (do **not** pair
   the adapter in your desktop Bluetooth menu; the
   wrapper connects over BLE directly).

## Step 4: Launch CHIRP Over BLE

```bash
./scripts/chirp-ble
```

The wrapper scans for nearby adapters matching
`tidradio|td-bl-1|odmaster`, caches the selected ID in
`~/.cache/baofeng-5rm-tidradio-ble-linux/adapter_mac`,
creates a virtual serial port at
`~/.cache/baofeng-5rm-tidradio-ble-linux/ttyBLE0`,
and launches CHIRP. If more than one adapter is nearby,
pick its number from the list.

## Step 5: Read From the Radio First

1. In CHIRP, click **Radio** -> **Download From Radio**.
2. Set **Port** to
   `~/.cache/baofeng-5rm-tidradio-ble-linux/ttyBLE0`
   (type the full path if it is not in the dropdown).
3. Set **Vendor** to `Baofeng` and **Model** to `5RM`.
4. Click **OK** and save a backup `.img` file right away
   before editing channels.
5. When finished editing, click **Radio** ->
   **Upload To Radio**, then close CHIRP so the wrapper
   shuts down the BLE bridge cleanly.

## Troubleshooting

- **Switched to a different BLE adapter:**
  ```bash
  BLE_RESCAN=1 ./scripts/chirp-ble
  ```
- **Adapter not detected automatically:**
  Find its MAC (Linux) or UUID (macOS) and pass it:
  ```bash
  BLE_MAC=AA:BB:CC:DD:EE:FF ./scripts/chirp-ble
  ```
- **Bridge fails to start:** Read the log file at
  `~/.cache/baofeng-5rm-tidradio-ble-linux/ble-serial.log`.
- **Custom adapter name or GATT UUIDs:** Override
  `BLE_NAME_RE`, `BLE_PORT`, `BLE_WRITE_UUID`, or
  `BLE_READ_UUID` in your environment.
