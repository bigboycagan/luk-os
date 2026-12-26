image := "localhost/luk-os-nvidia:dev"

default:
    @just --list

# Lint and unit tests; needs shellcheck and python3
check:
    shellcheck system/build.sh system/steps/*.sh tests/image/*.sh tests/vm/install.sh tests/vm/update.sh installer/*.sh live/*.sh applications/store/developer/lukos-developer .github/tag.sh
    shellcheck --shell=bash --exclude=SC1091,SC2154 tests/vm/guest_report.sh tests/vm/install_report.sh tests/vm/installed_report.sh tests/vm/update_report.sh tests/vm/upgrade_report.sh tests/vm/live_report.sh tests/vm/windows_disk.sh tests/vm/install_live.sh tests/vm/live.sh
    python3 -m unittest discover -s tests

# Run as root if you also want to run vm
build:
    podman build --tag {{ image }} .

# Checks that run inside the built image
smoke:
    podman run --rm --volume ./tests/image:/tests:ro,z {{ image }} /tests/smoke.sh

# Install every language of the Store's developer page; needs the internet
developer:
    podman run --rm --volume ./tests/image:/tests:ro,z {{ image }} /tests/developer.sh

# Install to a disk file and boot it in QEMU; needs root
vm:
    tests/vm/install.sh {{ image }} output/disk.raw
    tests/vm/boot.py output/disk.raw output/boot
    tests/vm/boot.py --desktop output/disk.raw output/desktop

# Update an installed system and return to the previous version; needs root
update:
    tests/vm/install.sh {{ image }} output/disk.raw
    tests/vm/update.sh {{ image }} output/disk.raw output/update

# Make the USB image, to try or install LUK OS; needs root
usb:
    podman build --build-arg IMAGE={{ image }} --tag localhost/luk-os-live:dev --file live/Containerfile .
    live/make_iso.sh localhost/luk-os-live:dev output/luk-os.iso

# Start the USB image next to a stand-in for Windows; needs root
live: usb
    tests/vm/live.sh output/luk-os.iso output/live

# Install from the USB image next to a stand-in for Windows; needs root
install: usb
    tests/vm/install_live.sh {{ image }} output/luk-os.iso output/install
