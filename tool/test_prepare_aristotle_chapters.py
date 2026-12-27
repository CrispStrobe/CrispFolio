import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

SPEC = importlib.util.spec_from_file_location("chapters", Path(__file__).with_name("prepare_aristotle_chapters.py"))
c = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(c)


class ChaptersTest(unittest.TestCase):
    def setUp(self):
        self.chapters = {"1": [{"chapter": "1", "column": "1a", "line": "1"}],
                         "2": [{"chapter": "1", "column": "2a", "line": "2"}]}
        self.greek = [{"ref": "1a", "text": "test one", "lines": [{"n": "1a1", "offset": 0}]},
                      {"ref": "2a", "text": "test two", "lines": [{"n": "2a2", "offset": 5}]}]

    def test_book_restarts_and_exact_marker(self):
        self.assertEqual(c.coordinates(self.chapters, self.greek),
                         ({1: [(1, "1a1")], 2: [(1, "2a2")]}, [], 2))

    def test_missing_and_invalid_marker(self):
        self.greek[1]["lines"][0]["offset"] = len(self.greek[1]["text"])
        self.assertEqual(c.coordinates(self.chapters, self.greek),
                         ({1: [(1, "1a1")]}, [[2, 1, "2a2"]], 2))
        self.chapters["1"].append(self.chapters["1"][0])
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            c.coordinates(self.chapters, self.greek)

    def test_pin_and_held_work(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            g = json.dumps(self.greek).encode()
            (root / "Example-grc.json").write_bytes(g)
            (root / "Example-chapters.json").write_text(json.dumps(self.chapters))
            variant = dict(licence="CC0-1.0", sha256=c.digest(g), bytes=len(g), file="fixture.json")
            registry = dict(site="https://example.test", works=[
                dict(id="Example", base_id="example", variants=dict(grc=variant)),
                dict(id="Hold", base_id="hold", variants=dict(grc=dict(licence="LicenseRef-Unknown")))])
            dart, receipt = c.generate(registry, root)
            self.assertEqual(receipt["verified_works"], 1)
            self.assertEqual(receipt["chapter_starts"], 2)
            self.assertNotIn("'hold'", dart)
            self.assertNotIn("test one", dart)
            # Mismatched source coordinate holds the entire work.
            self.chapters["2"][0]["line"] = "3"
            (root / "Example-chapters.json").write_text(json.dumps(self.chapters))
            dart, receipt = c.generate(registry, root)
            self.assertEqual(receipt["verified_works"], 0)
            self.assertEqual(receipt["works"][0]["status"], "held-coordinate-mismatch")
            # A corrupted source cannot create a reader map.
            variant["sha256"] = "0" * 64
            with self.assertRaisesRegex(ValueError, "digest mismatch"):
                c.generate(registry, root)


if __name__ == "__main__":
    unittest.main()
