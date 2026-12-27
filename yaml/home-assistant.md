# home-assistant.yaml: home automation hub

[home-assistant.yaml](home-assistant.yaml) runs [Home Assistant](https://www.home-assistant.io/docs/)
in Docker. Home Assistant connects lights, sensors, switches and other smart devices, and
automates them from one place.

The account, disk, SSH, update and firewall settings are explained in
[base.md](base.md). This guide covers what this role adds.

**Memory:** 2 GB is the minimum. Choose 4 GB if you expect many devices or integrations.

## What it adds

| Item | Purpose |
| --- | --- |
| `docker.io`, `docker-compose-v2` | Run the container |
| `/etc/docker/daemon.json` | Limits logs to three 10 MB files per container |
| `/opt/iot-stack/compose.yaml` | Describes the Home Assistant container |
| `iot-stack.service` | Starts the container at boot, and retries every 30 seconds if the download fails |
| Firewall rule | Allows port 8123 |

## How the container is set up

| Setting | Why |
| --- | --- |
| `image: ...:stable` | The current stable release. It only changes when you update it. |
| `network_mode: host` | Shares the machine's network, which Home Assistant needs to discover devices |
| `./home-assistant:/config` | Keeps settings and history in `/opt/iot-stack/home-assistant` |
| `/etc/localtime` | Uses the machine's time zone |
| `/run/dbus` | Lets Home Assistant use the machine's built-in Bluetooth (BLE) |

This is the container version of Home Assistant. It has no add-on store; run extra services
as separate containers or on another machine.

## First login

1. Wait for the first boot to finish. The download can take several minutes.
2. Open `http://<address>:8123`.
3. Create the owner account. **Do this promptly**, because the first person to open the page
   can claim it.

## Add a Zigbee or Z-Wave adapter

1. Plug in the adapter and find its name:

   ```bash
   ls -l /dev/serial/by-id/
   ```

2. Edit `/opt/iot-stack/compose.yaml`. Uncomment the `devices` lines and use that name:

   ```yaml
       devices:
         - /dev/serial/by-id/YOUR_ADAPTER:/dev/ttyUSB0
   ```

3. Apply the change with `sudo systemctl restart iot-stack`.
4. In Home Assistant, add the integration and choose `/dev/ttyUSB0`. For Zigbee, use
   [ZHA](https://www.home-assistant.io/integrations/zha/). Z-Wave also needs a separate
   Z-Wave JS server.

Use the `by-id` name, because names like `/dev/ttyUSB0` can change when devices are moved. If
the adapter is unplugged, the container won't start.

## Connect to an MQTT broker

If you have a machine running [mqtt-broker.yaml](mqtt-broker.md), add the MQTT integration
with that machine's address, port 1883 and its generated login.

## Maintenance

| Task | Command |
| --- | --- |
| Status | `systemctl status iot-stack` and `sudo docker ps` |
| Log | `sudo docker logs home-assistant` |
| Restart | `sudo systemctl restart iot-stack` |
| Update | `cd /opt/iot-stack && sudo docker compose pull && sudo systemctl restart iot-stack` |

Back up `/opt/iot-stack` before updating. Stop the container so the database is copied
cleanly:

```bash
sudo systemctl stop iot-stack
sudo tar czf ~/home-assistant-backup.tar.gz -C /opt iot-stack
sudo systemctl start iot-stack
```

## Limits and security

- The page uses plain HTTP. For access from outside your network, use a VPN or a proxy with
  TLS. Don't forward port 8123 from your router.
- Only port 8123 is open. An integration that waits for incoming connections on another port
  needs its own rule, such as `sudo ufw allow <port>/tcp`.

[Back to the library](README.md)
