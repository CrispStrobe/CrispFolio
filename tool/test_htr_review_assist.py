import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from htr_review_assist import normalize_proposals, review_batch


class ReviewAssistTest(unittest.TestCase):
    def test_orders_numbered_rows_and_marks_gaps_uncertain(self):
        readings = normalize_proposals({"lines": [
            {"row": 2, "text": " [?] ", "unclear": False},
            {"row": 1, "text": "שלום", "unclear": False},
        ]}, 2)
        self.assertEqual(readings, [("שלום", False), ("[?]", True)])

    def test_rejects_malformed_provider_rows(self):
        line = {"row": 1, "text": "שלום", "unclear": False}
        malformed = [
            [],
            {"lines": [line]},
            {"lines": [line, line]},
            {"lines": [line, dict(line, row=3)]},
            {"lines": [line, dict(line, row=2, unclear="false")]},
            {"lines": [line, dict(line, row=2, text="א\nב")]},
        ]
        for result in malformed:
            with self.subTest(result=result), self.assertRaises(ValueError):
                normalize_proposals(result, 2)

    @patch("htr_review_assist.ask", return_value=([("שלום", False)], {}))
    def test_keeps_pinned_proposals_and_rejects_changed_inputs(self, ask):
        lines = [{"id": "l0001", "text": "שלום", "alternative": "שלם"}]
        batch = ("folio", 1, "scan", "report", lines, b"image")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            path, status = review_batch(root, "reviewer", "key", batch)
            self.assertEqual(status, "1 proposals")
            self.assertEqual(review_batch(root, "reviewer", "key", batch), (path, "cached"))
            self.assertEqual(ask.call_count, 1)
            with self.assertRaisesRegex(ValueError, "inputs changed"):
                review_batch(root, "different-reviewer", "key", batch)
            saved = json.loads(path.read_text())
            saved["proposals"][0]["id"] = "l0002"
            path.write_text(json.dumps(saved))
            with self.assertRaisesRegex(ValueError, "line IDs do not match"):
                review_batch(root, "reviewer", "key", batch)


if __name__ == "__main__":
    unittest.main()
