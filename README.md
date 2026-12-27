# IoT Image Creator

Build Ubuntu Server images that install themselves and set up an IoT role, such as an MQTT broker
or a Node-RED gateway. Choose a role, run one command, and boot the image on an Intel x86-64
machine. It works on small boards with no display.

> **Warning:** a machine that boots one of these images erases its **largest disk** without
> asking. Disconnect any drive you want to keep, and label any media you make.

## How it works

1. You choose a role file from [yaml/](yaml/README.md).
2. `iot-creator.sh` adds your password and SSH key to a copy of it.
3. `iot-image-build.sh` puts that copy into an official Ubuntu Server ISO.
4. You boot a machine from the new ISO. It installs Ubuntu and powers off.
5. You remove the install media and turn the machine on. The role sets itself up on this first
   start.

The scripts only create the image. Writing it to USB or hosting it on a server is a separate step.

## Roles

| Role file | What you get |
| --- | --- |
| [base.yaml](yaml/base.md) | Minimal machine with SSH, a firewall and security updates |
| [container-host.yaml](yaml/container-host.md) | Docker and Docker Compose |
| [home-assistant.yaml](yaml/home-assistant.md) | Home Assistant automation hub |
| [metrics.yaml](yaml/metrics.md) | InfluxDB and Grafana for sensor data |
| [mqtt-broker.yaml](yaml/mqtt-broker.md) | Mosquitto MQTT broker |
| [node-red-gateway.yaml](yaml/node-red-gateway.md) | Node-RED for Modbus, serial and MQTT |
| [sdr.yaml](yaml/sdr.md) | Software-defined radio tools |

`base`, `mqtt-broker` and `node-red-gateway` have been installed and checked on a real system. The
others have passed configuration checks but haven't been installed yet.

## Requirements

**To build:** Ubuntu, Debian or WSL with `sudo` access, and free space of about three times the
size of the ISO.

**Target machine:** Intel x86-64 with at least 2 GB of memory, and wired Ethernet with DHCP and
internet access for the install. WiFi can be set up afterwards. See the
[full requirements](iot-image-build.md#target-machine).

## Quick start

1. Clone the repo into your home directory, enter the clone directory, and create 
   the named directory for source Ubuntu ISO to base your images on

   ```bash
   cd ~
   git clone https://github.com/joecupano/iot-image-creator.git
   cd ~/iot-image-creator
   mkdir source-iso
   mkdir iso-work
   ```

2. Download the Ubuntu Server 24.04 ISO (`live-server-amd64`) from
   [releases.ubuntu.com](https://releases.ubuntu.com/24.04/) 
   into ~/iot-image-creator/source-iso

2. From this folder, set up the work folder:

   ```bash
   cp -r iot-creator.sh iot-image-build.sh yaml ~/iot-image-creator/iso-work/
   cp /path/to/ubuntu-24.04.x-live-server-amd64.iso ~/iso-work/ubuntu-edge-sdr-autoinstall.iso
   ```

   The ISO must have exactly that name, whichever role you build.

3. If you don't have an SSH key at `~/.ssh/id_ed25519.pub`, create one:

   ```bash
   ssh-keygen -t ed25519
   ```

4. Build an image. You choose the machine's password at this point:

   ```bash
   cd ~/iso-work
   ./iot-creator.sh mqtt-broker.yaml
   ```

5. The image is saved as `~/ubuntu-edge-sdr-autoinstall.iso`. The next build overwrites it, so
   rename it if you want to keep it.

6. After installing, connect with your SSH key:

   ```bash
   ssh iot@<address>
   ```

The username is `iot`. The password is for `sudo` and the machine's own console; SSH accepts only
your key.

## What's in this project

| Path | Purpose |
| --- | --- |
| [iot-creator.sh](iot-creator.sh) | Builds an image from a role file; the script you normally run |
| [iot-image-build.sh](iot-image-build.sh) | Unpacks, changes and rebuilds the Ubuntu ISO |
| [iot-image-build.md](iot-image-build.md) | Build guide: requirements, each step, serial console and error messages |
| [yaml/](yaml/README.md) | Role files, each with its own guide |

To make your own role, start with [Add a role](yaml/README.md#add-a-role).

## Security

- Images contain your password hash and SSH public key. Don't share them publicly.
- The role files in this project contain only placeholders. Keep real credentials out of them.
- Several services aren't encrypted by default. Use them on a trusted network, and read the
  [security notes](yaml/README.md#security-notes) before deploying.
