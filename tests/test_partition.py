"""Runs the partitioning tool on disk files laid out like the target laptop."""

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

TOOL = Path(__file__).parent.parent / "installer" / "partition.py"
MIB = 1024**2
GIB = 1024**3
DISK_SIZE = 954 * GIB

EFI = "C12A7328-F81F-11D2-BA4B-00A0C93EC93B"
RESERVED = "E3C9E316-0B5C-4DB8-817D-F92DF00215AE"
DATA = "EBD0A0A2-B9E5-4433-87C0-68B6B72699C7"
RECOVERY = "DE94BBA4-06D1-4D40-A16A-BFD50179D6AC"


def windows_layout(data_size):
    """The laptop's layout, with D: shrunk to data_size."""
    return [
        (100 * MIB, EFI),
        (16 * MIB, RESERVED),
        (339 * GIB, DATA),
        (974 * MIB, RECOVERY),
        (1119 * MIB, RECOVERY),
        (data_size, DATA),
    ]


def data_outside_tables(path):
    """Every written byte range between the two GPT copies, with its content."""
    found = []
    with open(path, "rb") as disk:
        position, end = MIB, DISK_SIZE - MIB
        while position < end:
            try:
                start = os.lseek(disk.fileno(), position, os.SEEK_DATA)
            except OSError:  # no more data
                break
            position = min(os.lseek(disk.fileno(), start, os.SEEK_HOLE), end)
            if start < end:
                found.append((start, os.pread(disk.fileno(), position - start, start)))
    return found


class PartitionTest(unittest.TestCase):
    def make_disk(self, layout, label="gpt"):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        disk = Path(directory.name) / "disk"
        with open(disk, "wb") as file:
            file.truncate(DISK_SIZE)
        script = f"label: {label}\n" + "".join(
            f"size={size // 512}, type={kind}\n" for size, kind in layout
        )
        subprocess.run(
            ["sfdisk", disk], input=script, text=True, check=True, capture_output=True
        )
        # Marks at the start, middle and end of every partition.
        with open(disk, "r+b") as file:
            for part in self.table(disk).get("partitions", []):
                start, size = part["start"] * 512, part["size"] * 512
                for offset in (0, size // 2, size - 4096):
                    file.seek(start + offset)
                    file.write(os.urandom(4096))
        return disk

    @staticmethod
    def table(disk):
        output = subprocess.run(
            ["sfdisk", "--json", disk], capture_output=True, check=True
        ).stdout
        return json.loads(output)["partitiontable"]

    @staticmethod
    def run_tool(disk, *arguments):
        return subprocess.run([TOOL, disk, *arguments], capture_output=True, text=True)

    def assert_refuses(self, disk, message):
        before = self.table(disk), data_outside_tables(disk)
        result = self.run_tool(disk, "--write")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(message, result.stderr)
        self.assertEqual((self.table(disk), data_outside_tables(disk)), before)

    def test_windows_is_untouched(self):
        disk = self.make_disk(windows_layout(data_size=400 * GIB))
        table, data = self.table(disk), data_outside_tables(disk)
        self.assertEqual(sum(len(content) for _, content in data), 6 * 3 * 4096)

        result = self.run_tool(disk, "--write")
        self.assertEqual(result.returncode, 0, result.stderr)

        after = self.table(disk)
        self.assertEqual(after["partitions"][:6], table["partitions"])
        self.assertEqual(data_outside_tables(disk), data)
        new = after["partitions"][6:]
        self.assertEqual(
            [p["name"] for p in new], ["LUKOS-EFI", "LUKOS-BOOT", "LUKOS-ROOT"]
        )
        ends = [p["start"] + p["size"] for p in after["partitions"]]
        for end, following in zip(ends, after["partitions"][1:]):
            self.assertLessEqual(end, following["start"])
        self.assertLessEqual(ends[-1], after["lastlba"] + 1)
        subprocess.run(["sfdisk", "--verify", disk], check=True, capture_output=True)

    def test_uses_a_gap_between_partitions(self):
        layout = windows_layout(data_size=400 * GIB)
        disk = self.make_disk(layout)
        subprocess.run(
            ["sfdisk", "--delete", disk, "3"], check=True, capture_output=True
        )
        # 339 GiB are now free in the middle, more than at the end.
        self.assertEqual(self.run_tool(disk, "--write").returncode, 0)
        parts = {p.get("name"): p for p in self.table(disk)["partitions"]}
        self.assertLess(parts["LUKOS-ROOT"]["start"] * 512, 400 * GIB)

    def test_only_prints_without_write(self):
        disk = self.make_disk(windows_layout(data_size=400 * GIB))
        before = self.table(disk)
        result = self.run_tool(disk)
        self.assertIn("LUKOS-ROOT", result.stdout)
        self.assertEqual(self.table(disk), before)

    def test_refuses_a_full_disk(self):
        # The laptop as it is today: no unallocated space.
        disk = self.make_disk(windows_layout(data_size=612 * GIB))
        self.assert_refuses(disk, "64 GiB is needed")

    def test_refuses_a_second_run(self):
        disk = self.make_disk(windows_layout(data_size=400 * GIB))
        self.assertEqual(self.run_tool(disk, "--write").returncode, 0)
        self.assert_refuses(disk, "already exist")

    def test_refuses_an_mbr_disk(self):
        disk = self.make_disk([(100 * GIB, "7")], label="dos")
        self.assert_refuses(disk, "not GPT")


if __name__ == "__main__":
    unittest.main()
