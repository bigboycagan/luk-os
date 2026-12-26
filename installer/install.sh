#!/usr/bin/env bash
# Installs LUK OS into the free space of a disk that already has Windows.
# Usage: install.sh IMAGE DISK      (root, with rootful podman)
#
# It adds three partitions and writes only to those. Extra kernel arguments can
# be given in LUKOS_KARGS, separated by spaces.
set -euo pipefail

image="$1"
disk="$2"
here="$(dirname "$(readlink -f "$0")")"
target="$(mktemp -d /var/tmp/lukos-install.XXXXXX)"

cleanup() {
    if mountpoint -q "${target}"; then
        umount -R "${target}"
    fi
    rmdir "${target}"
}
trap cleanup EXIT

"${here}/partition.py" "${disk}" --write
udevadm settle

# Finds a partition by name, on this disk only.
partition() {
    local found
    found="$(lsblk --noheadings --raw --output PATH,PARTLABEL "${disk}" |
        awk -v name="$1" '$2 == name { print $1 }')"
    if [[ ! -b "${found}" ]]; then
        echo "expected exactly one partition named $1 on ${disk}" >&2
        exit 1
    fi
    echo "${found}"
}

efi="$(partition LUKOS-EFI)"
boot="$(partition LUKOS-BOOT)"
root="$(partition LUKOS-ROOT)"

mkfs.fat -F 32 -n LUKOS-EFI "${efi}"
mkfs.ext4 -q -F -L LUKOS-BOOT "${boot}"
mkfs.btrfs -q -f -L LUKOS-ROOT "${root}"

mount "${root}" "${target}"
mkdir "${target}/boot"
mount "${boot}" "${target}/boot"
mkdir "${target}/boot/efi"
mount "${efi}" "${target}/boot/efi"

in_image() {
    podman run --rm --privileged --pid=host --ipc=host \
        --security-opt label=type:unconfined_t \
        --volume /dev:/dev \
        --volume /run/udev:/run/udev:ro \
        --volume /var/lib/containers:/var/lib/containers \
        --volume "${target}:/target" \
        "${image}" "$@"
}

# systemd would otherwise mount the first EFI partition it finds, which is the
# Windows one. fstab below names the right partition.
kargs=(--karg systemd.gpt_auto=0)
for karg in ${LUKOS_KARGS:-}; do
    kargs+=(--karg "${karg}")
done

in_image bootc install to-filesystem --bootloader none --skip-fetch-check \
    --target-imgref ghcr.io/bigboycagan/luk-os-nvidia:stable --enforce-container-sigpolicy \
    --skip-finalize "${kargs[@]}" /target

deployments=("${target}"/ostree/deploy/default/deploy/*.0)
if [[ ${#deployments[@]} -ne 1 || ! -d "${deployments[0]}/etc" ]]; then
    echo "expected exactly one installed system" >&2
    exit 1
fi
cat >>"${deployments[0]}/etc/fstab" <<EOF
UUID=$(blkid -s UUID -o value "${efi}") /boot/efi vfat umask=0077,shortname=winnt 0 2
EOF

# bootupd writes to the EFI partition mounted here. With none mounted it takes
# the first one on the disk and overwrites the Windows boot files, so check
# directly before calling it.
if [[ "$(findmnt -n -o SOURCE "${target}/boot/efi")" != "${efi}" ]]; then
    echo "the LUK OS EFI partition is not mounted; stopping" >&2
    exit 1
fi
in_image bootupctl backend install --component EFI --src-root / --write-uuid \
    --device "${disk}" /target

# The fallback loader would add a "Fedora" entry at the front of the boot menu,
# before Windows. LUK OS is started through its own entry instead.
rm -r "${target}/boot/efi/EFI/BOOT"

sync
echo "LUK OS is installed. Windows partitions were not written to."
