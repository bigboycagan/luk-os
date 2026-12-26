"""Draws the Plasma theme: the taskbar, popups, tooltips and task buttons.

Plasma cuts each drawing into nine named pieces and stretches the middle ones.
The colours come from the current colour scheme through the ColorScheme classes,
so the theme also follows a scheme that the user picks.
"""

import json
from pathlib import Path

TOKENS = json.loads((Path(__file__).parent / "tokens.json").read_text())
THEME = "usr/share/plasma/desktoptheme/LukOS"

SHADOW = 24
# How dark the shadow is at each step outwards, close to a Gaussian blur.
SHADOW_STOPS = [(0, 0.3), (0.2, 0.19), (0.4, 0.105), (0.6, 0.048), (0.8, 0.014), (1, 0)]

STYLE = """  <defs>
    <style type="text/css" id="current-color-scheme">
      .ColorScheme-Background { color: %(surface)s; stop-color: %(surface)s; }
      .ColorScheme-Text { color: %(text)s; stop-color: %(text)s; }
      .ColorScheme-Highlight { color: %(accent)s; stop-color: %(accent)s; }
      .ColorScheme-NeutralText { color: %(warning)s; stop-color: %(warning)s; }
    </style>
%(gradients)s  </defs>
"""

# Column, row and turn of each corner; the drawing is made for the top left.
CORNERS = {"topleft": 0, "topright": 90, "bottomright": 180, "bottomleft": 270}
SIDES = {"top": 0, "right": 90, "bottom": 180, "left": 270}


def paint(kind, opacity=1.0):
    return f'class="ColorScheme-{kind}" fill="currentColor" fill-opacity="{opacity:g}"'


def frame(prefix, x, y, radius, fill, edge=None):
    """A rounded frame whose pieces are `radius` wide, with its corner at x, y."""
    r = radius
    middle = 3 * r
    whole = 2 * r + middle
    places = {
        "topleft": (0, 0), "topright": (r + middle, 0),
        "bottomright": (r + middle, r + middle), "bottomleft": (0, r + middle),
    }  # fmt: skip
    parts = []
    for name, turn in CORNERS.items():
        px, py = places[name]
        body = f'<path {fill} d="M0,{r} A{r},{r} 0 0 1 {r},0 V{r} Z"/>'
        if edge:
            body += (
                f'<path {edge} d="M0,{r} A{r},{r} 0 0 1 {r},0 V1'
                f' A{r - 1},{r - 1} 0 0 0 1,{r} Z"/>'
            )
        parts.append(
            f'  <g id="{prefix}{name}" transform="translate({x + px},{y + py})'
            f' rotate({turn},{r / 2:g},{r / 2:g})">{body}</g>'
        )
    boxes = {
        "top": (r, 0, middle, r, (r, 0, middle, 1)),
        "right": (r + middle, r, r, middle, (whole - 1, r, 1, middle)),
        "bottom": (r, r + middle, middle, r, (r, whole - 1, middle, 1)),
        "left": (0, r, r, middle, (0, r, 1, middle)),
        "center": (r, r, middle, middle, None),
    }
    for name, (bx, by, width, height, line) in boxes.items():
        body = rect(x + bx, y + by, width, height, fill)
        if edge and line:
            lx, ly, lw, lh = line
            body += rect(x + lx, y + ly, lw, lh, edge)
        parts.append(f'  <g id="{prefix}{name}">{body}</g>')
    return "\n".join(parts) + "\n"


def rect(x, y, width, height, attributes="", name=""):
    name = f'id="{name}" ' if name else ""
    return (
        f'<rect {name}{attributes} x="{x:g}" y="{y:g}"'
        f' width="{width:g}" height="{height:g}"/>'
    )


def margins(prefix, x, y, size):
    return "".join(
        "  " + rect(x + 10 * i, y, size, size, 'fill="#f0f"', f"{prefix}hint-{side}-margin") + "\n"
        for i, side in enumerate(SIDES)
    )


def shadow(x, y, radius):
    """The shadow outside a frame: corners of radius + SHADOW, sides of SHADOW."""
    size = radius + SHADOW
    gradients = []
    inner = radius / size
    stops = "".join(
        f'<stop offset="{inner + (1 - inner) * at:.4f}" stop-color="#000" stop-opacity="{dark}"/>'
        for at, dark in SHADOW_STOPS
    )
    gradients.append(
        f'    <radialGradient id="corner" gradientUnits="userSpaceOnUse"'
        f' cx="{size}" cy="{size}" r="{size}">{stops}</radialGradient>\n'
    )
    stops = "".join(
        f'<stop offset="{at}" stop-color="#000" stop-opacity="{dark}"/>'
        for at, dark in SHADOW_STOPS
    )
    gradients.append(
        f'    <linearGradient id="side" gradientUnits="userSpaceOnUse"'
        f' x1="0" y1="{SHADOW}" x2="0" y2="0">{stops}</linearGradient>\n'
    )
    parts = []
    for i, (name, turn) in enumerate(CORNERS.items()):
        parts.append(
            f'  <g id="shadow-{name}" transform="translate({x + i * (size + 4)},{y})'
            f' rotate({turn},{size / 2:g},{size / 2:g})">'
            f'<path fill="url(#corner)" d="M0,0 H{size} V{SHADOW}'
            f' A{radius},{radius} 0 0 0 {SHADOW},{size} H0 Z"/></g>'
        )
    for i, (name, turn) in enumerate(SIDES.items()):
        parts.append(
            f'  <g id="shadow-{name}" transform="translate({x + i * (SHADOW + 4)},{y + size + 4})'
            f' rotate({turn},{SHADOW / 2:g},{SHADOW / 2:g})">'
            f'<rect fill="url(#side)" width="{SHADOW}" height="{SHADOW}"/></g>'
        )
    parts.append(f'  {rect(x, y + 3 * size, 1, 1, 'fill="none"', "shadow-center")}')
    return "\n".join(parts) + "\n" + margins("shadow-", x, y + 2 * size, SHADOW), "".join(gradients)


def document(width, height, body, gradients=""):
    style = STYLE % {**TOKENS["color"], "gradients": gradients}
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}"'
        f' width="{width}" height="{height}">\n{style}{body}</svg>\n'
    )


def surface(radius, opacity, margin):
    """A floating surface with a thin light edge, a shadow and a blur mask."""
    body = frame("", 0, 0, radius, paint("Background", opacity), paint("Text", 0.1))
    body += frame("mask-", 100, 0, radius, 'fill="#000"')
    body += margins("", 0, 100, margin)
    body += margins("thick-", 0, 130, margin)
    outside, gradients = shadow(200, 0, radius)
    return document(420, 180, body + outside, gradients)


def tasks():
    radius = TOKENS["radius"]["control"]
    states = {
        "normal": (paint("Text", 0), paint("Text", 0.45)),
        "minimized": (paint("Text", 0), paint("Text", 0.2)),
        "hover": (paint("Text", 0.08), None),
        "focus": (paint("Text", 0.13), paint("Highlight")),
        "attention": (paint("NeutralText", 0.22), paint("NeutralText")),
        "progress": (paint("Highlight", 0.22), None),
    }
    size = 5 * radius
    body = ""
    for i, (state, (fill, mark)) in enumerate(states.items()):
        x = i * (size + 10)
        drawn = frame(f"{state}-", x, 0, radius, fill)
        if mark:
            # The line under an open application, as long as the straight edge.
            line = rect(x + radius, size - 2, 3 * radius, 2, mark)
            piece = f'<g id="{state}-bottom">'
            drawn = drawn.replace(piece, piece + line)
        body += drawn + margins(f"{state}-", x, size + 10, 4)
    return document(len(states) * (size + 10), size + 30, body)


def draw(target):
    folder = Path(target) / THEME
    radius = TOKENS["radius"]
    material = TOKENS["material"]
    kinds = {
        "widgets/panel-background": (radius["panel"], material["panel"]["opacity"], 4),
        "dialogs/background": (radius["panel"], material["popover"]["opacity"], 8),
        "widgets/tooltip": (radius["control"], material["popover"]["opacity"], 8),
    }
    files = {"widgets/tasks.svg": tasks()}
    for name, (corner, opacity, margin) in kinds.items():
        # Plasma reads "translucent" only while the blur behind it works.
        files[f"translucent/{name}.svg"] = surface(corner, opacity, margin)
        for variant in ("", "solid/", "opaque/"):
            files[f"{variant}{name}.svg"] = surface(corner, 1, margin)
    for name, text in files.items():
        path = folder / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        path.chmod(0o644)
