# container-host.yaml: general-purpose Docker host

[container-host.yaml](container-host.yaml) installs Docker Engine and Docker Compose, with
no containers. Use it when you have your own containers to run and the ready-made roles
don't fit.

The account, disk, SSH, update and firewall settings are explained in
[base.md](base.md). This guide covers what this role adds.

## What it adds

| Item | Purpose |
| --- | --- |
| `docker.io` | Docker Engine, from Ubuntu's own packages, so it gets Ubuntu's updates |
| `docker-compose-v2` | The `docker compose` command, for applications described in a file |
| `/etc/docker/daemon.json` | Limits log size |

### Log limits

By default, Docker keeps container logs forever, which can fill a small disk. This role
keeps at most three files of 10 MB for each container. On first boot, Docker is restarted
so the limit applies to every container you create.

## Run an application

The user `iot` is not in the `docker` group, so use `sudo`. Membership of that group gives
full control of the machine, which is why it isn't set up for you.

1. Create a folder and a Compose file:

   ```bash
   sudo mkdir -p /opt/myapp
   sudo nano /opt/myapp/compose.yaml
   ```

   ```yaml
   services:
     web:
       image: nginx:stable
       restart: unless-stopped
       ports:
         - "8080:80"
   ```

2. Start it:

   ```bash
   cd /opt/myapp
   sudo docker compose up -d
   ```

`restart: unless-stopped` starts the container again after a crash or a restart of the
machine.

## Ports and the firewall

**Docker opens published ports even if the firewall doesn't allow them.** In the example
above, port 8080 is reachable from the network with no `ufw` rule, and a `ufw` rule won't
block it. To keep a port private to the machine, publish it on the local address:

```yaml
    ports:
      - "127.0.0.1:8080:80"
```

Docker's [firewall documentation](https://docs.docker.com/engine/network/packet-filtering-firewalls/)
has more detail.

## Everyday commands

| Task | Command |
| --- | --- |
| List running containers | `sudo docker ps` |
| Read a container's log | `sudo docker logs <name>` |
| Update an application | `sudo docker compose pull && sudo docker compose up -d` |
| See disk space used | `sudo docker system df` |
| Remove unused images | `sudo docker image prune` |

Run the update command in the application's folder. Ubuntu's automatic updates cover Docker
itself, but not your containers.

[Back to the library](README.md)
