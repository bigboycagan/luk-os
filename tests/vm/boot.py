#!/usr/bin/env python3
"""Boots a LUK OS disk in QEMU, checks the running system, takes a screenshot.

The check script is handed to systemd as a credential through SMBIOS, so the
tested disk is exactly what a user would install. Changes to the disk are
discarded unless --keep-changes is given.
"""

import argparse
import base64
import os
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

FIRMWARE = Path("/usr/share/OVMF")
TIMEOUT_SECONDS = 600
# Time for the login screen to draw after its service has started.
SETTLE_SECONDS = 20
# These describe the NVIDIA GPU to containers, and the test machine has none.
FAIL_WITHOUT_NVIDIA_GPU = {"nvidia-cdi-refresh.path", "nvidia-cdi-refresh.service"}


def credential(name, text):
    value = base64.b64encode(text.encode()).decode()
    return ["-smbios", f"type=11,value=io.systemd.credential.binary:{name}={value}"]


def guest_check_arguments():
    script = (Path(__file__).parent / "guest_report.sh").read_bytes()
    encoded = base64.b64encode(script).decode()
    unit = (
        "[Unit]\nAfter=graphical.target\n"
        "[Service]\nType=exec\n"
        "StandardOutput=file:/dev/virtio-ports/lukos.report\n"
        f'ExecStart=/usr/bin/bash -c "echo {encoded} | base64 -d | bash"\n'
    )
    return credential("systemd.extra-unit.lukos-check.service", unit) + credential(
        "systemd.unit-dropin.graphical.target", "[Unit]\nWants=lukos-check.service\n"
    )


def start(disk, output, keep_changes, boot_from):
    snapshot = "off" if keep_changes else "on"
    boot_drive = []
    if boot_from:
        boot_drive = [
            "-drive", f"if=none,id=boot,format=raw,readonly=on,file={boot_from}",
            "-device", "virtio-blk-pci,drive=boot,bootindex=0",
        ]  # fmt: skip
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
            "-nic", "user,model=virtio-net-pci",
            "-device", "virtio-vga,xres=1920,yres=1200",
            "-display", "none",
            "-serial", f"file:{output}/console.log",
            "-device", "virtio-serial",
            "-chardev", f"file,id=report,path={output}/report.txt",
            "-device", "virtserialport,chardev=report,name=lukos.report",
            "-monitor", f"unix:{output}/monitor.sock,server,nowait",
            *guest_check_arguments(),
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


def problems(report):
    lines = [line.partition(" ") for line in report.splitlines()]
    failed = {value for key, _, value in lines if key == "failed"}
    found = [f"unit failed: {unit}" for unit in failed - FAIL_WITHOUT_NVIDIA_GPU]
    values = {key: value for key, _, value in lines}
    expected = {
        "state": "degraded" if failed else "running",
        "selinux": "Enforcing",
        "login": "active",
        "firewall": "LukOS",
        "finished": "yes",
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
    parser.add_argument("--keep-changes", action="store_true")
    parser.add_argument("--boot-from", type=Path, help="disk that starts first")
    arguments = parser.parse_args()

    output = arguments.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    report = output / "report.txt"

    machine = start(
        arguments.disk, output, arguments.keep_changes, arguments.boot_from
    )
    try:
        if wait_for_report(machine, report):
            time.sleep(SETTLE_SECONDS)
        if machine.poll() is None:
            monitor(output, f"screendump {output}/screen.png -f png")
    finally:
        stop(machine, output)

    text = report.read_text(errors="replace") if report.exists() else ""
    print(text or "The machine sent no report. See console.log.")
    found = problems(text)
    for problem in found:
        print(f"FAIL  {problem}")
    sys.exit(1 if found else 0)


if __name__ == "__main__":
    main()
