#!/usr/bin/env bash
# Turns off automatic bootloader updates.
#
# When the LUK OS EFI partition is not mounted, bootupd writes to the first EFI
# partition on the disk. On a dual-boot computer that is the Windows one, and its
# fallback loader is overwritten. See documentation/dual-boot.md.
set -euo pipefail

systemctl mask bootloader-update.service
