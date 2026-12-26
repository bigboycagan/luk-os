"""Runs the identity steps on a copy of the files they change."""

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

STEPS = Path(__file__).parent.parent / "system" / "steps"

# Fields as written by Bazzite's build_files/image-info.sh.
OS_RELEASE = """\
NAME="Bazzite"
VERSION="45.20261221.0 (Kinoite)"
RELEASE_TYPE=stable
ID=bazzite
ID_LIKE="fedora"
VERSION_ID=45
VERSION_CODENAME="Kinoite"
PRETTY_NAME="Bazzite"
LOGO=bazzite-logo
CPE_NAME="cpe:/o:universal-blue:bazzite:45"
DEFAULT_HOSTNAME="bazzite"
HOME_URL="https://bazzite.gg"
DOCUMENTATION_URL="https://docs.bazzite.gg"
SUPPORT_URL="https://discord.bazzite.gg"
SUPPORT_END=2027-12-01
VARIANT="Kinoite"
VARIANT_ID=bazzite-nvidia-open
OSTREE_VERSION='45.20261221.0'
BOOTLOADER_NAME="Bazzite 45"
"""

IMAGE_INFO = {
    "image-name": "bazzite-nvidia-open",
    "image-vendor": "ublue-os",
    "image-ref": "ostree-image-signed:docker://ghcr.io/ublue-os/bazzite-nvidia-open",
    "image-tag": "stable",
    "image-branch": "stable",
    "base-image-name": "kinoite",
    "fedora-version": "45",
    "version": "45.20261221.0",
    "version-pretty": "45",
}


class IdentityTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.os_release = self.root / "usr/lib/os-release"
        self.image_info = self.root / "usr/share/ublue-os/image-info.json"
        self.switcher = self.root / "usr/bin/bazzite-rollback-helper"
        self.shortcut = self.root / "usr/bin/bruh"
        for path in (self.os_release, self.image_info, self.switcher, self.shortcut):
            path.parent.mkdir(parents=True, exist_ok=True)
        self.os_release.write_text(OS_RELEASE)
        self.image_info.write_text(json.dumps(IMAGE_INFO))
        self.switcher.touch()
        self.shortcut.touch()

    def run_step(self, name):
        env = os.environ | {
            "ROOT": str(self.root),
            "LUKOS_VERSION": "0.1.0-test",
            "IMAGE_VENDOR": "bigboycagan",
        }
        subprocess.run([STEPS / name], env=env, check=True)

    def shell_value(self, key):
        """Reads a field the way programs on the system do, by sourcing it."""
        script = f'. "{self.os_release}"; printf %s "${{{key}-unset}}"'
        return subprocess.run(
            ["sh", "-c", script], env={}, capture_output=True, text=True, check=True
        ).stdout

    def test_os_release(self):
        self.run_step("10-identity.sh")
        self.assertEqual(self.shell_value("NAME"), "LUK OS")
        self.assertEqual(self.shell_value("PRETTY_NAME"), "LUK OS 0.1.0-test")
        self.assertEqual(self.shell_value("ID"), "luk-os")
        self.assertEqual(self.shell_value("VERSION_ID"), "45")
        self.assertEqual(self.shell_value("SUPPORT_END"), "2027-12-01")
        self.assertEqual(self.shell_value("LOGO"), "luk-os-logo")

    def test_no_field_is_written_twice(self):
        self.run_step("10-identity.sh")
        keys = [line.split("=")[0] for line in self.os_release.read_text().splitlines()]
        self.assertEqual(len(keys), len(set(keys)))

    def test_running_twice_changes_nothing(self):
        self.run_step("10-identity.sh")
        first = self.os_release.read_text()
        self.run_step("10-identity.sh")
        self.assertEqual(self.os_release.read_text(), first)

    def test_image_info(self):
        self.run_step("10-identity.sh")
        info = json.loads(self.image_info.read_text())
        self.assertIn("nvidia", info["image-name"])
        self.assertNotIn("deck", info["image-name"])
        self.assertEqual(
            info["image-ref"],
            "ostree-image-signed:docker://ghcr.io/bigboycagan/luk-os-nvidia",
        )
        for kept in ("base-image-name", "fedora-version", "image-branch"):
            self.assertEqual(info[kept], IMAGE_INFO[kept])

    def test_switcher_is_removed(self):
        self.run_step("20-remove-bazzite-switcher.sh")
        self.assertFalse(self.switcher.exists())
        self.assertFalse(self.shortcut.exists())


if __name__ == "__main__":
    unittest.main()
