"""Checks the design tokens against the rules in design-language.md."""

import json
import unittest
from pathlib import Path

TOKENS = json.loads(
    (Path(__file__).parent.parent / "branding" / "tokens.json").read_text()
)
COLOR = TOKENS["color"]
SURFACES = ("background", "surface", "surfaceRaised")


def luminance(value):
    channels = [int(value[i : i + 2], 16) / 255 for i in (1, 3, 5)]
    red, green, blue = (
        c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels
    )
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue


def contrast(first, second):
    high, low = sorted((luminance(first), luminance(second)), reverse=True)
    return (high + 0.05) / (low + 0.05)


class TokenTest(unittest.TestCase):
    def test_known_contrast(self):
        self.assertAlmostEqual(contrast("#FFFFFF", "#000000"), 21)

    def test_text_is_readable(self):
        for surface in SURFACES:
            for text in ("text", "textSecondary", "success", "warning", "error"):
                with self.subTest(text=text, surface=surface):
                    self.assertGreaterEqual(contrast(COLOR[text], COLOR[surface]), 4.5)
        self.assertGreaterEqual(contrast(COLOR["onAccent"], COLOR["accent"]), 4.5)

    def test_accent_is_visible(self):
        for surface in SURFACES:
            self.assertGreaterEqual(contrast(COLOR["accent"], COLOR[surface]), 3)

    def test_larger_type_is_set_tighter(self):
        styles = [s for s in TOKENS["type"].values() if isinstance(s, dict)]
        styles.sort(key=lambda s: s["size"])
        for small, large in zip(styles, styles[1:]):
            self.assertLess(large["tracking"], small["tracking"])

    def test_only_a_flick_may_overshoot(self):
        for name in ("move", "panel"):
            self.assertEqual(TOKENS["motion"][name]["damping"], 1.0)


if __name__ == "__main__":
    unittest.main()
