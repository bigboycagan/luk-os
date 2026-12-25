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

# The laptop's layout with smaller data partitions and room at the end.
truncate -s 80G "${disk}"
sfdisk --quiet "${disk}" <<'EOF'
label: gpt
size=100M, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name="EFI system partition"
size=16M, type=E3C9E316-0B5C-4DB8-817D-F92DF00215AE, name="Microsoft reserved partition"
size=2G, type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name="Basic data partition"
size=974M, type=DE94BBA4-06D1-4D40-A16A-BFD50179D6AC
size=2G, type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name="Basic data partition"
EOF

loop=""
attach() { loop="$(losetup --partscan --find --show "${disk}")" && udevadm settle; }
detach() {
    if [[ -n "${loop}" ]]; then
        losetup --detach "${loop}"
        loop=""
    fi
}
trap detach EXIT

windows_state() {
    sfdisk --dump "${loop}" | grep -E "^(label-id|${loop}p[1-5] )" | sed "s|${loop}||"
    for number in 1 2 3 4 5; do
        sha256sum <"${loop}p${number}"
    done
}

attach
mkfs.fat -F 32 "${loop}p1" >/dev/null
printf 'Windows Boot Manager\n' >"${output}/bootmgfw.efi"
export MTOOLS_SKIP_CHECK=1
mmd -i "${loop}p1" ::EFI ::EFI/Microsoft ::EFI/Microsoft/Boot ::EFI/Boot
mcopy -i "${loop}p1" "${output}/bootmgfw.efi" ::EFI/Microsoft/Boot/bootmgfw.efi
mcopy -i "${loop}p1" "${output}/bootmgfw.efi" ::EFI/Boot/bootx64.efi
for number in 3 4 5; do
    mkfs.ntfs --quick --quiet "${loop}p${number}"
done
sync
windows_state >"${output}/windows-before.txt"

LUKOS_KARGS="console=tty0 console=ttyS0" "${here}/../../installer/install.sh" "${image}" "${loop}"
sync
windows_state >"${output}/windows-installed.txt"
detach

# Stands in for choosing LUK OS in the firmware's boot menu.
truncate -s 16M "${output}/chooser.img"
mkfs.fat "${output}/chooser.img" >/dev/null
cat >"${output}/startup.nsh" <<'EOF'
@echo -off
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

boot_result=0
"${here}/boot.py" "${disk}" "${output}/boot" --keep-changes \
    --boot-from "${output}/chooser.img" || boot_result=$?

attach
windows_state >"${output}/windows-booted.txt"
detach

diff "${output}/windows-before.txt" "${output}/windows-installed.txt" &&
    echo "ok    Windows unchanged by the installation"
diff "${output}/windows-before.txt" "${output}/windows-booted.txt" &&
    echo "ok    Windows unchanged after starting LUK OS"
exit "${boot_result}"
