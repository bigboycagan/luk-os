"""Builds the program that the start menu runs for Windows, and gives it a
directory of made-up firmware variables."""

import struct
import subprocess
import tempfile
import unittest
from pathlib import Path

SOURCE = Path(__file__).parent.parent / "applications/start-windows/start-windows.c"
GLOBAL = "8be4df61-93ca-11d2-aa0d-00e098032b8c"
ATTRIBUTES = struct.pack("<I", 7)


def entry(name):
    path = b"\x7f\xff\x04\x00"
    return struct.pack("<IH", 1, len(path)) + f"{name}\0".encode("utf-16le") + path


class StartWindows(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        directory = tempfile.TemporaryDirectory()
        cls.addClassCleanup(directory.cleanup)
        cls.program = Path(directory.name) / "start-windows"
        warnings = ["-Wall", "-Wextra", "-Werror"]
        subprocess.run(
            ["gcc", "-std=gnu11", "-O2", *warnings, "-o", cls.program, SOURCE], check=True
        )

    def next_start(self, order, entries):
        """Returns the number that the firmware is asked to start, or None."""
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            variables = {f"Boot{number:04X}": entry(name) for number, name in entries.items()}
            variables["BootOrder"] = struct.pack(f"<{len(order)}H", *order)
            for name, value in variables.items():
                (folder / f"{name}-{GLOBAL}").write_bytes(ATTRIBUTES + value)
            result = subprocess.run([self.program, folder], capture_output=True, check=False)
            chosen = folder / f"BootNext-{GLOBAL}"
            self.assertEqual(result.returncode == 0, chosen.exists())
            if not chosen.exists():
                return None
            attributes, number = struct.unpack("<IH", chosen.read_bytes())
            self.assertEqual(attributes, 7)
            return number

    def test_finds_windows(self):
        entries = {0x0001: "LUK OS", 0x200A: "Windows Boot Manager", 3: "USB"}
        self.assertEqual(self.next_start([1, 3, 0x200A], entries), 0x200A)

    def test_takes_the_first_windows(self):
        entries = {1: "LUK OS", 2: "Windows Boot Manager", 3: "Windows Boot Manager"}
        self.assertEqual(self.next_start([1, 3, 2], entries), 3)

    def test_changes_nothing_without_windows(self):
        entries = {1: "LUK OS", 2: "Windows Boot Manager 2", 3: "Windows"}
        self.assertIsNone(self.next_start([1, 2, 3, 4], entries))


if __name__ == "__main__":
    unittest.main()
