# Makes ${disk}, a stand-in for a computer with Windows, and saves checksums of
# its partitions in ${output}/windows-before.txt. Sourced by the tests, which use
# attach, detach and windows_state afterwards.
# shellcheck shell=bash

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
mkfs.fat -F 32 -s 1 "${loop}p1" >/dev/null
# The stand-in for Windows itself: a program that says a line and stops.
printf 'echo "STAND-IN FOR WINDOWS"\nsleep 5\nhalt\n' >"${output}/windows.cfg"
grub-mkstandalone --format x86_64-efi --output "${output}/bootmgfw.efi" \
    --modules="echo sleep halt" "boot/grub/grub.cfg=${output}/windows.cfg"
export MTOOLS_SKIP_CHECK=1
mmd -i "${loop}p1" ::EFI ::EFI/Microsoft ::EFI/Microsoft/Boot ::EFI/Boot
mcopy -i "${loop}p1" "${output}/bootmgfw.efi" ::EFI/Microsoft/Boot/bootmgfw.efi
mcopy -i "${loop}p1" "${output}/bootmgfw.efi" ::EFI/Boot/bootx64.efi
for number in 3 4 5; do
    mkfs.ntfs --quick --quiet "${loop}p${number}"
done
sync
windows_state >"${output}/windows-before.txt"
