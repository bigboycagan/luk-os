#!/usr/bin/env bash
# Starts the USB image on a computer with a stand-in for Windows and checks that
# no byte of that disk changed. Needs root, QEMU, mtools and ntfs-3g.
# Usage: live.sh ISO OUTPUT_DIRECTORY
set -euo pipefail

iso="$1"
output="$(realpath -m "$2")"
here="$(dirname "$(readlink -f "$0")")"
disk="${output}/disk.raw"

if [[ -e "${disk}" ]]; then
    echo "${disk} already exists; refusing to overwrite it" >&2
    exit 1
fi
mkdir -p "${output}"

# shellcheck source=tests/vm/windows_disk.sh
source "${here}/windows_disk.sh"
detach
sha256sum <"${disk}" >"${output}/disk-before.txt"

"${here}/boot.py" "${disk}" "${output}/live" --live "${iso}"
echo "ok    the live system starts and cannot reach the disk"

sha256sum <"${disk}" >"${output}/disk-after.txt"
diff "${output}/disk-before.txt" "${output}/disk-after.txt"
echo "ok    the whole disk is unchanged"
