"""Offline gate tests. Full source readback uses audit_judaica_passages.py."""
import json
from pathlib import Path
import tempfile
import unittest

from audit_judaica_passages import (
    REGISTRY_SHA, REVIEWS, REVISION, checked_leaves, compare, digest, leaves, reader_ref,
)


class PassageReviewTests(unittest.TestCase):
    def test_exact_paths_and_empty_key(self):
        node = {"": [[], ["", "<br>", "text"]], "1": ["named"]}
        self.assertEqual(dict(leaves(node)), {("", 2, 3): "text", ("1", 1): "named"})
        self.assertEqual(reader_ref(("", 2, 3)), "2.3")
        with self.assertRaises(ValueError):
            compare({("", 2, 3): "text"}, {(2, 3): "other"}, {("", 2, 3): ("candidate", "why")})

    def test_empty_or_ambiguous_evidence_is_withheld(self):
        case = {("i", 1): ("candidate", "why")}
        en = {("i", 1): "first"}
        he = {("i", 1): "second"}
        for left, right in (({}, en), (he, {}), (he, {**en, ("i", 2): "more"}),
                            ({**he, ("i.1",): "ambiguous"}, en)):
            with self.assertRaises(ValueError):
                compare(left, right, case)

    def test_payload_drift(self):
        payload = {"title": "Work", "versionTitle": "Version", "language": "en",
                   "license": "CC0", "text": ["", "one"]}
        raw = json.dumps(payload).encode()
        row = dict(id="fixture", path="test.json", title="Work", version="Version",
                   language="en", source_license="CC0", bytes=len(raw),
                   sha256=digest(raw), nonempty_segments=1)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / row["path"]).write_bytes(raw)
            self.assertEqual(checked_leaves(root, row), {(2,): "one"})
            for changes in (dict(version="other"), dict(source_license="unknown"),
                            dict(sha256="0" * 64), dict(nonempty_segments=2)):
                with self.assertRaises(ValueError):
                    checked_leaves(root, {**row, **changes})

    def test_published_decisions(self):
        report = json.loads(Path(__file__).with_name("judaica_passage_review.json").read_bytes())
        self.assertEqual(report["revision"], REVISION)
        self.assertEqual(report["registry_sha256"], REGISTRY_SHA)
        self.assertEqual(report["summary"], {"candidate": 6, "abstain": 11})
        self.assertEqual(len(report["pairs"]), len(REVIEWS))
        for pair, (he, en, decisions) in zip(report["pairs"], REVIEWS):
            self.assertEqual(pair["editions"]["he"]["id"], he)
            self.assertEqual(pair["editions"]["en"]["id"], en)
            self.assertEqual(len(pair["passages"]), len(decisions))
            self.assertEqual({tuple(row["source_path"]) for row in pair["passages"]}, set(decisions))
            for row in pair["passages"]:
                path = tuple(row["source_path"])
                issue, reason = decisions[path]
                self.assertEqual(row["classification"], issue)
                self.assertEqual(row["decision"], "candidate" if issue == "candidate" else "abstain")
                self.assertEqual(row["reason"], reason)
                self.assertEqual(row["reader_ref"], reader_ref(path))
                for lang in ("he", "en"):
                    self.assertRegex(row[lang + "_segment_sha256"], r"^[0-9a-f]{64}$")


if __name__ == "__main__":
    unittest.main()
