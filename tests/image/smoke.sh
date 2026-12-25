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
    gamescope mangohud gamemoderun nvidia-smi tuned-adm firewall-cmd \
    virt-manager virsh qemu-kvm swtpm nmap wireshark iperf3 picocom tcpdump \
    ansible podman podman-compose distrobox git gcc; do
    check "${command} present" command -v "${command}"
done

for unit in firewalld.service tuned.service cardwired.service; do
    check "${unit} enabled" systemctl is-enabled "${unit}"
done

kernel="$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f')"

check "SELinux enforcing" grep -qx 'SELINUX=enforcing' /etc/selinux/config
check "one kernel installed" test "$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 1
check "NVIDIA module matches kernel" modinfo -k "${kernel}" nvidia

# The last assignment is the one that applies.
effective_sysctl() {
    systemd-analyze cat-config sysctl.d | sed -nE "s/^-?$1 *= *//p" | tail -1
}

check "firewall zone is LukOS" test "$(firewall-offline-cmd --get-default-zone)" = LukOS
check "firewall opens no ports" test -z "$(firewall-offline-cmd --zone=LukOS --list-ports)"
check "firewall allows only discovery" test \
    "$(firewall-offline-cmd --zone=LukOS --list-services)" = "dhcpv6-client mdns"
check "tracing limited to own children" test "$(effective_sysctl kernel.yama.ptrace_scope)" = 1
check "split lock protection on" test "$(effective_sysctl kernel.split_lock_mitigate)" = 1
check "automatic updates on" systemctl is-enabled uupd.timer

for unit in sshd.service sshd.socket; do
    check "${unit} off" bash -c "! systemctl is-enabled ${unit}"
done

check "automatic bootloader updates off" test \
    "$(systemctl is-enabled bootloader-update.service)" = masked

unsigned_repos() {
    grep -rlE '^gpgcheck *= *(0|false)' /etc/yum.repos.d /usr/share/dnf5/repos.d /etc/distro.repos.d
}
check "every repository checks signatures" test -z "$(unsigned_repos 2>/dev/null)"

exit "${failed}"
