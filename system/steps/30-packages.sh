#!/usr/bin/env bash
# Installs what Bazzite does not include. Graphical applications that work as
# Flatpaks do not belong here.
set -euo pipefail

packages=(
    # Gaming. The i686 library is for 32-bit games. Without its architecture,
    # the first name would be satisfied by the second package.
    gamemode.x86_64
    gamemode.i686

    # Virtual machines; swtpm provides the TPM that Windows 11 guests need
    libvirt-client
    libvirt-daemon-config-network
    libvirt-daemon-kvm
    qemu-kvm
    swtpm
    virt-manager

    # Networks; picocom is for the serial console of switches and routers
    iperf3
    nmap
    picocom
    wireshark

    # Servers and software
    ansible-core
    podman-compose
    strace

    # Login screen and fonts
    jetbrains-mono-fonts
    rsms-inter-fonts
    sddm
    sddm-wayland-plasma
)

dnf5 -y install "${packages[@]}"
# LUK Store takes its place. It opens no downloaded .flatpakref files, because
# those can add sources that nobody checked.
dnf5 -y remove bazaar krunner-bazaar
sed -i '/Bazaar/d' /etc/xdg/mimeapps.list

dnf5 clean all
rm -rf /var/lib/dnf /var/log/dnf5.log*
