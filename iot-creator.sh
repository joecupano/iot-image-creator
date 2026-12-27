#!/bin/bash
#
# iot-creator.sh
#
# 20261227-0530
#
# This script is a shell for iot-image-build.sh
#
# Usage:
#
#   ./iot-creator.sh $1
#
#  Where $1 is a YAML file from ~/iot-image-creator/yaml
#  Example: ./iot-creator.sh home-assistant.yaml
#
# Environment setup
export ISO_WORK_DIR=~/iot-image-creator
export ISO_SOURCE_DIR=$ISO_WORK_DIR/source
export ISO_BOOT_DIR=$ISO_WORK_DIR/boot
export ISO_YAML_DIR=$ISO_WORK_DIR/yaml
export ISO_SOURCE_ISO=$ISO_WORK_DIR/ubuntu-edge-sdr-autoinstall.iso
export ISO_OUTPUT_ISO=~/ubuntu-edge-sdr-autoinstall.iso
export ISO_YAML=$ISO_WORK_DIR/autoinstall.yaml

if [ -z "$1" ]; then
  echo "Usage: $0 <yaml-file>"
  exit 1
fi

set -o pipefail
KEY=$(cat ~/.ssh/id_ed25519.pub) || exit 1
cp "$ISO_YAML_DIR/$1" "$ISO_YAML" || exit 1
HASH=$(openssl passwd -6) || exit 1
sed -i -e "s|CHANGE_ME_PASSWORD_HASH|$HASH|" \
  -e "s|CHANGE_ME_SSH_PUBLIC_KEY|$KEY|" "$ISO_YAML" || exit 1
"$ISO_WORK_DIR/iot-image-build.sh" 2>&1 | tee "$ISO_WORK_DIR/build.log"
