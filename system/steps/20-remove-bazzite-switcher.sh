#!/usr/bin/env bash
# Removes the Bazzite tool that can only switch to ublue-os images, and its
# shortcut "bruh". Using it would replace LUK OS with Bazzite. bootc and
# rpm-ostree rollback still work.
set -euo pipefail

rm "${ROOT:-}/usr/bin/bazzite-rollback-helper" "${ROOT:-}/usr/bin/bruh"
