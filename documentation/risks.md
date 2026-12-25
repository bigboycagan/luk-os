# Risks

Target, read from the laptop on 25 December 2026: Lenovo ThinkBook 16p G4 IRH
(21J8), Intel Core i7-13700H, NVIDIA RTX 4060 Laptop (8 GB), Intel Iris Xe,
32 GB RAM, 1 TB NVMe, internal 2560x1600 panel, Windows 11 Pro. The brief says
i7-13800H; the machine reports i7-13700H. Linux has not been run on it yet.

## Hardware

| Risk | What is known | Plan |
| --- | --- | --- |
| No room on the disk | No unallocated space. C: has 174 GB free, D: has 279 GB free and is the last partition | Owner shrinks D: in Windows before installing |
| One internal disk | Windows and LUK OS share it, so an installer fault could affect Windows | See [dual-boot.md](dual-boot.md). An external test disk comes first |
| BitLocker | Secure Boot is on. Encryption status could not be read without administrator rights | Owner checks with `manage-bde -status` and backs up the key before any partition change |
| Small EFI partition | The Windows one is 100 MB | LUK OS uses its own, as already required |
| Sleep | Only Modern Standby (S0) is available, not S3. An open Bazzite report of a blank display after resume with NVIDIA 620.73.04 concerns S3 on a desktop, so it may not apply | Test resume and overnight battery drain from an external disk |
| External monitor | It is connected through the NVIDIA GPU, so integrated-only mode would turn it off | Control Center refuses or warns while such a display is in use |
| Hybrid graphics | Users report the NVIDIA GPU staying on, which costs battery and heat | Measure power state in each `cardwire` mode |
| Speakers | Cirrus CSC3551 amplifier. The image contains firmware files for this subsystem ID, 17AA38AB | Listen to both speakers |
| Fingerprint reader | Goodix 27C6:659A, support not checked | Test with `fprintd` |
| Display scaling | The internal panel needs fractional scaling; older X11 games can look soft | Test at 125 % and 150 % |

Wi-Fi and Bluetooth are Intel AX211, which has a driver in the Linux kernel.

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
