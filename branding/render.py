#!/usr/bin/env python3
"""Draws the wallpaper and boot images from the design tokens.

Run after changing the logo or the colours, and commit the result. Needs numpy
and Pillow, which are not needed to build the OS image.
"""

import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).parent
SHARE = HERE / "files" / "usr" / "share"
COLOR = json.loads((HERE / "tokens.json").read_text())["color"]

# The logo on a 64-unit square: an L whose corner is cut at 45 degrees.
STEM = [(16, 8), (28, 8), (28, 41.2), (16, 53.2)]
BASE = [(30.8, 44), (50, 44), (50, 56), (18.8, 56)]


def rgb(name):
    return tuple(int(COLOR[name][i : i + 2], 16) for i in (1, 3, 5))


def logo_svg(stem, base):
    def polygon(points, fill):
        joined = " ".join(f"{x},{y}" for x, y in points)
        return f'  <polygon fill="{fill}" points="{joined}"/>\n'

    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">\n'
        + polygon(STEM, stem)
        + polygon(BASE, base)
        + "</svg>\n"
    )


def logo_image(size):
    scale = 8
    image = Image.new("RGBA", (size * scale, size * scale))
    draw = ImageDraw.Draw(image)
    unit = size * scale / 64
    for points, name in ((STEM, "text"), (BASE, "accent")):
        draw.polygon([(x * unit, y * unit) for x, y in points], fill=rgb(name))
    return image.resize((size, size), Image.LANCZOS)


def wallpaper(width, height):
    """The logo's cut, seen from very close: light along one 45-degree edge."""
    y, x = np.mgrid[0:height, 0:width].astype(np.float32)
    x, y = x / height, y / height
    # Distance across the cut and position along it.
    across = ((x - 1.02) + (y - 0.5)) / math.sqrt(2)
    along = ((x - 1.02) - (y - 0.5)) / math.sqrt(2)

    background = np.array(rgb("background"), np.float32) / 255
    surface = np.array(rgb("surfaceRaised"), np.float32) / 255
    accent = np.array(rgb("accent"), np.float32) / 255

    fade = np.exp(-(((along - 0.18) / 0.42) ** 2))
    face = np.where(across > 0, np.exp(-across / 0.34), 0) * (0.25 + 0.75 * fade)
    edge = np.exp(-((across / 0.0011) ** 2)) * fade
    glow = np.where(across > 0, np.exp(-across / 0.05), 0) * fade

    picture = background + (surface - background) * face[..., None] * 1.15
    picture = picture + accent * (0.62 * edge + 0.075 * glow)[..., None]
    # Noise below one colour step hides banding in the dark areas.
    noise = np.random.default_rng(7).uniform(-0.6, 0.6, (height, width, 1)) / 255
    return Image.fromarray(
        (np.clip(picture + noise, 0, 1) * 255).round().astype(np.uint8)
    )


def boot_images(directory):
    logo_image(112).save(directory / "watermark.png")
    # A short arc turning once per second at 30 frames.
    size, scale = 28, 8
    for frame in range(30):
        image = Image.new("RGBA", (size * scale, size * scale))
        start = frame * 12 - 90
        ImageDraw.Draw(image).arc(
            (scale * 2, scale * 2, (size - 2) * scale, (size - 2) * scale),
            start, start + 90, fill=(*rgb("textSecondary"), 255), width=2 * scale,
        )  # fmt: skip
        image.resize((size, size), Image.LANCZOS).save(
            directory / f"throbber-{frame + 1:04}.png"
        )


def main():
    icon = SHARE / "icons/hicolor/scalable/apps/luk-os-logo.svg"
    icon.write_text(logo_svg(COLOR["text"], COLOR["accent"]))
    images = SHARE / "wallpapers/LukOS/contents/images"
    wallpaper(3840, 2400).save(images / "3840x2400.jpg", quality=99, subsampling=0)
    boot_images(SHARE / "plymouth/themes/lukos")


if __name__ == "__main__":
    main()
