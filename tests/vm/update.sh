#!/usr/bin/env bash
# Updates an installed LUK OS to a second image without a network, returns to
# the first one, and checks what is kept. Needs root, podman, skopeo and QEMU.
# Usage: update.sh IMAGE DISK OUTPUT_DIRECTORY
set -euo pipefail

image="$1"
disk="$2"
output="$(realpath -m "$3")"
here="$(dirname "$(readlink -f "$0")")"
updated="localhost/luk-os-update-test:latest"

mkdir -p "${output}"
if [[ -e "${output}/update.img" ]]; then
    echo "${output}/update.img already exists; refusing to overwrite it" >&2
    exit 1
fi

podman build --tag "${updated}" --file - . <<EOF
FROM ${image}
RUN echo "second image" >/usr/share/lukos-update-test
EOF

# Uncompressed, so that the parts both images share keep the same digest.
layout="${output}/layout"
skopeo copy --quiet "containers-storage:${updated}" "oci:${layout}:update"

# Leaves out everything the installed system must already have. If an update
# asked for more than the difference, it would fail here.
manifest="$(jq -r '.manifests[0].digest' "${layout}/index.json")"
manifest_file="${layout}/blobs/sha256/${manifest#sha256:}"
jq -r '.layers[:-1][].digest' "${manifest_file}" | sort -u | while read -r digest; do
    rm "${layout}/blobs/sha256/${digest#sha256:}"
done
echo "the update holds $(du -sh "${layout}" | cut -f1)"

truncate -s 512M "${output}/update.img"
mkfs.ext4 -q -L lukos-update -d "${layout}" "${output}/update.img"

"${here}/boot.py" "${disk}" "${output}/boot" --update "${output}/update.img"
echo "ok    Update and return to the previous version"
