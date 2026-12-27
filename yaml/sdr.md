# sdr.yaml: software-defined radio receiver

[sdr.yaml](sdr.yaml) prepares a machine to receive radio signals with a USB receiver. It
installs drivers and command-line tools for RTL-SDR, HackRF and Airspy devices.

Nothing starts automatically, because the right program and frequency depend on what you want
to receive. This guide includes an example service.

The account, disk, SSH, update and firewall settings are explained in
[base.md](base.md). This guide covers what this role adds.

## What it adds

| Package | Purpose |
| --- | --- |
| `rtl-sdr` | Driver and tools for RTL-SDR receivers |
| `hackrf`, `airspy` | Tools for HackRF and Airspy receivers |
| `soapysdr-tools`, `soapysdr-module-all` | One common interface to many receiver types |
| `rtl-433` | Decodes wireless weather stations, thermometers, tyre sensors and similar devices |
| `direwolf` | Decodes APRS and packet radio |
| `multimon-ng` | Decodes pager and signalling formats such as POCSAG |

### Driver setting

RTL-SDR receivers use a chip made for TV tuners, so Linux normally loads a TV driver that
blocks the radio tools. The file `/etc/modprobe.d/blacklist-rtl-sdr.conf` prevents that. The
first boot also unloads the driver if it is already running.

The `iot` user can use the receivers without `sudo`, through the `plugdev` group.

## Check your receiver

| Receiver | Command |
| --- | --- |
| Any | `lsusb` |
| RTL-SDR | `rtl_test` (stop it with Ctrl+C) |
| HackRF | `hackrf_info` |
| Airspy | `airspy_info` |
| Through SoapySDR | `SoapySDRUtil --find` |

## Examples

These use an RTL-SDR. Only one program can use a receiver at a time.

**Wireless sensors.** The default frequency is 433.92 MHz. Use `-f 868M` or `-f 915M` for
other common sensor bands:

```bash
rtl_433
```

**Sensors to MQTT**, using a machine set up with [mqtt-broker.yaml](mqtt-broker.md):

```bash
rtl_433 -F "mqtt://<broker>:1883,user=iot,pass=<password>,events=rtl_433/events"
```

**Pager signals.** Replace the frequency with one used in your area:

```bash
rtl_fm -f <frequency> -s 22050 | multimon-ng -t raw -a POCSAG512 -a POCSAG1200 -a POCSAG2400 -
```

For APRS, see the [Direwolf documentation](https://github.com/wb2osz/direwolf). The frequency
varies by country.

## Run it automatically

This example runs `rtl_433` at every start and sends readings to MQTT.

1. Create `/etc/systemd/system/rtl433-mqtt.service`:

   ```ini
   [Unit]
   Description=Send rtl_433 readings to MQTT
   Wants=network-online.target
   After=network-online.target

   [Service]
   User=iot
   ExecStart=/usr/bin/rtl_433 -F "mqtt://<broker>:1883,user=iot,pass=<password>,events=rtl_433/events"
   Restart=always
   RestartSec=10

   [Install]
   WantedBy=multi-user.target
   ```

2. Protect the file, because it contains a password, and start the service:

   ```bash
   sudo chmod 600 /etc/systemd/system/rtl433-mqtt.service
   sudo systemctl daemon-reload
   sudo systemctl enable --now rtl433-mqtt
   ```

3. Read its log with `journalctl -u rtl433-mqtt -f`.

More options are in the [rtl_433 documentation](https://triq.org/rtl_433/).

## Troubleshooting

| Problem | What to try |
| --- | --- |
| `usb_claim_interface error -6` | Another program or the TV driver is using the receiver. Close it, or restart the machine. |
| `No supported devices found` | Unplug and reconnect the receiver, then check `lsusb` |
| Lost samples | Connect the receiver directly to the machine, not through a hub, and use a lower sample rate. USB 2.0 is enough for these receivers, but a small processor may not keep up with high rates. |
| Weak or no signals | Use a suitable antenna and move it away from the machine |

## Limits and the law

- The firewall only allows SSH. To share a receiver with `rtl_tcp`, run
  `sudo ufw allow 1234/tcp`. It has no login, so only do this on a trusted network.
- GNU Radio isn't included, because it adds hundreds of packages that don't suit a small machine
  with no display. Install it with `sudo apt install gnuradio` if you need it.
- HackRF can also transmit, which usually needs a licence. In some places, receiving or
  sharing certain signals, including pager messages, is restricted too. Check your local rules.

[Back to the library](README.md)
