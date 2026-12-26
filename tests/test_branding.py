"""Applies the branding files to an empty directory and checks the result."""

import json
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

BRANDING = Path(__file__).parent.parent / "branding"
TOKENS = json.loads((BRANDING / "tokens.json").read_text())


class BrandingTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        directory = tempfile.TemporaryDirectory()
        cls.addClassCleanup(directory.cleanup)
        cls.root = Path(directory.name)
        subprocess.run([BRANDING / "apply.py", cls.root], check=True)

    def texts(self):
        for path in self.root.rglob("*"):
            if path.is_file() and path.suffix not in (".png", ".jpg"):
                yield path.relative_to(self.root), path.read_text()

    def test_every_token_is_filled_in(self):
        for path, text in self.texts():
            with self.subTest(path=path):
                self.assertNotRegex(text, r"@[A-Za-z.]+@")

    def test_no_colour_is_written_by_hand(self):
        for path in (BRANDING / "files").rglob("*.qml"):
            with self.subTest(path=path.name):
                self.assertNotRegex(path.read_text(), r"#[0-9A-Fa-f]{6}")

    def test_kde_colours(self):
        colours = (self.root / "usr/share/color-schemes/LukOS.colors").read_text()
        accent = TOKENS["color"]["accent"]
        expected = ",".join(str(int(accent[i : i + 2], 16)) for i in (1, 3, 5))
        self.assertIn(f"DecorationFocus={expected}\n", colours)

    def test_pictures_are_copied_unchanged(self):
        name = "usr/share/plymouth/themes/lukos/watermark.png"
        self.assertEqual(
            (self.root / name).read_bytes(), (BRANDING / "files" / name).read_bytes()
        )

    def test_json_is_valid(self):
        for path, text in self.texts():
            if re.search(r"\.jsonc?$", path.name):
                with self.subTest(path=path):
                    json.loads(text)


if __name__ == "__main__":
    unittest.main()
