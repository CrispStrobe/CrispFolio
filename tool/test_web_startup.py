import json
import tempfile
import unittest
from pathlib import Path

from web_startup import MARKER, optimize


class StartupTest(unittest.TestCase):
    def setUp(self):
        root = tempfile.TemporaryDirectory()
        self.addCleanup(root.cleanup)
        self.site = Path(root.name)
        self.html = self.site / "index.html"
        self.html.write_text(MARKER)
        (self.site / "assets").mkdir()
        (self.site / "assets/FontManifest.json").write_text(json.dumps([
            {"fonts": [{"asset": "face A.ttf"}, {"asset": "face A.ttf"}]},
        ]))

    def test_preloads_each_required_asset_once_without_a_renderer_assumption(self):
        (self.site / "assets/face A.ttf").touch()
        optimize(self.site)
        text = self.html.read_text()
        self.assertEqual(text.count('as="fetch" crossorigin'), 2)
        self.assertEqual(text.count('href="assets/face%20A.ttf"'), 1)
        self.assertIn('href="assets/FontManifest.json"', text)
        self.assertNotIn(".wasm", text)

    def test_missing_font_does_not_leave_partial_html(self):
        with self.assertRaises(ValueError):
            optimize(self.site)
        self.assertEqual(self.html.read_text(), MARKER)
