#!/usr/bin/env bash
# Makes a USB image from the live system. Needs root and rootful podman.
# Usage: make_iso.sh LIVE_IMAGE ISO
set -euo pipefail

image="$1"
iso="$(realpath -m "$2")"

if [[ -e "${iso}" ]]; then
    echo "${iso} already exists; refusing to overwrite it" >&2
    exit 1
fi
mkdir -p "$(dirname "${iso}")"

podman build --tag localhost/lukos-iso-tools - <<'EOF'
FROM quay.io/fedora/fedora:45
RUN dnf --assumeyes --setopt=install_weak_deps=False install \
    dosfstools mtools policycoreutils squashfs-tools xorriso
EOF

# The labels are written here because a container image does not carry them.
# Without labels the live system could only run with SELinux turned off.
podman run --rm --interactive --privileged \
    --mount "type=image,source=${image},destination=/system,rw=true" \
    --volume "$(dirname "${iso}"):/output" \
    localhost/lukos-iso-tools bash -euo pipefail -s "$(basename "${iso}")" <<'EOF'
setfiles -F -r /system /system/etc/selinux/targeted/contexts/files/file_contexts /system

work="$(mktemp -d -p /output)"
trap 'rm -r "${work}"' EXIT
mkdir -p "${work}/iso/boot" "${work}/iso/LiveOS"
cp /system/usr/lib/modules/*/vmlinuz /system/usr/lib/modules/*/initramfs.img "${work}/iso/boot"
cp -r /system/usr/lib/lukos-live/EFI "${work}/iso"

truncate -s 32M "${work}/efi.img"
mkfs.fat "${work}/efi.img" >/dev/null
mcopy -s -i "${work}/efi.img" "${work}/iso/EFI" ::

mksquashfs /system "${work}/iso/LiveOS/squashfs.img" -no-progress -comp zstd \
    -wildcards -e 'sysroot/*' 'ostree/*' 'boot/*' 'usr/lib/modules/*/initramfs.img'

# One EFI partition serves both a USB stick and an optical drive.
xorriso -as mkisofs -quiet -R -V LUK-OS -iso-level 3 \
    -partition_offset 16 -appended_part_as_gpt \
    -append_partition 2 C12A7328-F81F-11D2-BA4B-00A0C93EC93B "${work}/efi.img" \
    -e --interval:appended_partition_2:all:: -no-emul-boot \
    -o "/output/$1" "${work}/iso"
EOF
cd "$(dirname "${iso}")"
sha256sum "$(basename "${iso}")" >"${iso}.sha256"
