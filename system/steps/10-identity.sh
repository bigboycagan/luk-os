#!/usr/bin/env bash
# Gives the system its LUK OS name in os-release and image-info.json.
#
# ROOT is only set by the tests, to work on a copy of the files.
set -euo pipefail

ROOT="${ROOT:-}"
: "${LUKOS_VERSION:?}" "${IMAGE_VENDOR:?}"

# Bazzite's scripts look for "nvidia" in this name. See architecture.md.
image_name="luk-os-nvidia"
os_release="${ROOT}/usr/lib/os-release"
image_info="${ROOT}/usr/share/ublue-os/image-info.json"
home_url="https://github.com/${IMAGE_VENDOR}/luk-os"

# VERSION_ID, PLATFORM_ID and SUPPORT_END keep Fedora's values. LOGO is dropped
# until LUK OS has one, so that Bazzite's logo is not shown.
replaced='NAME|VERSION|ID|ID_LIKE|PRETTY_NAME|ANSI_COLOR|LOGO|CPE_NAME|DEFAULT_HOSTNAME'
replaced+='|HOME_URL|DOCUMENTATION_URL|SUPPORT_URL|BUG_REPORT_URL|VARIANT|VARIANT_ID'
replaced+='|VERSION_CODENAME|BUILD_ID|BOOTLOADER_NAME|IMAGE_ID|IMAGE_VERSION'

kept="$(grep -Ev "^(${replaced})=" "${os_release}")"

cat >"${os_release}" <<EOF
NAME="LUK OS"
PRETTY_NAME="LUK OS ${LUKOS_VERSION}"
VERSION="${LUKOS_VERSION}"
ID=luk-os
ID_LIKE="bazzite fedora"
VARIANT_ID=${image_name}
IMAGE_ID=${image_name}
IMAGE_VERSION=${LUKOS_VERSION}
BOOTLOADER_NAME="LUK OS ${LUKOS_VERSION}"
DEFAULT_HOSTNAME="luk-os"
HOME_URL="${home_url}"
BUG_REPORT_URL="${home_url}/issues"
${kept}
EOF

updated="$(jq \
    --arg name "${image_name}" \
    --arg vendor "${IMAGE_VENDOR}" \
    --arg ref "ostree-image-signed:docker://ghcr.io/${IMAGE_VENDOR}/${image_name}" \
    --arg version "${LUKOS_VERSION}" \
    '."image-name" = $name
     | ."image-vendor" = $vendor
     | ."image-ref" = $ref
     | .version = $version
     | ."version-pretty" = ("LUK OS " + $version)' \
    "${image_info}")"
printf '%s\n' "${updated}" >"${image_info}"
