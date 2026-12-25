#!/usr/bin/env bash
# Installs what Bazzite does not include. The i686 library is for 32-bit games.
set -euo pipefail

dnf5 -y install gamemode gamemode.i686
dnf5 clean all
rm -rf /var/lib/dnf /var/log/dnf5.log*
