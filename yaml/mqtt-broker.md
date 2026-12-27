# mqtt-broker.yaml: MQTT message broker

[mqtt-broker.yaml](mqtt-broker.yaml) runs [Mosquitto](https://mosquitto.org), an MQTT
broker. IoT devices publish messages to named topics, such as `home/office/temperature`, and
the broker passes them to every program that has subscribed to that topic.

Mosquitto is installed as a normal Ubuntu package, without Docker, so Ubuntu's security
updates cover it.

The account, disk, SSH, update and firewall settings are explained in
[base.md](base.md). This guide covers what this role adds.

## What it adds

| Item | Purpose |
| --- | --- |
| `mosquitto` | The broker |
| `mosquitto-clients` | Command-line tools for testing |
| `openssl` | Generates the password |
| `/etc/mosquitto/conf.d/iot.conf` | Broker settings, below |
| Firewall rule | Allows port 1883 |

| Setting in `iot.conf` | Effect |
| --- | --- |
| `listener 1883` | Accepts connections from the network, not only from the machine itself |
| `allow_anonymous false` | Requires a login |
| `password_file /etc/mosquitto/passwd` | Where the logins are stored, as hashes |

Ubuntu's default settings also save retained messages and queued messages to disk, so they
survive a restart.

## Login

The first boot creates the user `iot` with a random password, different on every machine:

```bash
sudo cat /root/mqtt-credentials
```

## Test it

On the broker, listen to all topics:

```bash
mosquitto_sub -h localhost -u iot -P '<password>' -t '#' -v
```

In a second terminal, send a message. It should appear in the first one:

```bash
mosquitto_pub -h localhost -u iot -P '<password>' -t home/office/temperature -m 21.5
```

From another machine, replace `localhost` with the broker's address.

## Give each device its own login

Separate logins let you remove one device without changing the others.

```bash
sudo mosquitto_passwd /etc/mosquitto/passwd sensor1      # add, or change a password
sudo mosquitto_passwd -D /etc/mosquitto/passwd sensor1   # remove
sudo systemctl restart mosquitto
```

Don't add `-c` to these commands. It replaces the file and deletes every existing login.

### Limit what a device can do

By default, every login can read and write every topic. To restrict them, create
`/etc/mosquitto/iot.acl`:

```
user iot
topic readwrite #

user sensor1
topic write home/office/#
```

Then turn it on:

```bash
sudo chown mosquitto: /etc/mosquitto/iot.acl
sudo chmod 600 /etc/mosquitto/iot.acl
echo "acl_file /etc/mosquitto/iot.acl" | sudo tee -a /etc/mosquitto/conf.d/iot.conf
sudo systemctl restart mosquitto
```

Once this is on, a login that isn't listed has no access.

## Add encryption

Passwords and messages on port 1883 are not encrypted. To add TLS, put a certificate and its
private key in `/etc/mosquitto/certs`, readable by the `mosquitto` user, and add this to
`iot.conf`:

```
listener 8883
certfile /etc/mosquitto/certs/server.crt
keyfile /etc/mosquitto/certs/server.key
```

Run `sudo ufw allow 8883/tcp` and restart Mosquitto. When all devices use port 8883, remove
the `listener 1883` line and its firewall rule. See the
[configuration reference](https://mosquitto.org/man/mosquitto-conf-5.html) for all options.

## Troubleshooting

| Problem | What to check |
| --- | --- |
| `Connection Refused: not authorised` | User name and password |
| No connection from another machine | `sudo ufw status` should list 1883/tcp |
| The broker won't start | `sudo systemctl status mosquitto` and `sudo tail /var/log/mosquitto/mosquitto.log` |
| Devices keep disconnecting | Two devices may be using the same MQTT client ID |

To back up the broker, copy `/etc/mosquitto` and `/var/lib/mosquitto`.

[Back to the library](README.md)
