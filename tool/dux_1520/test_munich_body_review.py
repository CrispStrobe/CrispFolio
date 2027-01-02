import tempfile
import unittest
from pathlib import Path

from munich_body_review import EDITION, prepare_pages
from pilot import write
from pilot_review import SOURCE_READER, build_review


class MunichBodyReviewTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.source = Path(directory.name)
        self.url = "https://example.test/scan/4"
        self.original = "Ecentiores hebręi Stephane præ ſul humaniſſime duos in"
        body = [
            {
                "id": f"body-{i}",
                "region": "body",
                "bbox": [20, y, 400, y + 20],
                "prediction": "primis celebrant Moſſeos",
            }
            for i, y in enumerate(range(55, 295, 30))
        ]
        self.candidate = {
            "id": "omitted",
            "scan": 4,
            "bbox": [20, 25, 400, 45],
            "text": self.original,
            "priorRegion": "other",
            "status": "body",
            "imageSha256": "a" * 64,
            "beforeSourceRef": "4.1",
            "source": self.url,
        }
        raw_candidate = {
            "id": "omitted",
            "region": "other",
            "bbox": self.candidate["bbox"],
            "prediction": self.original,
        }
        write(
            self.source / "00004.json",
            {
                "scan": 4,
                "source_url": self.url,
                "lines": [raw_candidate, *body],
            },
        )
        self.inventory = {"candidates": [self.candidate]}
        self.anchors = {"body-0": ("4.1", "b")}
        self.review = {
            "scan": 4,
            "sourceLine": "omitted",
            "originalOcr": self.original,
            "classificationImageSha256": "a" * 64,
            "cropSha256": "b" * 64,
            "text": "Recentiores hebręi Stephane præſul humaniſſime duos in",
            "unclear": True,
            "notes": "Check the mark on ę.",
        }

    def prepare(self):
        return prepare_pages(self.inventory, [self.review], self.source, self.anchors)

    def test_links_notes_and_provisional_spelling_survive_export(self):
        tei, ledger = build_review(
            self.prepare(), edition_id=EDITION, source_witness="munich"
        )
        restored, neighbor = tei.findall("./text/body/ab")
        self.assertEqual(restored.get("n"), "4.0")
        self.assertEqual(restored.get("source"), self.url)
        self.assertEqual(restored.find("pb").tail, self.review["text"])
        self.assertEqual(neighbor.get("source"), SOURCE_READER + "munich/4.1")
        self.assertEqual(neighbor.text, "primis celebrant Moſſeos")
        note = restored.find("note[@type='transcription-review']")
        self.assertEqual(note.get("cert"), "low")
        self.assertIn(self.review["notes"], note.text)
        self.assertIsNone(tei.find(".//graphic"))
        self.assertEqual(
            ledger["pages"][0]["lines"][0]["restoredFrom"]["originalOcr"], self.original
        )

    def test_refuses_stale_ocr_and_first_body_anchor(self):
        self.review["originalOcr"] = "Stale rendition"
        with self.assertRaisesRegex(ValueError, "Review evidence changed"):
            self.prepare()
        self.review["originalOcr"] = self.original
        self.anchors["body-0"] = ("4.2", "b")
        with self.assertRaisesRegex(ValueError, "Original first body anchor changed"):
            self.prepare()

    def test_refuses_nonbody_line_and_undocumented_uncertainty(self):
        self.review["notes"] = ""
        with self.assertRaisesRegex(ValueError, "Incomplete transcription review"):
            self.prepare()
        self.candidate["status"] = "chapter-heading"
        with self.assertRaisesRegex(ValueError, "non-body"):
            self.prepare()
