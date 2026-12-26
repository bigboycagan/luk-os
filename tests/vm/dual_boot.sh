#!/usr/bin/env bash
# Installs LUK OS next to a stand-in for Windows, starts it, and checks that no
# byte of the Windows partitions changed. Needs root, podman, QEMU, mtools and
# the EFI shell.
# Usage: dual_boot.sh IMAGE OUTPUT_DIRECTORY
set -euo pipefail

image="$1"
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

LUKOS_KARGS="console=tty0 console=ttyS0" "${here}/../../installer/install.sh" "${image}" "${loop}"
sync
windows_state >"${output}/windows-installed.txt"
detach

# Stands in for choosing LUK OS in the firmware's boot menu.
truncate -s 16M "${output}/chooser.img"
mkfs.fat "${output}/chooser.img" >/dev/null
cat >"${output}/startup.nsh" <<'EOF'
@echo -off
connect -r
map -r
for %d in 0 1 2 3 4 5 6 7 8 9
  if exist fs%d:\EFI\fedora\shimx64.efi then
    fs%d:\EFI\fedora\shimx64.efi
  endif
endfor
echo LUK OS was not found
EOF
mmd -i "${output}/chooser.img" ::EFI ::EFI/BOOT
mcopy -i "${output}/chooser.img" /usr/share/efi-shell-x64/shellx64.efi ::EFI/BOOT/BOOTX64.EFI
mcopy -i "${output}/chooser.img" "${output}/startup.nsh" ::startup.nsh

diff "${output}/windows-before.txt" "${output}/windows-installed.txt"
echo "ok    Windows unchanged by the installation"

"${here}/boot.py" "${disk}" "${output}/boot" --dual-boot "${output}/chooser.img"
echo "ok    LUK OS starts, and Windows is first in the boot order"

attach
windows_state >"${output}/windows-booted.txt"
detach
diff "${output}/windows-before.txt" "${output}/windows-booted.txt"
echo "ok    Windows unchanged after using LUK OS"
