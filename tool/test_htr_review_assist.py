from hashlib import sha256
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from htr_review_assist import ask, normalize_proposals, prepare_batches, review_batch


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

    @patch("htr_review_assist.chat_completion")
    def test_prompts_for_the_requested_language(self, completion):
        completion.return_value = ('{"lines":[{"row":1,"text":"comede","unclear":false}]}', {})
        self.assertEqual(ask("reviewer", "key", b"image", 1, language="la")[0],
                         [("comede", False)])
        instruction = completion.call_args.args[1][0]["text"]
        self.assertIn("Latin manuscript", instruction)
        self.assertNotIn("Hebrew", instruction)

    def test_line_budget_and_development_split(self):
        from PIL import Image

        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            image = root / "scan.png"
            Image.new("RGB", (10, 10), "white").save(image)
            digest = sha256(image.read_bytes()).hexdigest()
            records = [{"id": name, "split": split, "image": image.name, "sha256": digest}
                       for name, split in (("dev", "train"), ("reserved", "test"))]
            (root / "development.json").write_text(json.dumps({"pages": records}))
            lines = [
                {"id": f"l{i}", "polygon": [(0, 0), (9, 0), (9, 9)], "review": ["disagreement"]}
                for i in range(3)
            ]
            folder = root / "drafts" / "dev"
            folder.mkdir(parents=True)
            (folder / "report.json").write_text(json.dumps({
                "source": {"sha256": digest}, "lines": lines,
            }))
            batch, = prepare_batches(root, ["dev"], 8, max_lines=1)
            self.assertEqual([line["id"] for line in batch[4]], ["l0"])
            with self.assertRaisesRegex(ValueError, "outside the development splits"):
                list(prepare_batches(root, ["dev", "reserved"], 8, max_lines=1))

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
                review_batch(root, "reviewer", "key", batch, language="la")
            with self.assertRaisesRegex(ValueError, "inputs changed"):
                review_batch(root, "reviewer", "key", batch, image_only=True)
            image_path, _ = review_batch(root / "images", "reviewer", "key", batch, image_only=True)
            self.assertTrue(json.loads(image_path.read_text())["inputs"]["image_only"])
            self.assertIsNone(ask.call_args.args[4])
            legacy = json.loads(path.read_text())
            del legacy["inputs"]["language"]
            del legacy["inputs"]["image_only"]
            path.write_text(json.dumps(legacy))
            self.assertEqual(review_batch(root, "reviewer", "key", batch), (path, "cached"))
            with self.assertRaisesRegex(ValueError, "inputs changed"):
                review_batch(root, "different-reviewer", "key", batch)
            saved = json.loads(path.read_text())
            saved["proposals"][0]["id"] = "l0002"
            path.write_text(json.dumps(saved))
            with self.assertRaisesRegex(ValueError, "line IDs do not match"):
                review_batch(root, "reviewer", "key", batch)


if __name__ == "__main__":
    unittest.main()
