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
| Build | GitHub Actions, podman; `bootc install` for disks, `live/make_iso.sh` for the ISO |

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

GameMode is not in the base and is added by LUK OS. By itself it would change the
CPU settings that `tuned` manages, through helpers that need an extra group.
Here it only asks `tuned` for the performance profile while a game runs, and the
previous profile returns when the game ends. It is chosen for each game; the gain
has not been measured on the laptop yet.

## Updates and rollback

The system in `/usr` is read-only and replaced as a whole. An update is
downloaded in the background and becomes active at the next restart. The
previous version stays on disk and can be chosen in the boot menu. Personal
files in `/var/home` are not part of the image.

Updates come only from signed LUK OS images. The signature is checked against a
public key inside the installed system. GitHub Actions publishes and signs an
image only after all tests pass. The private key is a repository secret, with a
backup kept by the owner. Whoever has that key can sign an update.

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

An unprivileged C++ and QML application in `applications/control-center`. It has
no service of its own with extra rights. Changes go through services that the
base already ships, each with its own polkit rules: `uupd.service` for updates,
`rpm-ostree` for returning to the previous version, `tuned` and `cardwire`.

| Area | Source |
| --- | --- |
| CPU, memory, disk, temperature | `/proc`, `/sys/class/hwmon`, UDisks2 |
| NVIDIA use, memory, temperature | NVML, loaded at run time; a missing driver is a normal state |
| GPU mode | `cardwire`, which Bazzite uses for GPU switching on this image |
| Performance modes | `tuned` through its power-profiles interface: power-saver, balanced, performance |
| System updates and rollback | `rpm-ostree status`, `uupd.service`, `rpm-ostree rollback` |
| Performance for one game | GameMode holds the `tuned` performance profile; nothing is stored |
| Game overlay | one file in `~/.config/environment.d`, removed when turned off |

Reading GPU data can wake a sleeping NVIDIA GPU and cost battery. Control
Center reads the kernel's runtime power state first and does not query NVML
while the GPU is asleep.

Performance modes only select existing tuned profiles. There is no
overclocking or voltage control.

## LUK Store

A C++ and QML front end to libflatpak and AppStream metadata, in
`applications/store`. Flathub is the only source, and only while its signature
check is on. The Store shows each application's permissions before
installation. It cannot install RPMs, scripts or downloaded files. Bazaar, the
store in Bazzite, is removed.

Its page for developers is the one exception. `applications/store/developer` sets
up Python, Node.js, Go, Rust, Java, C# and VS Code through Homebrew, which is
already in Bazzite. The list is fixed, nothing runs with administrator rights, and
Homebrew checks a SHA-256 sum of every download. VS Code's recipe comes from
Universal Blue, because Homebrew's own is for macOS; only that one recipe is
trusted, and the program itself comes from Microsoft's server. Its license does not
allow LUK OS to include it.

## FROST Browser integration

The browser stays a separate project. LUK OS consumes its releases:

- **Format:** an RPM, `frost-browser`, installed when the image is built. The
  download is pinned to a version and SHA-256. New browser versions arrive with
  OS updates. An RPM is used instead of a Flatpak because FROST's sleeping tabs
  need to control its web processes from outside a Flatpak sandbox.
- **Default browser:** a system-wide `mimeapps.list` sets the FROST desktop
  entry for `http`, `https` and `text/html`. The user's own choice in System
  Settings is stored in their home folder and takes priority.
- **Known risk:** WebKitGTK on NVIDIA with Wayland has rendering faults that
  Tauri documents. FROST must be tested on the RTX 4060.
- Until a tested Linux build of FROST exists, development images ship Firefox.

## IT and software work

LUK OS is also meant for learning and doing systems, network and software work.

| Need | Included |
| --- | --- |
| Virtual machines | virt-manager, libvirt, KVM, virtual TPM for Windows 11 guests |
| Networks | Wireshark, nmap, tcpdump, mtr, iperf3, dig, WireGuard, serial console |
| Servers | SSH client, remote desktop client, Ansible |
| Software | git, podman, podman-compose, distrobox, gcc |

Languages and project tools go into distrobox or podman containers, so they
cannot break the system and can differ per project. Packet capture and virtual
machine management ask for a password; users are not added to those groups
silently.

## Security

An audit of the base image on 25 December 2026 found these defaults:

| Finding in the base | LUK OS |
| --- | --- |
| Firewall accepts connections to all ports above 1024, and SSH | Own zone that rejects incoming connections, except local device discovery. Steam streaming and KDE Connect have to be allowed by the user |
| Any program can read another program's memory (`ptrace_scope = 0`) | Limited to a program's own children |
| Split-lock protection turned off for game speed | Kernel default restored |
| Image signatures checked only for Universal Blue's images | LUK OS images are accepted only with the LUK OS signature |
| SSH server off, SELinux enforcing, automatic updates on, package signatures checked | Kept |

`tests/image/smoke.sh` fails the build if any of the finished rows changes. It
reads configuration; a port scan of the running system follows in Phase 2.

Further rules:

- Secure Boot stays on. The base kernel is signed with Universal Blue's key,
  which the user enrolls once at the first boot.
- Disk encryption (LUKS) is offered by the installer.
- Third-party build actions are pinned to commits, the base image to a digest.
- CI has read-only access to the repository until publishing needs more.

## Branding

`branding/files/` mirrors the root of the system. During the build
`branding/apply.py` copies it and replaces names such as `@color.accent@` with
values from `branding/tokens.json`, so a colour is changed in one place.
`branding/render.py` draws the logo, wallpaper and boot animation; it is run by
hand and its output is committed. The initramfs contains the boot screen, so it
is rebuilt in the last build step.
