# baofeng-5rm-tidradio-ble-linux

Beginner-friendly Linux setup for programming a **Baofeng 5RM**
(and other radios) using the latest **CHIRP-next** installed
**side-by-side** with your distro's official chirp or vendor packages.

## What Gets Installed (Zero Conflicts)

- **Isolated CHIRP-next (/opt/chirp-next):** Packaged as
  chirp-next-local (RPM on Fedora/openSUSE, .deb on Debian/Ubuntu,
  or direct /opt/chirp-next install on Arch and other distros).
  Your system /usr/bin/chirp stays completely untouched.
- **Isolated BLE venv (~/.local/share/baofeng-5rm-tidradio-ble-linux/venv):**
  Keeps ble-serial separate from system Python.
- **Two CLI commands (~/.local/bin):**
  - chirp-next: opens CHIRP-next directly (for normal USB cables).
  - chirp-next-tidradio: starts the TIDRADIO BLE bridge, opens
    CHIRP-next, and shuts the bridge down when CHIRP-next closes.
- **Two app-menu icons (~/.local/share/applications):**
  - **CHIRP-next (Direct)**: uses the CHIRP icon, no BLE bridge.
  - **CHIRP-next (TIDRADIO BLE)**: uses the CHIRP icon and manages BLE.

## Step-by-Step Setup (Beginner Guide)

1. Clone this repository and run the installer:

       git clone https://github.com/godmachine81/baofeng-5rm-tidradio-ble-linux.git
       cd baofeng-5rm-tidradio-ble-linux
       ./scripts/install.sh

2. Make sure ~/.local/bin is in your PATH.

## Program Your Baofeng 5RM Over Bluetooth (BLE)

1. Plug the **TIDRADIO KIT (TD-BL-1)** into your Baofeng 5RM and power both on.
2. Open **CHIRP-next (TIDRADIO BLE)** from your app menu (or run chirp-next-tidradio).
   To use another MAC address: TIDRADIO_MAC=XX:XX:XX:XX:XX:XX chirp-next-tidradio.
3. In CHIRP-next, click **Radio -> Download From Radio**:
   - **Port:** Choose **Custom...** and enter /home/<your-username>/.cache/baofeng-ble/ttyBLE
   - **Vendor:** Baofeng
   - **Model:** 5RM
4. After uploading, the radio reboots and drops Bluetooth. Close and
   reopen **CHIRP-next (TIDRADIO BLE)** before another read or write.

## Use CHIRP-next Without TIDRADIO (USB Cables)

Open **CHIRP-next (Direct)** from your app menu (or run chirp-next)
and pick your USB cable port (such as /dev/ttyUSB0).

## Update CHIRP-next Later

    ./scripts/build-chirp-pkg.sh

Fetches the newest next-YYYYMMDD release (falling back to the official
kk7ds/chirp GitHub repo on HTTP 403), builds for your host CPU arch,
and updates only /opt/chirp-next.

## Troubleshooting

- Bridge session log: ~/.cache/baofeng-ble/bridge-session.log
- Saved GATT service scan: ~/.cache/baofeng-ble/tidradio-gatt.txt
