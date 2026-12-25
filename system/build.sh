#!/usr/bin/env bash
# Runs every build step in order inside the image build.
set -euo pipefail

steps="$(dirname "$(readlink -f "$0")")/steps"

for step in "${steps}"/*.sh; do
    echo "==> $(basename "${step}")"
    "${step}"
done
