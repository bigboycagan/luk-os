#!/usr/bin/env bash
# Starts the USB image on a computer with a stand-in for Windows, installs LUK OS
# with encryption, starts it, and checks that no byte of the Windows partitions
# changed. Needs root, podman, skopeo, QEMU, mtools and ntfs-3g.
# Usage: install_live.sh IMAGE ISO OUTPUT_DIRECTORY
set -euo pipefail

image="$1"
iso="$2"
output="$(realpath -m "$3")"
here="$(dirname "$(readlink -f "$0")")"
disk="${output}/disk.raw"
registry="127.0.0.1:5000/bigboycagan/luk-os-nvidia:stable"

if [[ -e "${disk}" ]]; then
    echo "${disk} already exists; refusing to overwrite it" >&2
    exit 1
fi
mkdir -p "${output}/key"

# Stands in for GitHub's registry, with a key that exists only for this test.
podman run --detach --rm --name lukos-registry --network host docker.io/library/registry:2
trap 'podman stop lukos-registry' EXIT
sleep 3
skopeo copy --quiet --dest-tls-verify=false "containers-storage:${image}" "docker://${registry}"
digest="$(skopeo inspect --tls-verify=false --format '{{.Digest}}' "docker://${registry}")"
podman run --rm --network host --volume "${output}/key:/key:z" --workdir /key \
    --env COSIGN_PASSWORD= --env HOME=/tmp "${image}" bash -euc "
        cosign generate-key-pair
        cosign sign --yes --key cosign.key --allow-http-registry --allow-insecure-registry \
            --new-bundle-format=false --use-signing-config=false --tlog-upload=false \
            --sign-container-identity ghcr.io/bigboycagan/luk-os-nvidia:stable \
            '${registry%:*}@${digest}'"

# shellcheck source=tests/vm/windows_disk.sh
source "${here}/windows_disk.sh"
detach
trap 'detach; podman stop lukos-registry' EXIT

"${here}/boot.py" "${disk}" "${output}/live" --live "${iso}" \
    --install "${output}/key/cosign.pub" --variables "${output}/firmware.fd"
attach
windows_state >"${output}/windows-installed.txt"
detach
diff "${output}/windows-before.txt" "${output}/windows-installed.txt"
echo "ok    Windows unchanged by the installation"

"${here}/boot.py" "${disk}" "${output}/installed" --installed --variables "${output}/firmware.fd"
echo "ok    LUK OS starts from the start menu, with its password"

# The published system is signed with the real key, so this checks that as well.
"${here}/boot.py" "${disk}" "${output}/upgrade" --upgrade --variables "${output}/firmware.fd"
df --human-readable "${output}"
echo "ok    LUK OS updates to the published system and returns"

"${here}/boot.py" "${disk}" "${output}/windows" --windows "LUK OS,Windows Boot Manager" \
    --variables "${output}/firmware.fd"
echo "ok    Windows starts from the start menu when no key is pressed"

attach
windows_state >"${output}/windows-booted.txt"
detach
diff "${output}/windows-before.txt" "${output}/windows-booted.txt"
echo "ok    Windows unchanged after using LUK OS"

sfdisk --quiet --delete "${disk}" 6 7 8
"${here}/boot.py" "${disk}" "${output}/removed" --windows "Windows Boot Manager" \
    --variables "${output}/firmware.fd"
echo "ok    Windows starts after the LUK OS partitions are deleted"
