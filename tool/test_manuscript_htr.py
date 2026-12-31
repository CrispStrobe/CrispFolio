import hashlib
import json
from pathlib import Path
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import Mock

from manuscript_htr import line_report, page_map, run_page


class ManuscriptHtrTests(unittest.TestCase):
    def test_pins_and_resumes_page_and_refuses_changed_inputs(self):
        image = b"scan bytes"
        sha = hashlib.sha256(image).hexdigest()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "folio.jpg"
            source.write_bytes(image)
            out = root / "out"
            out.mkdir()
            manifest = root / "pages.json"
            row = {"id": "witness-17v", "image": source.name, "sha256": sha}
            manifest.write_text(json.dumps({"pages": [row]}))
            entry, = page_map(manifest)
            cfg = {"review_confidence": 0.8, "model": "pinned"}
            recognise = Mock(return_value=("<PcGts/>", [{"review": ["disagreement"]}]))
            self.assertEqual("1 lines, 1 flagged", run_page(entry, out, cfg, recognise))
            self.assertEqual("cached", run_page(entry, out, cfg, recognise))
            recognise.assert_called_once_with(image, source.name, 0.8, None)
            self.assertEqual(image, (out / row["id"] / source.name).read_bytes())
            with self.assertRaisesRegex(ValueError, "different inputs"):
                run_page(entry, out, {**cfg, "model": "changed"}, recognise)
            (out / row["id"] / "page.xml").write_text("<changed/>")
            with self.assertRaisesRegex(ValueError, "PAGE XML failed"):
                run_page(entry, out, cfg, recognise)
            source.write_bytes(b"other image")
            with self.assertRaisesRegex(ValueError, "Source image"):
                run_page(entry, out, cfg, recognise)

    def test_empty_and_changed_lines_remain_in_the_review_report(self):
        primary = SimpleNamespace(id="l0001", prediction="", confidences=[],
                                  baseline=[(1, 2), (3, 4)], boundary=[(0, 0), (3, 5)])
        alternative = SimpleNamespace(prediction="שלום")
        result = line_report(primary, alternative, 0.8)
        self.assertEqual("l0001", result["id"])
        self.assertEqual("", result["text"])
        self.assertEqual("שלום", result["alternative"])
        self.assertEqual(["empty", "disagreement"], result["review"])


if __name__ == "__main__":
    unittest.main()
