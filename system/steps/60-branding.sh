#!/usr/bin/env bash
# Applies the LUK OS look: login screen, boot screen, desktop theme.
set -euo pipefail

branding="$(dirname "$(readlink -f "$0")")/../../branding"

"${branding}/apply.py" /

for catalogue in "${branding}"/translations/*/*.po; do
    language="$(basename "$(dirname "${catalogue}")")"
    msgfmt --check-format --output-file="/usr/share/locale/${language}/LC_MESSAGES/$(basename "${catalogue}" .po).mo" \
        "${catalogue}"
done

# Plasma's own login manager has no themes, so SDDM takes its place.
systemctl disable plasmalogin.service
systemctl enable --force sddm.service

# The password prompt for encrypted disks uses Plymouth's own pictures.
for picture in bullet capslock entry keyboard keymap-render lock; do
    cp "/usr/share/plymouth/themes/spinner/${picture}.png" /usr/share/plymouth/themes/lukos/
done

# Bazzite's first-run window, news, manual and terminal shortcuts, and Steam
# starting with every sign-in. Its updater stays until LUK OS has its own.
rm /etc/skel/.config/autostart/{bazzite-portal,steam}.desktop \
    /etc/xdg/autostart/bazzite-announcement.desktop \
    /usr/share/applications/{bazzite-documentation,discourse,io.github.ublue_os.yafti_gtk}.desktop \
    /etc/profile.d/bazzite-neofetch.sh

# Pins Bazzite's applications to the taskbar.
rm /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/bazzite-pins.js

gtk-update-icon-cache --force --quiet /usr/share/icons/hicolor
