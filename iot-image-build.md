# iot-image-build.sh

This script turns an official Ubuntu ISO into one that installs Ubuntu without
asking questions, using the answers in your `autoinstall.yaml`. The image is
intended for Intel x86-64 machines, including small embedded boards with no display.

The script creates the image only. Writing it to USB or hosting it on a server is
a separate process.

> **Warning:** a machine that boots this image starts installing when the GRUB menu
> times out, and can erase its disk without asking. Label any media made from it,
> and limit which machines can boot it from a server.

## Target machine

| Requirement | Detail |
| --- | --- |
| Memory | 2 GB or more. [Ubuntu's own minimum](https://documentation.ubuntu.com/server/reference/installation/system-requirements/) for installing from an ISO is 1.5 GB. |
| Disk | 5 GB at the very least; 16 GB or more is a better target |
| Network | Wired Ethernet with DHCP and internet access. A USB Ethernet adapter that Linux supports is fine. An unattended install can't use WiFi. |
| Display | Not needed. Use a serial console to watch the install. |
| Firmware | 64-bit UEFI or BIOS. Some older Atom boards have 32-bit UEFI, which can't boot this image. |

### Watching an install without a display

The image sends its messages to the first serial port (`ttyS0`) at 115200 baud, as well as to
a display if there is one. The installed system does the same and offers a login there. If your
board uses another port or speed, change `ISO_CONSOLE` in the script.

The GRUB menu itself doesn't appear on the serial port, so expect about 30 seconds of silence
first. **When the machine powers itself off, the install has finished.**

## Before you start

You need:

- An Ubuntu or Debian system (or WSL) with `sudo` access. The script installs
  `xorriso` and `p7zip-full`.
- Free disk space of roughly three times the size of the ISO: the original, the
  extracted copy and the new ISO.
- An SSH public key at `~/.ssh/id_ed25519.pub`. If you don't have one, run
  `ssh-keygen -t ed25519`.
- This project in `~/iot-image-creator`, with the Ubuntu ISO added:

| Path | What it is |
| --- | --- |
| `~/iot-image-creator/ubuntu-edge-sdr-autoinstall.iso` | The official Ubuntu ISO, renamed to exactly this |
| `~/iot-image-creator/iot-creator.sh` | Fills in your password and SSH key, then runs the build script |
| `~/iot-image-creator/iot-image-build.sh` | Builds the image |
| `~/iot-image-creator/yaml/` | The [role files](yaml/README.md) |

The finished ISO has the same filename as the original but is written to your home
directory. To use other names or locations, change the variables at the top of **both**
scripts.

The script does not check the contents of `autoinstall.yaml`. See Ubuntu's
[autoinstall reference](https://canonical-subiquity.readthedocs-hosted.com/en/latest/reference/autoinstall-reference.html)
for the format.

## Run it

1. Clone the project into your home directory and add the Ubuntu ISO. You only need to do this
   once:

   ```bash
   cd ~
   git clone https://github.com/joecupano/iot-image-creator.git
   cp /path/to/official-ubuntu.iso ~/iot-image-creator/ubuntu-edge-sdr-autoinstall.iso
   ```

2. Build an image, giving the name of a role file:

   ```bash
   cd ~/iot-image-creator
   ./iot-creator.sh metrics.yaml
   ```

3. Choose a password for the `iot` user and enter it twice. Also enter your `sudo` password if
   asked, and confirm the package install if prompted.

`iot-creator.sh` copies the role to `~/iot-image-creator/autoinstall.yaml`, fills in the password
hash and SSH key, and runs `iot-image-build.sh`. It stops with an error if the role file or SSH key
is missing, or the passwords don't match. A log is saved in `~/iot-image-creator/build.log`.

To use your own `autoinstall.yaml`, put it in `~/iot-image-creator` and run `./iot-image-build.sh`
directly.

When it finishes, the script prints the location of the new image:

```
Image created: /home/<you>/ubuntu-edge-sdr-autoinstall.iso
```

## What the script does

These are the steps in `iot-image-build.sh`:

1. **Checks the input files.** It stops if the ISO or the YAML file is missing.
2. **Installs the tools.** `7z` unpacks the ISO and `xorriso` builds the new one.
3. **Unpacks the ISO** into `~/iot-image-creator/source`, and moves the boot images that
   `7z` puts in a `[BOOT]` folder to `~/iot-image-creator/boot`.
4. **Saves the USB boot code.** It copies the first 432 bytes of the original ISO
   to `mbr.img`. Older BIOS machines need this code to boot from USB.
5. **Adds your configuration** as `autoinstall.yaml` at the root of the ISO, where
   the Ubuntu installer looks for it.
6. **Turns off the confirmation prompt.** It adds `autoinstall` to the first boot
   entry in `boot/grub/grub.cfg`. Without it, the installer asks before erasing the
   disk. Other boot entries are not changed. With the next step, the result is:

   ```diff
   -linux	/casper/vmlinuz  ---
   +linux	/casper/vmlinuz autoinstall --- console=tty0 console=ttyS0,115200
   ```

7. **Turns on the serial console** by adding `ISO_CONSOLE` to the end of the same line.
8. **Builds the new ISO** with `xorriso`, bootable on both BIOS and UEFI machines.

### The xorriso options

| Option | Purpose |
| --- | --- |
| `-r` | Store Linux file names and permissions |
| `-V "Ubuntu-IoT-Auto"` | Volume label |
| `-o` | Output file |
| `--grub2-mbr mbr.img` | USB boot code for BIOS machines |
| `-partition_offset 16` | Start the first partition at block 16, leaving room for the partition table |
| `--mbr-force-bootable` | Mark the MBR bootable, which some BIOSes require |
| `-append_partition 2 ... 2-Boot-NoEmul.img` | Add the EFI system partition, used to boot on UEFI |
| `-appended_part_as_gpt` | List that partition in a GPT partition table |
| `-iso_mbr_part_type` | Partition type of the main ISO partition (basic data) |
| `-c`, `-b` | Boot catalog, and the BIOS boot image for CD/DVD; both are paths inside the ISO |
| `-no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info` | Settings GRUB needs for the BIOS boot image |
| `-eltorito-alt-boot -e ... -no-emul-boot` | Second boot entry, for UEFI, pointing at the EFI partition |

## Using the image

The output is a standard hybrid ISO file. Use it as the input to your own process
for creating USB install media or hosting it on a server.

- **USB:** write the image to the stick as a raw disk image, so its boot code and
  partitions are kept.
- **Server:** the `autoinstall` setting is in the ISO's own GRUB menu. It applies
  when a machine boots the ISO itself. If your server supplies its own boot menu,
  such as with PXE, add `autoinstall` to the kernel options there too.

Test the image on a virtual machine with an empty disk before using it.

## Files and folders

| Path | Contents |
| --- | --- |
| `~/iot-image-creator/autoinstall.yaml` | Role file with your password hash and SSH key, overwritten by `iot-creator.sh` |
| `~/iot-image-creator/build.log` | Log of the last `iot-creator.sh` build |
| `~/iot-image-creator/source/` | Unpacked ISO, with your changes |
| `~/iot-image-creator/boot/` | `mbr.img` and the extracted boot images |
| `~/ubuntu-edge-sdr-autoinstall.iso` | Finished ISO, overwritten on each run |

Each build overwrites the last image. Rename any image you want to keep:

```bash
mv ~/ubuntu-edge-sdr-autoinstall.iso ~/edge-metrics.iso
```

Images contain your password hash and SSH public key, so don't share them publicly. The same is
true of `autoinstall.yaml` and `source/`. The project's `.gitignore` keeps these, the log, `boot/`
and ISO files out of Git.

If you switch to a different Ubuntu ISO, delete `~/iot-image-creator/source` and
`~/iot-image-creator/boot` first so files from the old release don't end up in the new image.

## Messages you may see

| Message | Meaning |
| --- | --- |
| `Dangerous link path was ignored : ubuntu` | Expected. `7z` skips a link on the ISO that points to its own folder. |
| `-volid text does not comply to ISO 9660` | Harmless. The volume label uses lowercase letters and hyphens. |
| `ERROR: missing input file ...` | Put the named file in place and run again. |
| `ERROR: could not add autoinstall to ...` | `grub.cfg` is missing or has an unexpected layout. Check that the ISO unpacked correctly and is an Ubuntu live installer ISO. |
| Checksum errors when booting the image | `grub.cfg` was changed, so it may no longer match the checksum list on the ISO. |
