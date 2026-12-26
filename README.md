# LUK OS

Built for Performance.

LUK OS is a Linux distribution for gaming, development and everyday use. It is
a bootable container image derived from Bazzite (Fedora Atomic, KDE Plasma),
with its own desktop components, applications and visual identity.

**Status: Phase 1.** There is no bootable LUK OS image yet. See the
[roadmap](documentation/roadmap.md) for what exists and what has been tested.

## Read first

- [Architecture](documentation/architecture.md)
- [Hardware and project risks](documentation/risks.md)
- [Dual boot with Windows](documentation/dual-boot.md)
- [Design language](documentation/design-language.md)
- [Roadmap](documentation/roadmap.md)

## Layout

| Path | Contents |
| --- | --- |
| `Containerfile` | The OS image definition |
| `system/` | Build steps that turn the base image into LUK OS |
| `installer/` | Partitioning and installation next to Windows |
| `branding/` | Design tokens, and the logo, wallpaper, boot, login and desktop themes made from them |
| `tests/` | Unit tests, and smoke tests that run inside the built image |
| `documentation/` | Architecture, decisions, risks, procedures |

`desktop/`, `applications/` and `packages/` are added in the phase
that first puts working code in them.

## Commands

```
just check   # lint and unit tests, no container runtime needed
just build   # build the image with podman
just smoke   # run the smoke tests inside the built image
just vm         # install to a disk file and boot it in QEMU (root)
just dual-boot  # the same, next to a stand-in for Windows (root)
```
