# Roadmap

Each phase ends with a check that can be run and repeated. A phase is not done
because its files exist.

| Phase | Result | Done when |
| --- | --- | --- |
| 1 Architecture | These documents, repository, first image definition | Owner has read the architecture; CI builds the image and its smoke tests pass |
| 2 Prototype | Signed image and a virtual machine disk | CI boots the disk to the desktop with no failed units, updates it, and rolls it back |
| 3 Branding | Logo, wallpaper, colours, boot splash, SDDM theme | Screenshots from the running system at 100 %, 125 % and 150 % scale; contrast tests pass |
| 4 Desktop | Spring type, taskbar, launcher, quick settings, notifications | Each works with mouse, touchpad and keyboard, with reduced motion, and on two displays |
| 5 Control Center | Working system, GPU, performance and update pages | Values match `nvidia-smi`, `tuned-adm` and `bootc`; every setting can be reversed |
| 6 Gaming | Launch options, Proton management, compatibility notes | Named games run on the laptop, with results recorded |
| 7 Store | Search, install, update, remove, permissions | Full cycle on real Flathub applications, including network loss |
| 8 Testing | Hardware, dual-boot and recovery results | Every test in `dual-boot.md` passes; laptop checklist complete |
| 9 Release | ISO, installation guide, release notes | A clean install from the published ISO by following only the guide |

Dual-boot installer work starts in Phase 2 and runs alongside the others,
because a mistake there costs the most.

A live USB test on the laptop should happen right after Phase 2. It writes
nothing to the internal disk and answers most questions in
[risks.md](risks.md).

The Linux version of FROST Browser is developed in its own repository. LUK OS
needs a tested build from it by Phase 6.

## Open choices

- Whether the repository and images are public. Installed systems can download
  updates without credentials only from public images.
- Licence for LUK OS code.
- Where to host the ISO.
