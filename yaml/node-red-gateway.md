# node-red-gateway.yaml: protocol and automation gateway

[node-red-gateway.yaml](node-red-gateway.yaml) runs [Node-RED](https://nodered.org) in
Docker. In Node-RED you connect blocks in a web page to read from one system, change the
data and send it to another. For example, you can read a Modbus energy meter every minute
and publish the result to MQTT.

The account, disk, SSH, update and firewall settings are explained in
[base.md](base.md). This guide covers what this role adds.

## What it adds

| Item | Purpose |
| --- | --- |
| `docker.io`, `docker-compose-v2` | Run the container |
| `/etc/docker/daemon.json` | Limits logs to three 10 MB files per container |
| `/opt/iot-stack/compose.yaml` | Describes the Node-RED container |
| `iot-stack.service` | Starts the container at boot, and retries every 30 seconds if the download fails |

Flows, settings and added nodes are kept in a Docker volume, so they survive restarts and
updates.

## Open the editor

The editor has no login, and anyone who can open it can run code in the container. For that
reason it only listens on the machine itself. Reach it through an SSH tunnel:

1. On your own computer, run this and leave it open:

   ```bash
   ssh -L 1880:localhost:1880 iot@<address>
   ```

2. Open `http://localhost:1880` in your browser.

This also applies to web pages and dashboards you build in Node-RED. Flows can still make
outgoing connections to other devices as normal.

### Make it available on the network

[Set up a login](https://nodered.org/docs/user-guide/runtime/securing-node-red) first. Then
change the port in `/opt/iot-stack/compose.yaml` from `"127.0.0.1:1880:1880"` to
`"1880:1880"`, and run `sudo systemctl restart iot-stack`. No firewall rule is needed,
because Docker opens the port itself. The connection is still unencrypted unless you add
TLS.

## Connect devices

**MQTT:** support is built in. Add an `mqtt in` or `mqtt out` node with the broker's address
and login. [mqtt-broker.yaml](mqtt-broker.md) sets up a suitable broker. Inside the
container, `localhost` means the container, so use the broker's network address.

**Modbus:** open **Manage palette** in the menu and install `node-red-contrib-modbus`. Modbus
TCP then needs only the device's address.

**Serial and RS-485 adapters:**

1. Plug in the adapter and find its name with `ls -l /dev/serial/by-id/`.
2. In `/opt/iot-stack/compose.yaml`, uncomment the `devices` and `group_add` lines and enter
   that name:

   ```yaml
       devices:
         - /dev/serial/by-id/YOUR_ADAPTER:/dev/ttyUSB0
       group_add:
         - "20"    # dialout
   ```

3. Run `sudo systemctl restart iot-stack`.
4. Use `/dev/ttyUSB0` in Node-RED. For plain serial data, install `node-red-node-serialport`.

Group 20 is `dialout`, which gives Node-RED permission to use the adapter. If the adapter is
unplugged, the container won't start.

## Maintenance

| Task | Command |
| --- | --- |
| Status | `systemctl status iot-stack` and `sudo docker ps` |
| Log | `cd /opt/iot-stack && sudo docker compose logs` |
| Restart | `sudo systemctl restart iot-stack` |
| Back up | See below |

Node-RED is pinned to version 5.0.12. To update, change that number in `compose.yaml` and
restart.

```bash
sudo systemctl stop iot-stack
sudo tar czf ~/node-red-backup.tar.gz /opt/iot-stack /var/lib/docker/volumes/iot-stack_node-red-data
sudo systemctl start iot-stack
```

## Safety

Test flows that write to industrial equipment on a bench first. Don't rely on Node-RED for
safety functions such as emergency stops.

[Back to the library](README.md)
