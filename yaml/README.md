# Autoinstall library

Ready-made `autoinstall.yaml` files for Intel x86-64 machines, one per role. Each file
is complete on its own. Build an image from one with [iot-creator.sh](../iot-creator.sh) and an
Ubuntu Server 24.04 ISO.

> **Warning:** every file erases the **largest disk** in the machine without asking.
> Disconnect any drive you want to keep, or change `storage` first.

## Roles

| File | Guide | Role | Access after install |
| --- | --- | --- | --- |
| [base.yaml](base.yaml) | [Guide](base.md) | Minimal headless node; start here for a new role | SSH |
| [sdr.yaml](sdr.yaml) | [Guide](sdr.md) | Software-defined radio: RTL-SDR, HackRF, Airspy, rtl_433 | SSH |
| [mqtt-broker.yaml](mqtt-broker.yaml) | [Guide](mqtt-broker.md) | Mosquitto MQTT broker | Port 1883 |
| [home-assistant.yaml](home-assistant.yaml) | [Guide](home-assistant.md) | Home Assistant automation hub | `http://<address>:8123` |
| [metrics.yaml](metrics.yaml) | [Guide](metrics.md) | InfluxDB and Grafana for sensor data | Ports 8086 and 3000 |
| [node-red-gateway.yaml](node-red-gateway.yaml) | [Guide](node-red-gateway.md) | Node-RED for Modbus, serial and MQTT | Port 1880, through an SSH tunnel |
| [container-host.yaml](container-host.yaml) | [Guide](container-host.md) | Docker and Docker Compose only | SSH |

Every role is intended for machines with at least 2 GB of memory. Home Assistant and metrics
use the most, so choose 4 GB for those if you can. See the
[target machine requirements](../iot-image-build.md#target-machine).

Each guide explains what the file installs, how to log in, and how to set up and maintain the
role. Read [base.md](base.md) for the settings shared by every role.

## Use a file

1. Set up `~/iot-image-creator` as described in the [build guide](../iot-image-build.md#run-it).

2. To change the `hostname`, `timezone` or `keyboard`, edit the role file in
   `~/iot-image-creator/yaml`. Give each machine its own hostname.

3. Build the image:

   ```bash
   cd ~/iot-image-creator
   ./iot-creator.sh sdr.yaml
   ```

The script asks for a password and adds it, with your SSH public key, to a copy of the role file.
The password is used for `sudo` and for logging in at the machine. Leave the `CHANGE_ME` values in
the role files as they are, because the script replaces them in the copy.

The finished ISO contains your password hash and key, so don't share it publicly.

## What every role does

- Creates the user `iot`, with SSH access by key only.
- Installs security updates, hardware monitoring tools and the Intel microcode.
- Turns on the firewall, allowing SSH and the ports the role needs.
- **Powers off when the install finishes.** Remove the USB stick or detach the ISO, then
  turn the machine on. This avoids installing again in a loop.
- Finishes setting up the application on first boot. Docker roles also download their
  containers then, which can take several minutes.

The machine needs wired internet access with DHCP during the install and first boot. You can
[switch to WiFi](base.md#wifi) afterwards. No display is needed: you can follow the install on a
[serial console](../iot-image-build.md#watching-an-install-without-a-display).

## Check a new machine

```bash
ssh iot@<address>
sudo grep 'finished at' /var/log/cloud-init-output.log    # first-boot setup is complete
systemctl status iot-stack     # Docker roles with an application
sudo docker ps
```

Docker applications live in `/opt/iot-stack`. After editing `compose.yaml` there, run
`sudo systemctl restart iot-stack`.

## Security notes

- Docker opens the ports it publishes **even if the firewall doesn't allow them**. This
  affects `metrics.yaml`, any ports you publish on `container-host.yaml`, and
  `node-red-gateway.yaml` if you make its editor available on the network.
- MQTT, Home Assistant, InfluxDB and Grafana are not encrypted by default. Keep them on a
  trusted network, or put them behind a VPN or a proxy with TLS.
- Images tagged `stable`, and `influxdb:2`, change over time. Pin exact versions if every
  machine must be identical.

## Add a role

Copy `base.yaml`, then change the header, `hostname`, `packages` and `user-data`:

- `packages`: Ubuntu packages, added during the install.
- `user-data.write_files`: configuration files to create.
- `user-data.runcmd`: commands to run once on first boot. Open firewall ports here, for
  example `ufw allow 1883/tcp`.
