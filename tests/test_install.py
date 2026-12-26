"""Checks what the installer accepts from its window. Nothing is run as root."""

import json
import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).parent.parent / "installer"))
import install  # noqa: E402

GOOD = {
    "disk": "/dev/test",
    "user": "cagan",
    "name": "Çağan Y",
    "password": "password",
    "hostname": "luk-os",
    "language": "tr_TR.UTF-8",
    "keyboard": "tr",
    "timezone": "Europe/Istanbul",
    "passphrase": "",
}
DISKS = [
    {"path": "/dev/test", "usable": True},
    {"path": "/dev/full", "usable": False},
]


class Choices(unittest.TestCase):
    def setUp(self):
        patch = mock.patch.object(install, "list_disks", return_value=DISKS)
        patch.start()
        self.addCleanup(patch.stop)

    def refuses(self, **changes):
        with self.subTest(**changes), self.assertRaises(install.Failed) as caught:
            install.check_choices(GOOD | changes)
        self.assertEqual(caught.exception.code, "choices")

    def test_accepts_good_choices(self):
        install.check_choices(GOOD)
        install.check_choices(GOOD | {"passphrase": "a few words"})

    def test_refuses_what_could_reach_other_system_files(self):
        self.refuses(user="root:x")
        self.refuses(user="-u")
        self.refuses(user="Cagan")
        self.refuses(name="a:b")
        self.refuses(name="a\nroot::0:0")
        self.refuses(password="password\nroot:x")
        self.refuses(hostname="a b")
        self.refuses(timezone="../../etc/shadow")
        self.refuses(timezone="/etc/shadow")
        self.refuses(language="tr_TR.UTF-8 x")
        self.refuses(keyboard="xx")

    def test_refuses_short_passwords(self):
        self.refuses(password="short")
        self.refuses(passphrase="short")

    def test_refuses_other_disks(self):
        self.refuses(disk="/dev/full")
        self.refuses(disk="/dev/other")

    def test_refuses_other_fields(self):
        self.refuses(extra="x")
        with self.assertRaises(install.Failed):
            install.check_choices({"disk": "/dev/test"})
        with self.assertRaises(install.Failed):
            install.check_choices(GOOD | {"user": 1})


class Disks(unittest.TestCase):
    def test_leaves_out_the_stick_and_what_is_not_a_disk(self):
        devices = [
            {"path": "/dev/sda", "type": "disk", "size": 8, "model": "Stick", "ro": False},
            {"path": "/dev/sr0", "type": "rom", "size": 8, "model": "DVD", "ro": False},
            {"path": "/dev/zram0", "type": "disk", "size": 8, "model": None, "ro": False},
            {"path": "/dev/vda", "type": "disk", "size": 8, "model": None, "ro": False},
        ]

        def run(*command, **_):
            if "--json" in command:
                return json.dumps({"blockdevices": devices})
            return "LUK-OS\n" if command[-1] == "/dev/sda" else "\n"

        refused = install.partition.Refused("no table")
        with mock.patch.object(install, "run", run), mock.patch.object(
            install.partition, "read_table", side_effect=refused
        ):
            found = install.list_disks()
        self.assertEqual([disk["path"] for disk in found], ["/dev/vda"])
        self.assertFalse(found[0]["usable"])


class Password(unittest.TestCase):
    def test_changes_only_this_user(self):
        change = lambda line: install.set_password(line, "cagan", "$6$salt$hash")
        self.assertEqual(change("cagan:!:20000:0:99999:7:::\n"), "cagan:$6$salt$hash:20000:0:99999:7:::\n")
        for other in ("root:!locked::0:99999:7:::\n", "cagan2:!:1::::::\n"):
            self.assertEqual(change(other), other)


if __name__ == "__main__":
    unittest.main()
