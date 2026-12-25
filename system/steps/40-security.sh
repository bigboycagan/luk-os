#!/usr/bin/env bash
# Applies the LUK OS firewall zone and kernel settings.
set -euo pipefail

files="$(dirname "$(readlink -f "$0")")/../files"

cp -r --no-preserve=ownership "${files}/." /

# Fedora's desktop zone accepts connections to every port above 1024.
firewall-offline-cmd --set-default-zone=LukOS
