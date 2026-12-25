# Risks

Target: Intel Core i7-13800H, NVIDIA RTX 4060 Laptop (8 GB), 32 GB RAM, 1 TB
NVMe, 2K display, Windows 11. Nothing has been tested on this laptop yet.

## Hardware

| Risk | Why | Plan |
| --- | --- | --- |
| Suspend and resume | An open Bazzite report describes a blank display after S3 resume with NVIDIA 620.73.04 on a desktop RTX 5070; 615.78.08 worked. It is not known whether this laptop is affected or whether 620.85.02 fixes it | Test from a live USB before installing. Keep the last good image to roll back to |
| Hybrid graphics | Users report the NVIDIA GPU staying on, which costs battery and heat | Measure power state and battery drain with `cardwire` in each mode |
| External monitors | On many laptops the outputs are wired to the NVIDIA GPU, so integrated-only mode disables them | Find the wiring on the real machine; warn before changing mode |
| Display scaling | A 2K laptop panel usually needs fractional scaling; older X11 games can look soft | Test at 125 % and 150 % |
| Wi-Fi, Bluetooth, audio, function keys, fingerprint | Depend on the exact laptop model, which is not known yet | Read the model and device IDs, then test from a live USB |
| One internal disk | Windows and LUK OS would share it, so an installer fault could affect Windows | See [dual-boot.md](dual-boot.md). An external test disk comes first |
| BitLocker | Changing Secure Boot or the boot path can ask for the recovery key | Key backed up first; Secure Boot stays on; Windows is never started through GRUB |

A virtual machine cannot test NVIDIA graphics, GPU switching, suspend, battery
life, Wi-Fi or Bluetooth. Those need the laptop.

## Software and project

| Risk | Plan |
| --- | --- |
| Upstream deletes base images older than 90 days, so an old pin stops building | Keep our own published images; update the pin regularly and test each update |
| `bootc-image-builder`, used by most guides and the Universal Blue template, is being retired | Build with `image-builder` from the start. Btrfs root needs care: a current report says its default-filesystem option fails with btrfs |
| ISO size: Bazzite's image alone is 4.9 GB compressed, and GitHub release files are limited to 2 GB | Choose separate ISO hosting before Phase 9 |
| Plasma updates can break shell widgets | Use public package formats, and start the shell in a virtual machine on every base update |
| Bazzite removes or renames something LUK OS relies on | Smoke tests inside the built image fail the build |

## Games

Not every Windows game runs on Linux. Games with kernel-level anti-cheat are the
main gap. Valorant and other games that need Riot Vanguard are not supported;
Windows remains installed for them. LUK OS says this where games are installed,
and links to ProtonDB and Are We Anti-Cheat Yet for individual titles.
