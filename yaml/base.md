# base.yaml: minimal headless node

[base.yaml](base.yaml) installs a small Ubuntu Server 24.04 system with SSH, a firewall,
hardware monitoring and automatic security updates. It runs no application.

Use it for a machine you will set up by hand, or as the starting point for a new role.
Every other file in this library contains the same settings, so this guide also explains
the parts they share.

## What happens, in order

1. The installer reads the file and runs the placeholder check.
2. It erases the largest disk and installs Ubuntu, the packages and security updates.
3. The machine powers off. Remove the USB stick or detach the ISO.
4. You turn the machine on. The first-boot commands run once and turn on the firewall.
5. The machine is ready, and you can connect with `ssh iot@<address>`.

## The settings

### Placeholder check: `early-commands`

This runs before the installer touches the disk. It searches the file for unreplaced
placeholder text and stops the install if it finds any. Without it, you could end up with a
machine nobody can log in to.

### Language and time: `locale`, `keyboard`, `timezone`

US English, a US keyboard and UTC. The keyboard layout affects what you type at the
machine's own console, including your password. It doesn't affect a serial console.

### User account: `identity`

| Setting | Value |
| --- | --- |
| `hostname` | `edge-base` (other roles use `edge-` and the role name) |
| `username` | `iot`, with `sudo` access |
| `password` | A hash you create with `openssl passwd -6` |

The password is needed for `sudo` and at the machine's console. It can't be used over SSH.

### Remote access: `ssh`

Installs the SSH server and accepts only the public keys listed in `authorized-keys`. Add
one line for each person or computer that needs access. If you lose the matching private
key, you will need the serial console, or a screen and keyboard, to get in.

### Disk: `storage`

| Setting | Effect |
| --- | --- |
| `name: lvm` | Uses LVM, so the system volume can be extended to another disk later |
| `sizing-policy: all` | Gives the system all the space, instead of leaving some unused |
| `match: size: largest` | Chooses the largest disk and **erases it** |

The installer skips the disk it is running from, so it won't choose its own USB stick, even if
that is larger than the board's eMMC storage. Any other connected drive can be chosen.

The disk is not encrypted, so anyone who takes it can read its contents. If a machine has
several disks, you can choose one precisely by replacing the `match` section:

```yaml
      match:
        serial: "YOUR_DISK_SERIAL"
```

Find the serial number with `lsblk -o NAME,SIZE,MODEL,SERIAL`.

### Updates: `updates: security`

Installs security updates during setup. Ubuntu then keeps installing them automatically.
It does not restart the machine by itself, so restart it occasionally to finish kernel
updates.

### Packages

| Package | Purpose |
| --- | --- |
| `bluez` | Bluetooth, including BLE (`bluetoothctl`) |
| `ca-certificates`, `curl` | Secure downloads |
| `htop` | Processor and memory use |
| `intel-microcode` | Processor fixes from Intel |
| `iw`, `wireless-regdb`, `wpasupplicant` | WiFi, and the rules for each country |
| `lm-sensors` | Temperatures (`sensors`) |
| `smartmontools` | Disk health (`sudo smartctl -a /dev/nvme0`, or `/dev/sda` for SATA; not for eMMC) |
| `thermald` | Helps prevent overheating, useful in fanless cases |
| `ufw` | Firewall |
| `usbutils` | Lists USB devices (`lsusb`) |

### After the install: `shutdown: poweroff`

The machine turns off instead of restarting. If it restarted with the USB stick still
connected, it could boot the installer and erase itself again.

### First boot: `user-data`

These are [cloud-init](https://cloudinit.readthedocs.io/en/latest/reference/modules.html)
settings that run once, on the first start of the installed system. In this role they allow
SSH through the firewall and then turn it on. All other incoming connections are blocked,
and outgoing connections are allowed.

Changing this section on an installed machine has no effect. Make the change directly on
the machine, or reinstall it.

## Check it

```bash
sudo grep 'finished at' /var/log/cloud-init-output.log    # a line here means setup is complete
sudo ufw status               # should be active and list OpenSSH
sensors
```

`cloud-init status` reports `disabled`. This is normal: Ubuntu's installer turns cloud-init off
after the first boot so the setup doesn't run again.

## WiFi

Install over wired Ethernet first, then connect to the machine and set up WiFi.

1. Find the name of the wireless device, such as `wlp2s0`:

   ```bash
   iw dev
   ```

2. Create `/etc/netplan/60-wifi.yaml` with that name, your network details and your two-letter
   country code:

   ```yaml
   network:
     version: 2
     wifis:
       wlp2s0:
         dhcp4: true
         regulatory-domain: "US"
         access-points:
           "YOUR_NETWORK":
             password: "YOUR_WIFI_PASSWORD"
   ```

3. Protect the file, because it contains a password, and apply it:

   ```bash
   sudo chmod 600 /etc/netplan/60-wifi.yaml
   sudo netplan apply
   ip -brief address
   ```

4. If you will unplug Ethernet for good, mark it as optional so startup doesn't wait for it. Use
   the wired device's name from the previous command:

   ```bash
   sudo netplan set ethernets.<name>.optional=true
   ```

The WiFi address differs from the wired one. Check that you can connect to it with SSH before
unplugging the cable.

## Bluetooth (BLE)

List nearby devices for 10 seconds:

```bash
sudo bluetoothctl --timeout 10 scan on
```

If no adapter is found, look for missing firmware with `sudo dmesg | grep -i -E 'bluetooth|firmware'`.

## Troubleshooting

| Problem | What to check |
| --- | --- |
| The install stops straight away | A placeholder has not been replaced |
| The install fails while adding packages | Wired network, DHCP and internet access. WiFi doesn't work during the install. |
| SSH says `Permission denied (publickey)` | The key in the file matches the private key you are using |
| A first-boot step didn't work | `sudo cat /var/log/cloud-init-output.log` |

## Make your own role

Copy this file, then change the header comment, `hostname`, `packages` and `user-data`. For
example, to install and open a web server:

```yaml
  packages:
    # ...keep the existing packages
    - nginx

  user-data:
    runcmd:
      - ufw allow OpenSSH
      - ufw allow 80/tcp
      - ufw --force enable
```

[Back to the library](README.md)
