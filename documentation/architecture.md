# Architecture

Checked against upstream sources on 25 December 2026.

## Summary

| Layer | Choice |
| --- | --- |
| Base | `ghcr.io/ublue-os/bazzite-nvidia-open:stable`, Fedora 45 |
| Delivery | OCI image, installed and updated with bootc / rpm-ostree |
| Desktop | KDE Plasma 6 on Wayland, with LUK OS shell components in QML |
| Login | SDDM with a LUK OS theme |
| Own applications | C++20, Qt 6, QML; privileged work through a small polkit-guarded D-Bus service |
| Applications | Flatpak from Flathub, installed per system |
| Browser | FROST Browser, developed in its own repository |
| Build | GitHub Actions, podman, `image-builder` for disks and ISO |

## Why this base

Three starting points were compared.

| Option | For | Against |
| --- | --- | --- |
| Fedora Kinoite + own gaming stack | Smallest base, full control | We would build and sign kernel modules, and maintain NVIDIA, Steam and Gamescope integration ourselves |
| **Bazzite NVIDIA image + own layer** | NVIDIA driver, Steam, Lutris, Gamescope, MangoHud, GPU switching and controller support already integrated and updated together | We inherit Bazzite's choices and must remove or replace its branding |
| Fork of Bazzite | Every detail can change | A fork has to be merged with a fast-moving upstream forever; Bazzite itself recommends deriving instead |

LUK OS derives from Bazzite. The work then goes into what makes LUK OS
different: the desktop, Control Center, Store, boot and login experience. The
base is one line in the `Containerfile`, so it can be changed later.

The `nvidia-open` variant is used, not `nvidia`, which carries the older LTS
driver and LTS kernel. NVIDIA recommends its open kernel modules for this GPU
generation. The user-space driver is still NVIDIA's proprietary one.

Base image as published on 21 December 2026: version `45.20261221.0`,
4.9 GB compressed in 256 layers.

GameMode is not in the base and is added by LUK OS. It overlaps with `tuned`,
which also changes CPU settings, so their combined effect must be measured on the
laptop before GameMode is switched on for every game.

## Updates and rollback

The system in `/usr` is read-only and replaced as a whole. An update is
downloaded in the background and becomes active at the next restart. The
previous version stays on disk and can be chosen in the boot menu. Personal
files in `/var/home` are not part of the image.

Updates come only from signed LUK OS images. The signature is checked against a
public key inside the installed system. Signing is set up in Phase 2, before
anything is published.

Bazzite's own helper for switching versions, `bazzite-rollback-helper`, always
switches to `ublue-os` images and would silently replace LUK OS with Bazzite.
LUK OS removes it. Control Center will offer rollback instead.

## Compatibility with Bazzite's scripts

Bazzite's scripts read `/usr/share/ublue-os/image-info.json`. Several test
whether `image-name` contains `nvidia` or `deck` and change Steam and Flatpak
behaviour accordingly. The image is therefore named `luk-os-nvidia`, and
`tests/` checks that this stays true.

`VERSION_ID` in `os-release` stays the Fedora version, because image tools use
it to pick a distribution definition. The LUK OS version is in `VERSION`,
`IMAGE_VERSION` and `PRETTY_NAME`.

## Desktop

Plasma provides windows, displays, networking, sound and power. LUK OS adds:

- a Global Theme package (`org.lukos.desktop`): colours, window decoration,
  splash, lock screen and default layout
- Plasma widgets in QML for the taskbar, launcher, quick settings and
  notification centre
- wallpaper, icon theme and cursor theme

These use Plasma's public package formats, so a Plasma update is less likely to
break them than a patched shell would be. KWin is not forked.

## Login

Fedora moved KDE to Plasma Login Manager in Fedora 44, and it does not support
custom QML themes. A distinct LUK OS login screen needs SDDM, which is still
packaged. If Fedora drops SDDM, the fallback is Plasma Login Manager with LUK OS
wallpaper and colours.

## LUK Control Center

An unprivileged QML application, plus `lukos-settingsd`, a system D-Bus service.
The service exposes a short list of named operations, each with its own polkit
action. It never accepts a command line or file path to run.

| Area | Source |
| --- | --- |
| CPU, memory, disk, temperature | `/proc`, `/sys/class/hwmon`, UDisks2 |
| NVIDIA use, memory, temperature | NVML, loaded at run time; a missing driver is a normal state |
| GPU mode | `cardwire`, which Bazzite uses for GPU switching on this image |
| Performance modes | `tuned` through its power-profiles interface: power-saver, balanced, performance |
| System updates and rollback | `bootc status`, `bootc upgrade`, `rpm-ostree` history |
| Applications | libflatpak |

Reading GPU data can wake a sleeping NVIDIA GPU and cost battery. Control
Center reads the kernel's runtime power state first and does not query NVML
while the GPU is asleep.

Performance modes only select existing tuned profiles. There is no
overclocking or voltage control.

## LUK Store

A QML front end to libflatpak and AppStream metadata. Flathub is the only
source by default. The Store shows each application's permissions before
installation. It cannot install RPMs, scripts or downloaded files.

## FROST Browser integration

The browser stays a separate project. LUK OS consumes its releases:

- **Format:** Flatpak is proposed for LUK OS, because the browser can then
  update without a new OS image. Files under `/usr` are read-only, so a
  self-updating RPM would not work here. An RPM still suits other Fedora systems.
- **Preinstall:** the ISO contains the Flatpak, so it works without a network.
- **Default browser:** a system-wide `mimeapps.list` sets the FROST desktop
  entry for `http`, `https` and `text/html`. The user's own choice in System
  Settings is stored in their home folder and takes priority.
- **Known risk:** WebKitGTK on NVIDIA with Wayland has rendering faults that
  Tauri documents. FROST must be tested on the RTX 4060.
- Until a tested Linux build of FROST exists, development images ship Firefox.

## Security

- SELinux enforcing and firewalld enabled, as in the base; tests check both.
- Secure Boot stays on. The base kernel is signed with Universal Blue's key,
  which the user enrolls once at the first boot.
- Disk encryption (LUKS) is offered by the installer.
- Third-party build actions are pinned to commits, the base image to a digest.
