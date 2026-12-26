#!/usr/bin/env bash
# Turns the LUK OS image into a live system that leaves the computer's disks
# alone. Runs inside the image build.
set -euo pipefail

# Secure Boot refuses Bazzite's kernel until its key has been added to the
# computer. Fedora's kernel starts everywhere, but has no NVIDIA driver, so the
# free one takes over.
rpm --query --all --queryformat '%{NAME}\n' 'kmod-*' kernel kernel-core kernel-modules \
    kernel-modules-core kernel-modules-extra kernel-devel kernel-devel-matched |
    grep -vx kmod-libs | xargs dnf5 -y --setopt=protect_running_kernel=False remove
dnf5 -y versionlock clear
rm -rf /usr/lib/modules/*
dnf5 -y --repo=fedora --repo=updates --setopt=tsflags=noscripts install \
    kernel-core kernel-modules kernel-modules-extra nvidia-gpu-firmware \
    dracut-live grub2-efi-x64-cdboot

# No administrator rights, so nobody can write to the computer's own disks from
# here, except the installer to free space. The empty password unlocks the screen.
useradd --create-home --comment "LUK OS" --shell /bin/bash luk
passwd --delete luk
install -d /etc/sddm.conf.d
printf '[Autologin]\nUser=luk\nSession=plasma\n' >/etc/sddm.conf.d/live.conf

install -D -t /usr/lib/lukos-installer /ctx/installer/{install.py,partition.py,boot-entry.sh}
install -D -m 644 -t /usr/share/polkit-1/actions /ctx/live/org.lukos.installer.policy
favourites=/usr/share/kde-settings/kde-profile/default/xdg/kicker-extra-favoritesrc
sed -i 's/^Prepend=/&org.lukos.installer.desktop;/' "${favourites}"
grep -q org.lukos.installer "${favourites}"
install -d -o luk -g luk /home/luk/Desktop
install -o luk -g luk -m 755 -t /home/luk/Desktop /usr/share/applications/org.lukos.installer.desktop

# Work on disks, and updates of a system that is gone after a restart.
systemctl mask \
    bazzite-flatpak-manager.service bazzite-hardware-setup.service brew-setup.service \
    ldconfig.service \
    dnf-makecache.timer fstrim.timer greenboot-healthcheck.service \
    greenboot-set-rollback-trigger.service lvm-devices-import.path \
    lvm-devices-import.service lvm2-monitor.service mdmonitor.service \
    nvidia-cdi-refresh.path nvidia-cdi-refresh.service nvidia-powerd.service \
    raid-check.timer rpm-ostree-countme.timer \
    ublue-nvidia-flatpak-runtime-sync.service ublue-nvidia-flatpak-runtime-verify.service \
    ublue-os-media-automount.service uupd.timer

kernel="$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f')"
depmod "${kernel}"
mkdir -p /var/roothome
DRACUT_NO_XATTR=1 dracut --quiet --force --no-hostonly --reproducible \
    --add dmsquash-live --kver "${kernel}" "/usr/lib/modules/${kernel}/initramfs.img"
rmdir /var/roothome

# What the firmware starts from the stick. Fedora's fallback loader is left out:
# it adds an entry to the computer's boot menu.
efi=/usr/lib/lukos-live/EFI/BOOT
install -d "${efi}"
cp /usr/lib/efi/shim/*/EFI/BOOT/BOOTX64.EFI /usr/lib/efi/shim/*/EFI/fedora/mmx64.efi "${efi}"
cp /usr/lib/efi/grub2/*/EFI/fedora/gcdx64.efi "${efi}/grubx64.efi"
cp /ctx/live/grub.cfg "${efi}"

dnf5 clean all
