#!/usr/bin/env python3
"""Installs LUK OS into the free space of a disk, next to what is already there.

Usage: install.py --list          shows the disks and what could be done with them
       install.py < choices.json  installs; see check_choices for the fields
       install.py --secure-boot   asks the firmware again to accept the key

Runs as root on the USB system. It adds three partitions and writes only to
those. The system comes from the internet and has to be signed. Progress and
errors are written as one JSON object per line.
"""

import json
import re
import secrets
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

import partition

IMAGE = "ghcr.io/bigboycagan/luk-os-nvidia:stable"
SECURE_BOOT_KEY = "/etc/pki/akmods/certs/akmods-ublue.der"
KEYBOARDS = {"tr", "tr-f", "us", "gb", "de"}
LANGUAGES = {"tr_TR.UTF-8", "en_US.UTF-8"}
HERE = Path(__file__).resolve().parent


class Failed(Exception):
    """Has a short code for the window, and details for a bug report."""

    def __init__(self, code, details=""):
        super().__init__(f"{code}: {details}")
        self.code = code
        self.details = details


def report(**values):
    print(json.dumps(values), flush=True)


def run(*command, secret=None):
    result = subprocess.run(
        [str(part) for part in command],
        input=secret,
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode != 0:
        raise Failed("command", f"{command[0]}: {result.stderr.strip()[-2000:]}")
    return result.stdout.strip()


def set_password(line, user, password):
    """Changes the line of this user in /etc/shadow and returns the others as they are."""
    name, _, rest = line.partition(":")
    if name != user:
        return line
    _, separator, rest = rest.partition(":")
    return f"{name}:{password}{separator}{rest}"


def list_disks():
    listing = run(
        "lsblk", "--json", "--bytes", "--nodeps", "--output", "PATH,TYPE,SIZE,MODEL,RO"
    )
    disks = []
    for device in json.loads(listing)["blockdevices"]:
        if device["type"] != "disk" or device["ro"] or not device["size"]:
            continue
        path = device["path"]
        if path.startswith("/dev/zram") or holds_live_system(path):
            continue
        disk = {"path": path, "model": device["model"] or path, "size": device["size"]}
        try:
            table = partition.read_table(path)
            disk["windows"] = has_windows(table)
            disk["installed"] = any(
                p.get("name") == partition.LAYOUT[-1][0] for p in table["partitions"]
            )
            start, end = partition.largest_free_region(table)
            disk["free"] = max(end - start, 0)
            partition.make_plan(table)
            disk["usable"] = True
        except partition.Refused as reason:
            disk["usable"] = False
            disk["reason"] = str(reason)
        disks.append(disk)
    return disks


def holds_live_system(path):
    labels = run("lsblk", "--noheadings", "--raw", "--output", "LABEL", path)
    return "LUK-OS" in labels.split()


def has_windows(table):
    reserved = "E3C9E316-0B5C-4DB8-817D-F92DF00215AE"
    return any(p["type"].upper() == reserved for p in table["partitions"])


def check_choices(choices):
    """Everything here ends up in system files, so only known forms are let in."""

    def need(name, valid):
        if not valid:
            raise Failed("choices", name)

    text = ("disk", "user", "name", "password", "hostname", "language")
    text += ("keyboard", "timezone", "passphrase")
    need("fields", set(choices) == set(text))
    need("fields", all(isinstance(value, str) for value in choices.values()))
    need("fields", not any(c in v for v in choices.values() for c in "\n\r\0"))
    need("user", re.fullmatch(r"[a-z][a-z0-9_-]{0,30}", choices["user"]))
    need("name", choices["name"] and not re.search(r"[:,]", choices["name"]))
    need("password", len(choices["password"]) >= 8)
    need("hostname", re.fullmatch(r"[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?", choices["hostname"]))
    need("language", choices["language"] in LANGUAGES)
    need("keyboard", choices["keyboard"] in KEYBOARDS)
    need("timezone", re.fullmatch(r"[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)*", choices["timezone"]))
    need("timezone", Path("/usr/share/zoneinfo", choices["timezone"]).is_file())
    # Empty means no encryption.
    need("passphrase", not choices["passphrase"] or len(choices["passphrase"]) >= 8)
    need("disk", any(d["path"] == choices["disk"] and d["usable"] for d in list_disks()))


def download_size():
    """Also shows, before the disk is touched, that the system can be reached."""
    try:
        image = json.loads(run("skopeo", "inspect", "--no-tags", f"docker://{IMAGE}"))
    except Failed as failure:
        raise Failed("network", failure.details) from failure
    return sum(layer["Size"] for layer in image["LayersData"])


def received_bytes():
    lines = Path("/proc/net/dev").read_text().splitlines()[2:]
    interfaces = (line.split(":") for line in lines)
    return sum(int(v.split()[0]) for name, v in interfaces if name.strip() != "lo")


class Installation:
    def __init__(self, choices):
        self.choices = choices
        self.disk = choices["disk"]
        self.target = Path(tempfile.mkdtemp(prefix="lukos-install.", dir="/run"))
        self.mapping = None
        self.root = None
        self.created = {}

    def partition_disk(self):
        table = partition.read_table(self.disk)
        existing = {p["node"] for p in table["partitions"]}
        plan = partition.make_plan(table)
        try:
            partition.write_plan(self.disk, table, plan)
        finally:
            after = partition.read_table(self.disk)["partitions"]
            self.created = {p["name"]: p for p in after if p["node"] not in existing}
        run("udevadm", "settle")
        if set(self.created) != {name for name, _, _ in partition.LAYOUT}:
            raise Failed("disk", "the new partitions were not found")

    def format_and_mount(self):
        efi, boot, root = (
            self.created[name]["node"] for name in ("LUKOS-EFI", "LUKOS-BOOT", "LUKOS-ROOT")
        )
        run("mkfs.fat", "-F", "32", "-n", "LUKOS-EFI", efi)
        run("mkfs.ext4", "-q", "-F", "-L", "LUKOS-BOOT", boot)

        # systemd would otherwise mount the first EFI partition it finds, which
        # is the Windows one. fstab names the right partition.
        self.kargs = ["systemd.gpt_auto=0"]
        if self.choices["passphrase"]:
            secret = self.choices["passphrase"]
            run("cryptsetup", "luksFormat", "--batch-mode", "--type", "luks2",
                "--key-file", "-", root, secret=secret)  # fmt: skip
            uuid = run("cryptsetup", "luksUUID", root)
            run("cryptsetup", "open", "--key-file", "-", root, f"luks-{uuid}", secret=secret)
            self.mapping = f"luks-{uuid}"
            keyboard = self.choices["keyboard"]
            self.kargs += [f"rd.luks.uuid=luks-{uuid}", "rd.luks.options=discard"]
            self.kargs += [f"vconsole.keymap={keyboard}"]
            root = f"/dev/mapper/{self.mapping}"
        run("mkfs.btrfs", "-q", "-f", "-L", "LUKOS-ROOT", root)

        self.root = root
        run("mount", root, self.target)
        (self.target / "boot").mkdir()
        run("mount", boot, self.target / "boot")
        (self.target / "boot/efi").mkdir()
        run("mount", efi, self.target / "boot/efi")
        self.efi = efi

    def copy_system(self, size):
        command = [
            "bootc", "install", "to-filesystem", "--bootloader", "none",
            "--source-imgref", f"docker://{IMAGE}", "--target-imgref", IMAGE,
            "--enforce-container-sigpolicy", "--skip-fetch-check", "--skip-finalize",
            *(part for karg in self.kargs for part in ("--karg", karg)),
            str(self.target),
        ]  # fmt: skip
        done = threading.Event()

        def show_progress():
            start = received_bytes()
            while not done.wait(1):
                received = min(received_bytes() - start, size)
                report(step="download", received=received, size=size)

        watcher = threading.Thread(target=show_progress, daemon=True)
        watcher.start()
        try:
            run(*command)
        except Failed as failure:
            signature = "signature" in failure.details.lower()
            raise Failed("signature" if signature else "download", failure.details) from failure
        finally:
            done.set()
            watcher.join()

        deployments = list(self.target.glob("ostree/deploy/default/deploy/*.0"))
        if len(deployments) != 1 or not (deployments[0] / "etc").is_dir():
            raise Failed("system", "expected exactly one installed system")
        self.system = deployments[0]

    def install_bootloader(self):
        # bootupd writes to the EFI partition mounted here. With none mounted it
        # takes the first one on the disk and overwrites the Windows boot files,
        # so check directly before calling it.
        mounted = run("findmnt", "-n", "-o", "SOURCE", self.target / "boot/efi")
        if mounted != self.efi:
            raise Failed("system", "the LUK OS EFI partition is not mounted")
        run("bootupctl", "backend", "install", "--component", "EFI", "--src-root", "/",
            "--write-uuid", "--device", self.disk, self.target)  # fmt: skip
        # The fallback loader would add a second entry to the boot menu.
        run("rm", "-r", self.target / "boot/efi/EFI/BOOT")

    def add_windows(self):
        """Makes the start menu ask, on a computer whose firmware knows Windows."""
        if not re.search(r"^Boot[0-9A-F]{4}\*? Windows Boot Manager\b", run("efibootmgr"), re.M):
            return
        folder = self.target / "boot/start-menu"
        shutil.copytree(self.system / "usr/share/lukos/start-menu", folder)
        language = self.choices["language"].partition("_")[0]
        shutil.copyfile(folder / f"icons/more-{language}.png", folder / "icons/more.png")
        greenboot = "usr/lib/bootupd/grub2-static/configs.d/08_greenboot.cfg"
        shutil.copyfile(self.system / greenboot, folder / "greenboot.cfg")
        kernels = list(self.system.glob("usr/lib/modules/*/vmlinuz"))
        if len(kernels) != 1:
            raise Failed("system", "expected exactly one kernel")
        # Copies, so that no update of LUK OS can stop Windows from starting.
        shutil.copyfile(kernels[0], folder / "vmlinuz")
        image = self.system / "usr/lib/lukos/start-windows.img"
        shutil.copyfile(image, folder / "start-windows.img")

    def personalise(self):
        choices, etc = self.choices, self.system / "etc"
        with (etc / "fstab").open("a") as fstab:
            uuid = run("blkid", "-s", "UUID", "-o", "value", self.efi)
            fstab.write(f"UUID={uuid} /boot/efi vfat umask=0077,shortname=winnt 0 2\n")
        if self.mapping:
            uuid = self.mapping.removeprefix("luks-")
            (etc / "crypttab").write_text(f"{self.mapping} UUID={uuid} none discard\n")
            (etc / "crypttab").chmod(0o600)

        layout, _, variant = choices["keyboard"].partition("-")
        (etc / "locale.conf").write_text(f"LANG={choices['language']}\n")
        (etc / "hostname").write_text(f"{choices['hostname']}\n")
        (etc / "vconsole.conf").write_text(
            f"KEYMAP={choices['keyboard']}\nXKBLAYOUT={layout}\nXKBVARIANT={variant}\n"
        )
        (etc / "X11/xorg.conf.d").mkdir(parents=True, exist_ok=True)
        (etc / "X11/xorg.conf.d/00-keyboard.conf").write_text(
            'Section "InputClass"\n    Identifier "system-keyboard"\n'
            '    MatchIsKeyboard "on"\n'
            f'    Option "XkbLayout" "{layout}"\n    Option "XkbVariant" "{variant}"\n'
            "EndSection\n"
        )
        localtime = etc / "localtime"
        localtime.unlink(missing_ok=True)
        localtime.symlink_to(f"../usr/share/zoneinfo/{choices['timezone']}")
        self.add_user()

    def add_user(self):
        choices = self.choices
        run("mount", "--bind", self.target / "ostree/deploy/default/var", self.system / "var")
        (self.system / "var/home").mkdir(exist_ok=True)
        run("chroot", self.system, "useradd", "--create-home", "--groups", "wheel",
            "--comment", choices["name"], choices["user"])  # fmt: skip
        password = run("openssl", "passwd", "-6", "-stdin", secret=choices["password"])
        # SELinux does not let chpasswd work on another system's files.
        shadow = self.system / "etc/shadow"
        lines = shadow.read_text().splitlines(keepends=True)
        shadow.write_text("".join(set_password(line, choices["user"], password) for line in lines))
        contexts = self.system / "etc/selinux/targeted/contexts/files/file_contexts"
        run("setfiles", "-F", "-r", self.system, contexts,
            self.system / "etc", self.system / "var/home")  # fmt: skip
        run("umount", self.system / "var")

    def close(self):
        """Lets go of the disk. Errors matter: they mean data was not written."""
        run("sync")
        # bootc can leave a second mount of the new system behind, so this looks for
        # the device and not only for the place where it was mounted.
        mounted = ["findmnt", "--source", self.root or "none"]
        if subprocess.run(mounted, stdout=subprocess.DEVNULL, check=False).returncode == 0:
            run("umount", "--all-targets", "--recursive", self.root)
        if self.mapping:
            run("cryptsetup", "close", self.mapping)
            self.mapping = None

    def undo(self):
        """Removes the partitions made by this run, and no others."""
        self.close()
        for part in partition.read_table(self.disk)["partitions"]:
            if part in self.created.values():
                number = re.search(r"\d+$", part["node"]).group()
                run("sfdisk", "--quiet", "--delete", self.disk, number)


def prepare_secure_boot():
    """Returns the code to type at the next start, or nothing if none is needed.

    Secure Boot accepts the installed kernel only after its key is confirmed on
    the blue screen that the firmware shows. Secure Boot itself stays on.
    """
    state = subprocess.run(["mokutil", "--sb-state"], capture_output=True, text=True, check=False)
    if "SecureBoot enabled" not in state.stdout:
        return ""
    if "is already enrolled" in subprocess.run(
        ["mokutil", "--test-key", SECURE_BOOT_KEY], capture_output=True, text=True, check=False
    ).stdout:
        return ""
    # Digits are in the same place on every keyboard layout.
    code = "".join(secrets.choice("123456789") for _ in range(8))
    with tempfile.NamedTemporaryFile("w", dir="/run") as hashed:
        hashed.write(run("mokutil", f"--generate-hash={code}"))
        hashed.flush()
        run("mokutil", "--import", SECURE_BOOT_KEY, "--hash-file", hashed.name)
    # Without this the blue screen goes away after ten seconds.
    run("mokutil", "--timeout", "-1")
    return code


def install(choices):
    check_choices(choices)
    report(step="check")
    size = download_size()
    installation = Installation(choices)
    try:
        report(step="disk")
        installation.partition_disk()
        installation.format_and_mount()
        installation.copy_system(size)
        report(step="settings")
        installation.install_bootloader()
        installation.add_windows()
        installation.personalise()
        installation.close()
    except BaseException as reason:
        report(step="undo")
        try:
            installation.undo()
        except Exception as failure:
            raise Failed("undo", f"{failure}\nafter: {reason}") from failure
        raise
    # From here on the installed system is complete, so nothing is undone.
    report(step="boot")
    try:
        run(HERE / "boot-entry.sh", choices["disk"])
    except Failed as failure:
        raise Failed("boot-entry", failure.details) from failure
    try:
        code = prepare_secure_boot()
    except Failed as failure:
        raise Failed("secure-boot", failure.details) from failure
    report(step="done", secureBootCode=code)


def main():
    # A closed window or Ctrl+C still has to undo what was started.
    def stop(*_):
        raise Failed("stopped")

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGHUP, stop)
    try:
        if sys.argv[1:] == ["--list"]:
            report(disks=list_disks())
        elif sys.argv[1:] == ["--secure-boot"]:
            report(step="done", secureBootCode=prepare_secure_boot())
        elif not sys.argv[1:]:
            install(json.load(sys.stdin))
        else:
            sys.exit(__doc__)
    except (Failed, partition.Refused, RuntimeError, OSError, ValueError) as failure:
        code = failure.code if isinstance(failure, Failed) else "system"
        details = failure.details if isinstance(failure, Failed) else str(failure)
        report(error=code, details=details)
        sys.exit(1)


if __name__ == "__main__":
    main()
