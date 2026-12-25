#!/usr/bin/env bash
# Runs inside the built image and checks what the architecture depends on.
# It cannot check hardware, or anything that needs a booted system.
set -uo pipefail

failed=0
check() {
    local name="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        echo "ok    ${name}"
    else
        echo "FAIL  ${name}"
        failed=1
    fi
}

check "os-release names LUK OS" grep -qx 'ID=luk-os' /usr/lib/os-release
check "Fedora version kept" grep -qxE 'VERSION_ID="?[0-9]+"?' /usr/lib/os-release
check "image name marks NVIDIA" jq -e '."image-name" | contains("nvidia")' /usr/share/ublue-os/image-info.json
check "Bazzite switcher removed" test ! -e /usr/bin/bazzite-rollback-helper

for command in bootc rpm-ostree plasmashell kwin_wayland flatpak steam lutris \
    gamescope mangohud gamemoderun nvidia-smi tuned-adm firewall-cmd; do
    check "${command} present" command -v "${command}"
done

for unit in firewalld.service tuned.service cardwired.service; do
    check "${unit} enabled" systemctl is-enabled "${unit}"
done

kernel="$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f')"

check "SELinux enforcing" grep -qx 'SELINUX=enforcing' /etc/selinux/config
check "one kernel installed" test "$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 1
check "NVIDIA module matches kernel" modinfo -k "${kernel}" nvidia

exit "${failed}"
