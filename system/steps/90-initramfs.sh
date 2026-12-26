#!/usr/bin/env bash
# Rebuilds the initramfs, which holds the boot screen. This stays the last step.
set -euo pipefail

kernel="$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f')"
initramfs="/usr/lib/modules/${kernel}/initramfs.img"

# /root points here, and dracut copies it.
mkdir -p /var/roothome

# The same options as Bazzite; fido2 unlocks encrypted disks with a security key.
DRACUT_NO_XATTR=1 dracut --quiet --force --no-hostonly --reproducible \
    --add fido2 --kver "${kernel}" "${initramfs}"
chmod 0600 "${initramfs}"
rmdir /var/roothome
