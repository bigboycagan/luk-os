#!/usr/bin/env python3
"""Boots a LUK OS disk in QEMU, checks the running system, takes a screenshot.

The check script is handed to systemd as a credential through SMBIOS, so the
tested disk is exactly what a user would install. Changes to the disk are
discarded, except in the live and installation tests.
"""

import argparse
import base64
import gzip
import os
import re
import shlex
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

FIRMWARE = Path("/usr/share/OVMF")
TIMEOUT_SECONDS = 900
INSTALL_TIMEOUT_SECONDS = 3000
UPGRADE_TIMEOUT_SECONDS = 2400
# Time for the login screen to draw after its service has started.
SETTLE_SECONDS = 20
# "gizli disk" by the places of the keys on a Turkish keyboard, where i is not in
# its usual place.
PASSPHRASE_KEYS = "g apostrophe z l apostrophe spc d apostrophe s k ret".split()
# These describe the NVIDIA GPU to containers, and the test machine has none.
FAIL_WITHOUT_NVIDIA_GPU = {"nvidia-cdi-refresh.path", "nvidia-cdi-refresh.service"}


def credential(name, text):
    value = base64.b64encode(text.encode()).decode()
    return ["-smbios", f"type=11,value=io.systemd.credential.binary:{name}={value}"]


def signed_in_arguments(installed):
    """Signs in, to look at the desktop. Adds a user for this start if there is none."""
    user = "cagan" if installed else "test"
    sign_in = (
        "f /etc/sddm.conf.d/test.conf 0644 root root - "
        f"[Autologin]\\nUser={user}\\nSession=plasma\\n\n"
    )
    if installed:
        return credential("tmpfiles.extra", sign_in)
    return credential(
        "sysusers.extra", 'u test 1000 "Test" /var/home/test /bin/bash\n'
    ) + credential(
        "tmpfiles.extra",
        "C /var/home/test 0700 test test - /etc/skel\n"
        "Z /var/home/test - test test\n" + sign_in,
    )


def guest_check_arguments(update, live, install, installed, upgrade):
    here = Path(__file__).parent
    script = "echo started yes\n" + (here / "guest_report.sh").read_text()
    if install:
        script += f"LUKOS_TEST_KEY={shlex.quote(install.read_text().strip())}\n"
        script += (here / "install_report.sh").read_text()
    if installed:
        script += (here / "installed_report.sh").read_text()
    if upgrade:
        script += "set -o pipefail\n" + (here / "upgrade_report.sh").read_text()
    if update:
        script += "set -o pipefail\n" + (here / "update_report.sh").read_text()
    if live and not install:
        script += (here / "live_report.sh").read_text()
    script += "echo finished yes\n"
    encoded = base64.b64encode(gzip.compress(script.encode(), mtime=0)).decode()
    unit = (
        "[Unit]\nAfter=graphical.target\n"
        "[Service]\nType=exec\n"
        "StandardOutput=file:/dev/virtio-ports/lukos.report\n"
        f'ExecStart=/usr/bin/bash -c "echo {encoded} | base64 -d | gunzip | bash"\n'
    )
    return credential("systemd.extra-unit.lukos-check.service", unit) + credential(
        "systemd.unit-dropin.graphical.target", "[Unit]\nWants=lukos-check.service\n"
    )


def start(output, arguments):
    live = arguments.live
    from_menu = arguments.installed or arguments.upgrade or arguments.windows
    kept = live or from_menu
    snapshot = "off" if kept else "on"
    boot_drive = []
    if live:
        boot_drive = [
            "-device", "qemu-xhci",
            "-drive", f"if=none,id=boot,format=raw,readonly=on,file={live}",
            "-device", "usb-storage,drive=boot,bootindex=0",
        ]  # fmt: skip
    update_drive = []
    if arguments.update:
        update_drive = ["-drive", f"if=virtio,format=raw,readonly=on,file={arguments.update}"]
    # Holds the boot menu, so the installed system has to find the same one.
    variables = arguments.variables or output / "firmware-variables.fd"
    if not from_menu:
        shutil.copy(FIRMWARE / "OVMF_VARS_4M.fd", variables)
    acceleration = "kvm" if os.access("/dev/kvm", os.W_OK) else "tcg"
    print(f"acceleration: {acceleration}")
    return subprocess.Popen(
        [
            "qemu-system-x86_64",
            "-machine", f"q35,accel={acceleration}",
            "-cpu", "host" if acceleration == "kvm" else "max",
            "-smp", str(os.cpu_count()),
            "-m", "6G",
            "-drive", f"if=pflash,format=raw,readonly=on,file={FIRMWARE}/OVMF_CODE_4M.fd",
            "-drive", f"if=pflash,format=raw,file={variables}",
            "-drive", f"if=virtio,format=raw,snapshot={snapshot},file={arguments.disk}",
            *boot_drive,
            *update_drive,
            "-nic", "user,model=virtio-net-pci",
            "-device", "virtio-vga,xres=1920,yres=1200",
            "-display", "none",
            "-serial", f"file:{output}/console.log",
            "-device", "virtio-serial",
            "-chardev", f"file,id=report,path={output}/report.txt",
            "-device", "virtserialport,chardev=report,name=lukos.report",
            "-monitor", f"unix:{output}/monitor.sock,server,nowait",
            *guest_check_arguments(
                bool(arguments.update),
                bool(live),
                arguments.install,
                arguments.installed,
                arguments.upgrade,
            ),
            *(signed_in_arguments(from_menu) if arguments.desktop and not live else []),
        ]
    )  # fmt: skip


def stop(machine, output):
    """Presses the power button, and cuts the power if that does not work."""
    if machine.poll() is None:
        monitor(output, "system_powerdown")
        try:
            machine.wait(timeout=90)
        except subprocess.TimeoutExpired:
            print("The machine did not shut down by itself.")
    machine.kill()
    machine.wait()


def monitor(output, command, settle=2):
    with socket.socket(socket.AF_UNIX) as connection:
        connection.connect(str(output / "monitor.sock"))
        connection.sendall(f"{command}\n".encode())
        time.sleep(settle)


def finished(report):
    return report.exists() and "finished yes" in report.read_text(errors="replace")


def wait_for_report(machine, report, timeout):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if machine.poll() is not None:
            return False
        if finished(report):
            return True
        time.sleep(2)
    return False


def starts(report):
    text = report.read_text(errors="replace") if report.exists() else ""
    return text.count("started yes")


def unlock(machine, output, report, start_number):
    """Types the disk's password until the system is there to report."""
    for attempt in range(8):
        time.sleep(30)
        if machine.poll() is not None or starts(report) >= start_number:
            return
        monitor(output, f"screendump {output}/unlock-{attempt}.png -f png")
        for key in PASSPHRASE_KEYS:
            monitor(output, f"sendkey {key}", settle=0.3)


def firmware_starts(output):
    """The names that the firmware says it starts, in order."""
    log = output / "console.log"
    text = log.read_text(errors="replace") if log.exists() else ""
    return re.findall(r'BdsDxe: starting Boot[0-9A-F]{4} "([^"]*)"', text)


def choose_luk_os(output, start_number, timeout):
    """Windows is chosen already in the start menu, and LUK OS is below it."""
    for _ in range(timeout):
        time.sleep(1)
        if firmware_starts(output).count("LUK OS") >= start_number:
            break
        if finished(output / "report.txt"):
            return
    time.sleep(4)
    monitor(output, f"screendump {output}/menu.png -f png")
    monitor(output, "sendkey down", settle=0.5)
    monitor(output, "sendkey ret")


def check_windows_starts(machine, output, expected):
    """Touches no key. The stand-in for Windows switches the machine off."""
    try:
        machine.wait(timeout=120)
    except subprocess.TimeoutExpired:
        monitor(output, f"screendump {output}/screen.png -f png")
    started = firmware_starts(output)
    said = "STAND-IN FOR WINDOWS" in (output / "console.log").read_text(errors="replace")
    print(f"started by the firmware: {started}, Windows ran: {said}")
    return [] if said and started == expected else [f"started: expected {expected} and Windows"]


def problems(report, arguments):
    lines = [line.partition(" ") for line in report.splitlines()]
    failed = {value for key, _, value in lines if key == "failed"}
    found = [f"unit failed: {unit}" for unit in failed - FAIL_WITHOUT_NVIDIA_GPU]
    values = {key: value for key, _, value in lines}
    # An update test starts several times, and a unit may fail in only one.
    boots = []
    for key, _, value in lines:
        if key == "state":
            boots.append([value, "running"])
        elif key == "failed" and boots:
            boots[-1][1] = "degraded"
    found += [f"state: expected {should}, got {state}" for state, should in boots if state != should]
    if not boots:
        found.append("state: not reported")
    expected = {
        "selinux": "Enforcing",
        "login": "active",
        "firewall": "LukOS",
        "finished": "yes",
    }
    if arguments.desktop:
        expected |= {"desktop": "active", "widget-errors": "0", "meta-a-owners": "1"}
        expected |= {
            "game-mode": "gamemode is active",
            "game-profile": "throughput-performance-bazzite",
            "profile-afterwards": "balanced-bazzite",
        }
    if arguments.live and not arguments.install:
        expected |= {
            "disk-mounts": "0",
            "user-mounts-disk": "no",
            "user-is-admin": "no",
            "own-boot-entries": "0",
        }
    if arguments.update:
        expected |= {
            "before-update": "first",
            "after-update": "second",
            "kept-by-update": "yes",
            "after-rollback": "first",
            "kept-by-rollback": "yes",
        }
    if arguments.install:
        expected |= {
            "disk-offered": "/dev/vda",
            "refused": "signature",
            "partitions-after-refusal": "5",
            "installed": "done",
            "left-mounted": "0",
        }
    if arguments.installed:
        expected |= {
            "efi-mount": "LUKOS-EFI",
            "windows-mounted": "0",
            "encrypted": "1",
            "password": "works",
            "person": "cagan:Çağan:/var/home/cagan",
            "administrator": "1",
            "computer": "deneme",
            "language": "tr_TR.UTF-8",
            "time-zone": "Europe/Istanbul",
            "updates-from": "ghcr.io/bigboycagan/luk-os-nvidia:stable containerPolicy",
            "first-boot": "LUK OS",
            "second-boot": "Windows Boot Manager",
            "luk-entries": "1",
        }
    if arguments.upgrade:
        expected |= {
            "upgraded": "yes",
            "order-after-upgrade": "LUK OS,Windows Boot Manager",
            "returned": "yes",
            "order-after-return": "LUK OS,Windows Boot Manager",
        }
    for key, value in expected.items():
        if values.get(key) != value:
            found.append(f"{key}: expected {value}, got {values.get(key)}")
    if ":5355" in values.get("listening", ""):
        found.append("LLMNR is listening on the network")
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("disk", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument(
        "--desktop", action="store_true", help="sign in and check the desktop"
    )
    parser.add_argument(
        "--update",
        type=Path,
        metavar="IMAGE",
        help="update to the image on this disk and return to the first one",
    )
    parser.add_argument(
        "--live",
        type=Path,
        metavar="ISO",
        help="start this USB image instead of the disk, and check the desktop",
    )
    parser.add_argument(
        "--install",
        type=Path,
        metavar="KEY",
        help="with --live: install to the disk, from a local registry signed with this key",
    )
    parser.add_argument(
        "--installed", action="store_true", help="start the system that --install made"
    )
    parser.add_argument(
        "--upgrade",
        action="store_true",
        help="update what --install made to the published system, and return",
    )
    parser.add_argument(
        "--windows",
        metavar="NAMES",
        help="press nothing, and expect the firmware to start these, and Windows to run",
    )
    parser.add_argument(
        "--variables", type=Path, metavar="FILE", help="keep the firmware's settings here"
    )
    arguments = parser.parse_args()
    arguments.desktop = arguments.desktop or bool(arguments.live) or arguments.installed
    arguments.desktop = arguments.desktop or arguments.upgrade

    output = arguments.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    report = output / "report.txt"

    machine = start(output, arguments)
    if arguments.windows:
        try:
            found = check_windows_starts(machine, output, arguments.windows.split(","))
        finally:
            stop(machine, output)
        for problem in found:
            print(f"FAIL  {problem}")
        sys.exit(1 if found else 0)

    timeout = INSTALL_TIMEOUT_SECONDS if arguments.install else TIMEOUT_SECONDS
    try:
        if arguments.installed:
            choose_luk_os(output, 1, 60)
            unlock(machine, output, report, 1)
        if arguments.upgrade:
            for number in (1, 2, 3):
                choose_luk_os(output, number, UPGRADE_TIMEOUT_SECONDS)
                unlock(machine, output, report, number)
        if wait_for_report(machine, report, timeout):
            time.sleep(SETTLE_SECONDS * (3 if arguments.desktop else 1))
        if machine.poll() is None:
            monitor(output, f"screendump {output}/screen.png -f png")
            if arguments.desktop:
                for key, picture in (("meta_l", "launcher"), ("meta_l-a", "quick-settings")):
                    monitor(output, f"sendkey {key}")
                    time.sleep(5)
                    monitor(output, f"screendump {output}/{picture}.png -f png")
                    monitor(output, "sendkey esc")
    finally:
        stop(machine, output)

    text = report.read_text(errors="replace") if report.exists() else ""
    print(text or "The machine sent no report. See console.log.")
    found = problems(text, arguments)
    for problem in found:
        print(f"FAIL  {problem}")
    sys.exit(1 if found else 0)


if __name__ == "__main__":
    main()
