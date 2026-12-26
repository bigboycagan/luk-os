# LUK OS

Built for Performance.

LUK OS is a Linux distribution for gaming, development and everyday use. It is
a bootable container image derived from Bazzite (Fedora Atomic, KDE Plasma),
with its own desktop components, applications and visual identity.

**Status: in development.** LUK OS installs, starts, updates and rolls back in a
virtual machine, checked for every change. Published images are signed, and an
installed system accepts no others. It has not run on a real computer yet and
there is no release. Do not install it on a computer that you need. See the
[roadmap](documentation/roadmap.md).

## Read first

- [Architecture](documentation/architecture.md)
- [Hardware and project risks](documentation/risks.md)
- [Try it from a USB stick](documentation/live-usb.md)
- [Dual boot with Windows](documentation/dual-boot.md)
- [Design language](documentation/design-language.md)
- [Roadmap](documentation/roadmap.md)

## Layout

| Path | Contents |
| --- | --- |
| `Containerfile` | The OS image definition |
| `system/` | Build steps that turn the base image into LUK OS |
| `live/` | The system that starts from a USB stick, and its ISO |
| `installer/` | Partitioning and installation next to Windows |
| `applications/` | LUK OS applications; the Control Center and the Store |
| `branding/` | Design tokens, and the logo, wallpaper, boot, login and desktop themes made from them |
| `tests/` | Unit tests, and smoke tests that run inside the built image |
| `documentation/` | Architecture, decisions, risks, procedures |

## Commands

```
just check      # lint and unit tests, no container runtime needed
just build      # build the image with podman
just smoke      # run the smoke tests inside the built image
just vm         # install to a disk file and boot it in QEMU (root)
just dual-boot  # the same, next to a stand-in for Windows (root)
just usb        # make the USB image (root)
just live       # start the USB image next to a stand-in for Windows (root)
```
