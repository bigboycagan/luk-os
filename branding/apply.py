#!/usr/bin/env python3
"""Copies branding/files into the system and fills in the design tokens.

Usage: apply.py TARGET

@color.accent@ becomes the value itself, and @rgb.accent@ the same colour as
"154,215,245", the notation KDE uses. @hex.accent@ is "9AD7F5".
"""

import json
import re
import shutil
import sys
from pathlib import Path

import desktop_theme

HERE = Path(__file__).parent
TOKENS = json.loads((HERE / "tokens.json").read_text())
BINARY = {".png", ".jpg"}


def lookup(match):
    group, *keys = match[1].split(".")
    if group == "hex":
        return TOKENS["color"][keys[0]].removeprefix("#")
    if group == "rgb":
        value = TOKENS["color"][keys[0]]
        return ",".join(str(int(value[i : i + 2], 16)) for i in (1, 3, 5))
    value = TOKENS[group]
    for key in keys:
        value = value[key]
    return str(value)


def fill(text):
    return re.sub(r"@([a-z]+(?:\.[A-Za-z]+)+)@", lookup, text)


def main():
    target = Path(sys.argv[1])
    for source in sorted((HERE / "files").rglob("*")):
        if source.is_dir():
            continue
        destination = target / source.relative_to(HERE / "files")
        destination.parent.mkdir(parents=True, exist_ok=True)
        if source.suffix in BINARY:
            shutil.copyfile(source, destination)
        else:
            destination.write_text(fill(source.read_text()))
        destination.chmod(0o644)
    desktop_theme.draw(target)


if __name__ == "__main__":
    main()
