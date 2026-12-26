"""Applies the branding files to an empty directory and checks the result."""

import json
import re
import subprocess
import tempfile
import unittest
import xml.etree.ElementTree as ElementTree
from pathlib import Path

BRANDING = Path(__file__).parent.parent / "branding"
APPLICATIONS = BRANDING.parent / "applications"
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
        for path in [*(BRANDING / "files").rglob("*.qml"), *APPLICATIONS.rglob("*.qml")]:
            with self.subTest(path=path.name):
                self.assertNotRegex(path.read_text(), r"#[0-9A-Fa-f]{6}")

    def test_kde_colours(self):
        colours = (self.root / "usr/share/color-schemes/LukOS.colors").read_text()
        accent = TOKENS["color"]["accent"]
        expected = ",".join(str(int(accent[i : i + 2], 16)) for i in (1, 3, 5))
        self.assertIn(f"DecorationFocus={expected}\n", colours)

    def test_plasma_theme_has_every_piece(self):
        theme = self.root / "usr/share/plasma/desktoptheme/LukOS"
        sides = ("top", "left", "right", "bottom")
        corners = ("topleft", "topright", "bottomleft", "bottomright")
        edges = [*sides, *corners]
        surface = [f"{part}{edge}" for part in ("", "mask-", "shadow-") for edge in edges]
        surface += ["center", "mask-center", *(f"hint-{side}-margin" for side in sides)]
        tasks = [
            f"{state}-{edge}"
            for state in ("normal", "minimized", "hover", "focus", "attention", "progress")
            for edge in [*edges, "center"]
        ]
        for path in theme.rglob("*.svg"):
            with self.subTest(path=path.relative_to(theme)):
                ids = [node.get("id") for node in ElementTree.parse(path).iter()]
                ids = [name for name in ids if name]
                self.assertEqual(len(ids), len(set(ids)))
                self.assertLessEqual(set(tasks if path.stem == "tasks" else surface), set(ids))

    def test_every_widget_text_is_translated(self):
        widgets = (BRANDING / "files/usr/share/plasma/plasmoids").iterdir()
        sources = {f"plasma_applet_{widget.name}": widget for widget in widgets}
        for name in ("control-center", "installer", "store"):
            sources[f"lukos-{name}"] = APPLICATIONS / name
        for domain, folder in sources.items():
            files = [*folder.rglob("*.qml"), *folder.rglob("*.cpp")]
            source = "".join(path.read_text() for path in files)
            texts = set(re.findall(r'i18np?\("([^"]+)"', source))
            for language in (BRANDING / "translations").iterdir():
                catalogue = language / f"{domain}.po"
                with self.subTest(catalogue=catalogue.name, language=language.name):
                    translated = re.findall(
                        r'^msgid "(.+)"\n(?:msgid_plural ".+"\n)?msgstr(?:\[0\])? ".+"$', catalogue.read_text(), re.MULTILINE
                    )
                    self.assertEqual(texts, set(translated))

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
