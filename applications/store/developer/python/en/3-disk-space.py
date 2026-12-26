# A program that tells you about your computer. Small programs like this one
# are very useful when you look after systems.
import platform
import shutil
from pathlib import Path


def gigabytes(count):
    return count / 1000**3


disk = shutil.disk_usage(Path.home())
print("Name of the computer:", platform.node())
print("Kernel:", platform.release())
print(f"Free space: {gigabytes(disk.free):.0f} GB of {gigabytes(disk.total):.0f} GB")

if disk.free < disk.total / 10:
    print("Careful: less than a tenth of the disk is free.")

# Try this: write Path("/boot") instead of Path.home() to look at another partition.
