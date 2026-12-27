#!/bin/bash
#
# iot-image-build.sh
#
# 20261227-0001
#
# This script builds an unattended-install image from an
# official Ubuntu ISO. It installs the necessary tools, extracts
# the ISO, adds the autoinstall config and repackages it.
#
# It creates the image only. Writing the image to USB or hosting
# it on a server is a separate process.
#

# Environment setup
export ISO_WORK_DIR=~/iot-image-creator
export ISO_SOURCE_DIR=$ISO_WORK_DIR/source
export ISO_BOOT_DIR=$ISO_WORK_DIR/boot
export ISO_YAML_DIR=$ISO_WORK_DIR/yaml
export ISO_SOURCE_ISO=$ISO_WORK_DIR/ubuntu-edge-sdr-autoinstall.iso
export ISO_OUTPUT_ISO=~/ubuntu-edge-sdr-autoinstall.iso
export ISO_YAML=$ISO_WORK_DIR/autoinstall.yaml

# Show the install on the first serial port, for machines with no display.
# Also applies to the installed system. Set to "" to turn off.
export ISO_CONSOLE="console=tty0 console=ttyS0,115200"

# Both input files must be in place before anything is built
for f in "$ISO_SOURCE_ISO" "$ISO_YAML"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: missing input file $f" >&2
    exit 1
  fi
done

# Extract the official Ubuntu ISO and separate the boot files
# 7z reports "Dangerous link path was ignored : ubuntu" on Ubuntu ISOs.
# That is expected, so check for the files we need instead of its exit code.
sudo apt install xorriso p7zip-full
mkdir -p $ISO_SOURCE_DIR $ISO_BOOT_DIR
7z -y x $ISO_SOURCE_ISO -o$ISO_SOURCE_DIR
mv $ISO_SOURCE_DIR/'[BOOT]'/* $ISO_BOOT_DIR/ || exit 1
rmdir $ISO_SOURCE_DIR/'[BOOT]'

# Copy the USB boot code (MBR) from the start of the original ISO.
# 1-Boot-NoEmul.img is the CD boot image and can't be used for this.
dd if=$ISO_SOURCE_ISO of=$ISO_BOOT_DIR/mbr.img bs=1 count=432 || exit 1

# Add your config: copy your YAML file to the root of the ISO
cp $ISO_YAML $ISO_SOURCE_DIR/autoinstall.yaml || exit 1

# Append autoinstall right before --- on the main (first) boot entry in
# grub.cfg so it doesn't pause to ask yes before wiping the disk.
# Safe to re-run: the entry is left alone if autoinstall is already there.
ISO_GRUB_CFG=$ISO_SOURCE_DIR/boot/grub/grub.cfg
GRUB_LINUX_RE='^[[:space:]]*linux[[:space:]].*[[:space:]]---'
sed -i -E "0,/$GRUB_LINUX_RE/{/$GRUB_LINUX_RE/{/[[:space:]]autoinstall[[:space:]]/!s/[[:space:]]+---/ autoinstall ---/}}" "$ISO_GRUB_CFG"
# Add the serial console after ---, which also passes it to the installed system
if [ -n "$ISO_CONSOLE" ]; then
  sed -i -E "0,/$GRUB_LINUX_RE/{/$GRUB_LINUX_RE/{/console=/!s/[[:space:]]*\$/ $ISO_CONSOLE/}}" "$ISO_GRUB_CFG"
fi

if ! grep -m1 -E "$GRUB_LINUX_RE" "$ISO_GRUB_CFG" | grep -qw autoinstall; then
  echo "ERROR: could not add autoinstall to $ISO_GRUB_CFG" >&2
  exit 1
fi

# Repackage into a hybrid BIOS/UEFI bootable ISO
cd $ISO_SOURCE_DIR || exit 1
xorriso -as mkisofs -r \
  -V "Ubuntu-IoT-Auto" \
  -o $ISO_OUTPUT_ISO \
  --grub2-mbr $ISO_BOOT_DIR/mbr.img \
  -partition_offset 16 \
  --mbr-force-bootable \
  -append_partition 2 28732ac11ff8d211ba4b00a0c93ec93b $ISO_BOOT_DIR/2-Boot-NoEmul.img \
  -appended_part_as_gpt \
  -iso_mbr_part_type a2a0d0ebe5b9334487c068b6b72699c7 \
  -c '/boot.catalog' \
  -b '/boot/grub/i386-pc/eltorito.img' \
  -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
  -eltorito-alt-boot \
  -e '--interval:appended_partition_2:::' \
  -no-emul-boot \
  . || exit 1

# Done. Creating USB media or hosting the image is a separate process.
echo "Image created: $ISO_OUTPUT_ISO"
