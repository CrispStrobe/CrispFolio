"""Pin the holdout scoring and review-only expansion behavior."""

from argparse import Namespace
import json
from pathlib import Path
import tempfile
import unittest

from pilot import expansion_edits, freeze_groups, score


class DuxPilotTest(unittest.TestCase):
    def test_expansion_marks_in_line_changes_and_context_changes(self):
        original = "Extra aīam suam seruat"
        window = {"text": original, "start": len("Extra "), "length": len("aīam suam")}
        proposed = list(expansion_edits(window, "Extra animam suam servat"))
        self.assertEqual(
            [(p["kind"], p["insideLine"]) for p in proposed],
            [("expansion", True), ("unmarked-edit", False)],
        )

    def test_score_counts_uncertainty_and_labeled_joins_separately(self):
        draft = {
            "pages": [
                {
                    "id": "group",
                    "lines": [
                        {
                            "id": "first",
                            "diplomatic": "ſe",
                            "consensus": "se",
                            "joinsNext": True,
                            "canineJoin": False,
                        },
                        {"id": "unclear", "diplomatic": "e", "consensus": "e"},
                    ],
                }
            ]
        }
        gold = {
            "status": "fixture",
            "lines": [
                {"id": "first", "text": "se", "joinNext": True},
                {"id": "unclear", "text": "?", "unclear": True},
            ],
        }
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            prepared, reference, output = (
                root / f"{name}.json" for name in ("draft", "gold", "result")
            )
            prepared.write_text(json.dumps(draft))
            reference.write_text(json.dumps(gold))
            score(Namespace(prepared=prepared, gold=reference, output=output))
            result = json.loads(output.read_text())
        self.assertEqual(result["suppliedLines"], 2)
        self.assertEqual(result["scoreableCharacters"], 2)
        self.assertEqual(result["cer"]["diplomatic"], 0.5)
        self.assertEqual(result["cer"]["diplomaticLongSFold"], 0)
        self.assertEqual(result["joins"], {"v2": {"tp": 1}, "canine": {"fn": 1}})

    def test_rejects_known_training_pages(self):
        page = {
            "id": "seen-page",
            "split": "holdout",
            "witnesses": {
                key: {"scan": 1} for key in ("bamberg", "munich", "regensburg", "paris")
            },
        }
        with self.assertRaisesRegex(ValueError, "prior exposure"):
            freeze_groups({"exclusionsByBambergScan": {"train": [1]}, "pages": [page]})


if __name__ == "__main__":
    unittest.main()
