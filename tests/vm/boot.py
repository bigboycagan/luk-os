#!/usr/bin/env python3
"""Boots a LUK OS disk in QEMU, checks the running system, takes a screenshot.

The check script is handed to systemd as a credential through SMBIOS, so the
tested disk is exactly what a user would install. Changes to the disk are
discarded, except in the dual-boot and live tests.
"""

import argparse
import base64
import gzip
import os
import shlex
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

FIRMWARE = Path("/usr/share/OVMF")
TIMEOUT_SECONDS = 900
# Time for the login screen to draw after its service has started.
SETTLE_SECONDS = 20
# These describe the NVIDIA GPU to containers, and the test machine has none.
FAIL_WITHOUT_NVIDIA_GPU = {"nvidia-cdi-refresh.path", "nvidia-cdi-refresh.service"}


def credential(name, text):
    value = base64.b64encode(text.encode()).decode()
    return ["-smbios", f"type=11,value=io.systemd.credential.binary:{name}={value}"]


def signed_in_arguments():
    """Adds a user for this start only and signs in, to look at the desktop."""
    return credential(
        "sysusers.extra", 'u test 1000 "Test" /var/home/test /bin/bash\n'
    ) + credential(
        "tmpfiles.extra",
        "C /var/home/test 0700 test test - /etc/skel\n"
        "Z /var/home/test - test test\n"
        "f /etc/sddm.conf.d/test.conf 0644 root root - "
        "[Autologin]\\nUser=test\\nSession=plasma\\n\n",
    )


def guest_check_arguments(dual_boot, update, live):
    here = Path(__file__).parent
    script = (here / "guest_report.sh").read_text()
    if dual_boot:
        entry = (here.parent.parent / "installer" / "boot-entry.sh").read_text()
        script += f"LUKOS_BOOT_ENTRY={shlex.quote(entry)}\n"
        script += (here / "boot_order_report.sh").read_text()
    if update:
        script += "set -o pipefail\n" + (here / "update_report.sh").read_text()
    if live:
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


def start(disk, output, chooser, desktop, update, live):
    snapshot = "off" if chooser or live else "on"
    boot_drive = []
    if chooser:
        boot_drive = [
            "-drive", f"if=none,id=boot,format=raw,readonly=on,file={chooser}",
            "-device", "virtio-blk-pci,drive=boot,bootindex=0",
        ]  # fmt: skip
    if live:
        boot_drive = [
            "-device", "qemu-xhci",
            "-drive", f"if=none,id=boot,format=raw,readonly=on,file={live}",
            "-device", "usb-storage,drive=boot,bootindex=0",
        ]  # fmt: skip
    update_drive = []
    if update:
        update_drive = ["-drive", f"if=virtio,format=raw,readonly=on,file={update}"]
    variables = output / "firmware-variables.fd"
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
            "-drive", f"if=virtio,format=raw,snapshot={snapshot},file={disk}",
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
            *guest_check_arguments(dual_boot=bool(chooser), update=bool(update), live=bool(live)),
            *(signed_in_arguments() if desktop and not live else []),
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


def monitor(output, command):
    with socket.socket(socket.AF_UNIX) as connection:
        connection.connect(str(output / "monitor.sock"))
        connection.sendall(f"{command}\n".encode())
        time.sleep(2)


def wait_for_report(machine, report):
    deadline = time.monotonic() + TIMEOUT_SECONDS
    while time.monotonic() < deadline:
        if machine.poll() is not None:
            return False
        if report.exists() and "finished yes" in report.read_text(errors="replace"):
            return True
        time.sleep(2)
    return False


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
    if arguments.live:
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
    if arguments.dual_boot:
        expected |= {
            "efi-mount": "LUKOS-EFI",
            "mounted": "6 7 8",
            "first-boot": "Windows Boot Manager",
            "last-boot": "LUK OS",
            "luk-entries": "1",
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
        "--dual-boot",
        type=Path,
        metavar="CHOOSER",
        help="start from this disk, keep changes and check the boot order",
    )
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
    arguments = parser.parse_args()
    arguments.desktop = arguments.desktop or bool(arguments.live)

    output = arguments.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    report = output / "report.txt"

    machine = start(
        arguments.disk,
        output,
        arguments.dual_boot,
        arguments.desktop,
        arguments.update,
        arguments.live,
    )
    try:
        if wait_for_report(machine, report):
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
