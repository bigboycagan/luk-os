#!/usr/bin/env bash
# Installs the image onto a new disk file. Needs root and rootful podman.
# Usage: install.sh IMAGE DISK
set -euo pipefail

image="$1"
disk="$(realpath -m "$2")"

if [[ -e "${disk}" ]]; then
    echo "${disk} already exists; refusing to overwrite it" >&2
    exit 1
fi

mkdir -p "$(dirname "${disk}")"
truncate -s 40G "${disk}"
podman run --rm --privileged --pid=host --ipc=host \
    --security-opt label=type:unconfined_t \
    --volume /dev:/dev \
    --volume /var/lib/containers:/var/lib/containers \
    --volume "$(dirname "${disk}"):/output" \
    "${image}" \
    bootc install to-disk --generic-image --via-loopback --skip-fetch-check \
    --target-imgref ghcr.io/bigboycagan/luk-os-nvidia:stable --enforce-container-sigpolicy \
    --karg console=tty0 --karg console=ttyS0 \
    "/output/$(basename "${disk}")"
