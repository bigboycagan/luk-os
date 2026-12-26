#!/usr/bin/env python3
"""Adds the LUK OS partitions to the free space of a disk that has Windows.

Usage: partition.py DISK [--write]

Without --write it only prints the plan. It never shrinks, moves, formats or
deletes an existing partition, and stops if the disk is not laid out as expected.
"""

import argparse
import json
import subprocess
import sys

MIB = 1024**2
GIB = 1024**3
ALIGNMENT = MIB
MINIMUM_FREE = 64 * GIB

# LUK OS gets its own EFI partition. See documentation/dual-boot.md.
LAYOUT = (
    ("LUKOS-EFI", "C12A7328-F81F-11D2-BA4B-00A0C93EC93B", 1 * GIB),
    ("LUKOS-BOOT", "BC13C2FF-59E6-4262-A352-B275FD6F7172", 2 * GIB),
    ("LUKOS-ROOT", "4F68BCE3-E8CD-4DB1-96E7-FBCAF984B709", None),
)


class Refused(Exception):
    """The disk is not in a state that can be changed safely."""


def read_table(disk):
    result = subprocess.run(
        ["sfdisk", "--json", disk], capture_output=True, text=True, check=False
    )
    if result.returncode != 0:
        raise Refused(f"cannot read a partition table: {result.stderr.strip()}")
    table = json.loads(result.stdout)["partitiontable"]
    if table["label"] != "gpt":
        raise Refused(f"the partition table is {table['label']}, not GPT")
    if table["unit"] != "sectors":
        raise Refused(f"unknown unit {table['unit']}")
    table.setdefault("partitions", [])
    return table


def largest_free_region(table):
    """Returns the first and last byte offset (exclusive), aligned to 1 MiB."""
    sector = table["sectorsize"]
    regions = []
    position = table["firstlba"]
    for partition in sorted(table["partitions"], key=lambda p: p["start"]):
        regions.append((position, partition["start"]))
        position = max(position, partition["start"] + partition["size"])
    regions.append((position, table["lastlba"] + 1))

    aligned = [
        (
            -(-start * sector // ALIGNMENT) * ALIGNMENT,
            end * sector // ALIGNMENT * ALIGNMENT,
        )
        for start, end in regions
    ]
    return max(aligned, key=lambda region: region[1] - region[0])


def make_plan(table):
    names = {partition.get("name") for partition in table["partitions"]}
    if names & {name for name, _, _ in LAYOUT}:
        raise Refused("LUK OS partitions already exist on this disk")

    start, end = largest_free_region(table)
    if end - start < MINIMUM_FREE:
        raise Refused(
            f"the largest free space is {max(end - start, 0) / GIB:.1f} GiB; "
            f"{MINIMUM_FREE // GIB} GiB is needed. Make room with Windows Disk Management"
        )

    plan = []
    for name, kind, size in LAYOUT:
        size = size or end - start
        plan.append({"name": name, "type": kind, "start": start, "size": size})
        start += size
    return plan


def write_plan(disk, before, plan):
    sector = before["sectorsize"]
    script = "".join(
        f"start={p['start'] // sector}, size={p['size'] // sector}, "
        f'type={p["type"]}, name="{p["name"]}"\n'
        for p in plan
    )
    # sfdisk refuses a disk that is in use. That check must stay on.
    subprocess.run(
        ["sfdisk", "--append", "--wipe=never", "--wipe-partitions=never", disk],
        input=script,
        text=True,
        stdout=subprocess.DEVNULL,
        check=True,
    )

    after = read_table(disk)
    if after["id"] != before["id"]:
        raise RuntimeError("the disk identifier changed")
    for partition in before["partitions"]:
        if partition not in after["partitions"]:
            raise RuntimeError(f"existing partition changed: {partition}")
    if len(after["partitions"]) != len(before["partitions"]) + len(plan):
        raise RuntimeError("unexpected number of partitions")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("disk")
    parser.add_argument("--write", action="store_true", help="change the disk")
    arguments = parser.parse_args()

    try:
        table = read_table(arguments.disk)
        plan = make_plan(table)
    except Refused as reason:
        sys.exit(f"Nothing was changed: {reason}.")

    for partition in table["partitions"]:
        size = partition["size"] * table["sectorsize"] / GIB
        print(f"keep    {size:8.1f} GiB  {partition.get('name', '')}")
    for partition in plan:
        print(f"create  {partition['size'] / GIB:8.1f} GiB  {partition['name']}")

    if arguments.write:
        write_plan(arguments.disk, table, plan)
        print("Partitions created. Existing partitions are unchanged.")


if __name__ == "__main__":
    main()
