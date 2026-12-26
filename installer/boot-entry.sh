#!/usr/bin/env bash
# Adds LUK OS to the firmware boot menu, after everything that is already there.
# Windows stays the default. Usage: boot-entry.sh DISK      (root, started in EFI mode)
set -euo pipefail

disk="$1"
label="LUK OS"

boot_order() { efibootmgr | sed -n 's/^BootOrder: //p'; }
entry() { efibootmgr | sed -nE "s/^Boot([0-9A-F]{4})\*? ${label}(\t.*)?$/\1/p"; }

if [[ -n "$(entry)" ]]; then
    echo "The boot menu already has ${label}."
    exit 0
fi

number="$(lsblk --noheadings --raw --output PARTN,PARTLABEL "${disk}" |
    awk '$2 == "LUKOS-EFI" { print $1 }')"
if [[ ! "${number}" =~ ^[0-9]+$ ]]; then
    echo "expected exactly one LUK OS EFI partition on ${disk}" >&2
    exit 1
fi

before="$(boot_order)"
if [[ -z "${before}" ]]; then
    echo "the firmware has no boot order; nothing was changed" >&2
    exit 1
fi

# --create-only leaves the boot order alone; plain --create would put LUK OS first.
efibootmgr --quiet --create-only --disk "${disk}" --part "${number}" \
    --label "${label}" --loader '\EFI\fedora\shimx64.efi'
new="$(entry)"
efibootmgr --quiet --bootorder "${before},${new}"

if [[ "$(boot_order)" != "${before},${new}" ]]; then
    echo "the firmware did not keep the boot order" >&2
    exit 1
fi
echo "Added ${label} to the end of the boot menu."
