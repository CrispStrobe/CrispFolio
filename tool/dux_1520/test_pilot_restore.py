from copy import deepcopy
import unittest
from xml.etree import ElementTree as ET

from pilot_restore import restore_layout
from pilot_review import build_continuous, build_review


class PilotRestoreTest(unittest.TestCase):
    def setUp(self):
        self.document = {
            "splitSha256": "split",
            "sourceWitness": "munich",
            "pages": [
                {
                    "id": "group",
                    "reviewImage": {"sha256": "image"},
                    "witnesses": {
                        "munich": {"scan": 47, "url": "https://example.test/scan/47"}
                    },
                    "lines": [
                        {
                            "id": "first",
                            "sourceRef": "47.1",
                            "diplomatic": "ei ſunt.",
                            "reading": "ei sunt.",
                            "v2Before": "b",
                            "changes": [
                                {
                                    "kind": "layout-omission",
                                    "sourceLine": "ocr-omission",
                                    "status": "pending",
                                },
                            ],
                        }
                    ],
                }
            ],
            "layoutCandidates": [
                {
                    "group": "group",
                    "id": "ocr-omission",
                    "source": "https://example.test/scan/47",
                    "beforeSourceRef": "47.1",
                    "text": "Verba abeo",
                    "bbox": [0, 0, 300, 30],
                    "priorRegion": "other",
                }
            ],
        }
        self.receipt = {
            "splitSha256": "split",
            "sourceWitness": "munich",
            "lines": [
                {
                    "group": "group",
                    "sourceLine": "ocr-omission",
                    "imageSha256": "image",
                    "expectedOcr": "Verba abeo",
                    "beforeSourceRef": "47.1",
                    "diplomatic": "Verba ab eo",
                    "followingBoundary": "s",
                    "reason": "Image-checked",
                },
            ],
        }

    def test_restore_keeps_existing_reference_and_source(self):
        original = deepcopy(self.document)
        result = restore_layout(self.document, self.receipt)
        self.assertEqual(self.document, original)
        first, next_line = result["pages"][0]["lines"]
        self.assertEqual(first["sourceRef"], "47.0")
        self.assertEqual(first["restoredFrom"]["originalOcr"], "Verba abeo")
        self.assertEqual(next_line["sourceRef"], "47.1")
        self.assertEqual(next_line["v2Before"], "b")
        self.assertEqual(next_line["changes"], [])
        tree, _ = build_review(result["pages"], source_witness="munich")
        passage = tree.find("./text/body/ab")
        self.assertEqual(passage.get("source"), "https://example.test/scan/47")
        self.assertIsNotNone(passage.find("note[@type='pilot-layout-restoration']"))
        tree = build_continuous(result["pages"], source_witness="munich")
        passage = tree.find("./text/body/ab")
        self.assertEqual("".join(passage.itertext()), "Verba ab eo ei sunt.")
        self.assertEqual(
            [seg.get("n") for seg in passage.findall("seg")], ["47.0", "47.1"]
        )
        self.assertIn(b"munich/47.1", ET.tostring(tree))

    def test_rejects_stale_image_and_ocr(self):
        for field in ("imageSha256", "expectedOcr"):
            with self.subTest(field=field):
                receipt = deepcopy(self.receipt)
                receipt["lines"][0][field] = "stale"
                with self.assertRaisesRegex(ValueError, "changed"):
                    restore_layout(self.document, receipt)


if __name__ == "__main__":
    unittest.main()
