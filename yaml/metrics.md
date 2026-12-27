# metrics.yaml: sensor data storage and dashboards

[metrics.yaml](metrics.yaml) runs two applications in Docker:

- [InfluxDB 2](https://docs.influxdata.com/influxdb/v2/) stores measurements over time.
- [Grafana](https://grafana.com/docs/grafana/latest/) turns them into dashboards.

Your devices send readings to InfluxDB, and you view them in Grafana. The two are already
connected.

The account, disk, SSH, update and firewall settings are explained in
[base.md](base.md). This guide covers what this role adds.

**Memory:** 2 GB is the minimum. Choose 4 GB if you expect many devices or large dashboards.

## What it adds

| Item | Purpose |
| --- | --- |
| `docker.io`, `docker-compose-v2` | Run the containers |
| `openssl` | Generates the passwords |
| `/etc/docker/daemon.json` | Limits logs to three 10 MB files per container |
| `/opt/iot-stack/compose.yaml` | Describes both containers |
| `/opt/iot-stack/grafana-datasource.yaml` | Connects Grafana to InfluxDB |
| `/opt/iot-stack/.env` | Passwords and access token, created on first boot |
| `iot-stack.service` | Starts the containers at boot, and retries every 30 seconds if a download fails |

## Logins

The first boot generates random credentials, different on every machine. Only an
administrator can read them:

```bash
sudo cat /opt/iot-stack/.env
```

| Application | Address | User | Value in `.env` |
| --- | --- | --- | --- |
| Grafana | `http://<address>:3000` | `admin` | `GRAFANA_ADMIN_PASSWORD` |
| InfluxDB | `http://<address>:8086` | `admin` | `INFLUXDB_ADMIN_PASSWORD` |
| InfluxDB API | `http://<address>:8086` | none | `INFLUXDB_ADMIN_TOKEN` |

These values are applied only when the databases are first created. Editing the passwords in
`.env` later doesn't change them; change them in each application instead.

## How data is stored

- The organization is `iot` and the bucket (database) is `sensors`.
- Readings are deleted after 90 days. To change that, edit the bucket in the InfluxDB web
  page. Changing `DOCKER_INFLUXDB_INIT_RETENTION` works only before the first start.
- Data is kept in Docker volumes, so it survives restarts and updates.

## Send a test reading

Replace `<address>` and `<token>`:

```bash
curl -X POST "http://<address>:8086/api/v2/write?org=iot&bucket=sensors&precision=s" \
  -H "Authorization: Token <token>" \
  --data-raw "climate,room=office temperature=21.5"
```

No output means it worked. For real devices, create a separate token in InfluxDB that can
only write to `sensors`. The admin token gives full control.

## See it in Grafana

In Grafana, open **Explore**, choose the **InfluxDB** data source and run this query. It uses
the Flux language, which the connection is set up for:

```flux
from(bucket: "sensors")
  |> range(start: -1h)
  |> filter(fn: (r) => r._measurement == "climate" and r._field == "temperature")
```

## Maintenance

| Task | Command |
| --- | --- |
| Status | `systemctl status iot-stack` and `sudo docker ps` |
| Logs | `cd /opt/iot-stack && sudo docker compose logs` |
| Restart | `sudo systemctl restart iot-stack` |
| Update | `cd /opt/iot-stack && sudo docker compose pull && sudo systemctl restart iot-stack` |

Grafana is pinned to version 13.4.1, so change that number in `compose.yaml` to update it.
`influxdb:2` moves to newer 2.x releases when you update.

To back up, stop the containers and copy both the volumes and the settings:

```bash
sudo systemctl stop iot-stack
sudo tar czf ~/metrics-backup.tar.gz /opt/iot-stack \
  /var/lib/docker/volumes/iot-stack_influxdb-data \
  /var/lib/docker/volumes/iot-stack_influxdb-config \
  /var/lib/docker/volumes/iot-stack_grafana-data
sudo systemctl start iot-stack
```

The backup contains your passwords, so store it safely.

## Limits and security

- Both pages use plain HTTP, so passwords, tokens and data cross the network unencrypted. Use
  a trusted network, a VPN or a proxy with TLS.
- Docker opens ports 3000 and 8086 even though the firewall has no rule for them.
- Deleting the Docker volumes deletes all stored data. Don't use `docker compose down -v`.

[Back to the library](README.md)
