"""Offline regression checks for the three-registry structural audit."""
from collections import Counter
import json
from pathlib import Path
import tempfile
import unittest

import tc_supplement_paths as audit


def pair(left, right, **metadata):
    a = dict(id="original", language="he", work="w", nonempty_segments=1)
    b = dict(id="translation", language="en", nonempty_segments=1)
    return audit.compare(a, b, audit.inspect(dict(text=left, sectionNames=["Chapter"])),
                         audit.inspect(dict(dict(text=right, sectionNames=["Chapter"]), **metadata)))


class SupplementPathTests(unittest.TestCase):
    def test_literal_indices_keep_holes_and_exclude_nontext(self):
        item = pair(["שלום"] * 8, [
            "", "<i></i>", "<sup>1</sup>", '<i class="footnote">note</i>',
            "&nbsp;...", "<small>א</small>", "Hello", "1904",
        ])
        self.assertEqual(item["right_addresses"], 2)
        self.assertEqual(item["candidate_paths"], 1)
        self.assertEqual(item["excluded_refs"], ["8"])
        self.assertFalse(item["safe_literal"])
        self.assertTrue(item["safe_with_exclusions"])
        item = pair(["", "שלום"], ["Hello", ""])
        self.assertEqual(item["coverage"], "disjoint")
        self.assertFalse(item["safe_literal"] or item["safe_with_exclusions"])

    def test_typed_and_ambiguous_labels(self):
        item = pair({"a.b": ["תוכן"], "a": {"b": ["חומר"]}, "c": ["שלום"]},
                    {"a.b": ["Content"], "c": ["Hello"]})
        self.assertEqual(item["coverage"], "ambiguous")
        self.assertEqual(item["excluded_refs"], ["a.b.1"])
        self.assertEqual(item["candidate_paths"], 1)
        for left in ({"1": "שלום"}, {"": ["שלום"]}):
            item = pair(left, ["Hello"])
            self.assertEqual(item["ambiguous_paths"], 1)
            self.assertEqual(item["candidate_paths"], 0)
            self.assertFalse(item["safe_with_exclusions"])

    def test_schema_review_and_shifted_boundaries(self):
        for names in (["Daf"], [], ["Verse"], None):
            item = pair(["שלום"], ["Hello"], sectionNames=names)
            self.assertEqual(item["coverage"], "schema-review")
            self.assertEqual(item["candidate_paths"], 0)
            self.assertFalse(item["safe_literal"] or item["safe_with_exclusions"])
        item = pair([["שלום"], ["תוכן"]], [["Greetings", "split"], ["Content"]])
        self.assertEqual(item["excluded_refs"], ["1.1"])
        self.assertEqual(item["candidate_paths"], 1)
        self.assertTrue(item["safe_with_exclusions"])

    def test_digest_and_export_language(self):
        with tempfile.TemporaryDirectory() as d:
            raw = json.dumps(dict(title="B", versionTitle="V", language="en",
                                  actualLanguage="de", sectionNames=["Part"], text=["Buch"])).encode()
            (Path(d) / "book.json").write_bytes(raw)
            row = dict(id="de", path="book.json", title="B", version="V", language="de",
                       export_language="en", sha256=audit.digest(raw), bytes=len(raw))
            self.assertIn("1", audit.load(Path(d), row)[1])
            with self.assertRaisesRegex(ValueError, "identity"):
                audit.load(Path(d), dict(row, language="en"))
            with self.assertRaisesRegex(ValueError, "payload"):
                audit.load(Path(d), dict(row, sha256="0" * 64))

    def test_report_and_registry_pins(self):
        report = json.loads(audit.OUTPUT.read_bytes())
        rows = {}
        for name in audit.REGISTRIES:
            raw = (audit.TOOL / (name + ".json")).read_bytes()
            self.assertEqual(audit.digest(raw), report["registry_sha256"][name])
            rows.update({r["id"]: r for r in json.loads(raw)["works"]})
        pairs = report["pairs"]
        self.assertEqual(Counter((p["left_language"], p["right_language"]) for p in pairs),
                         {("he", "en"): 20, ("he", "de"): 2, ("en", "de"): 2})
        self.assertEqual(len({(p["left"], p["right"]) for p in pairs}), 24)
        self.assertEqual(sum(p["candidate_paths"] for p in pairs), 9213)
        self.assertEqual(sum(len(p["excluded_refs"]) for p in pairs), 51)
        self.assertEqual(sum(p["safe_literal"] for p in pairs), 15)
        self.assertEqual(sum(p["safe_with_exclusions"] for p in pairs), 9)
        self.assertIn("wiki-he-yalkut-reuveni", report["unpaired_supplement_ids"])
        for p in pairs:
            a, b = rows[p["left"]], rows[p["right"]]
            self.assertEqual((a["author"], a["work"], a["title"]), (b["author"], b["work"], b["title"]))
            self.assertEqual((p["left_segments"], p["right_segments"]),
                             (a["nonempty_segments"], b["nonempty_segments"]))
            self.assertEqual(p["candidate_paths"] + len(set(p["excluded_refs"])), p["common_reference_paths"])
            self.assertEqual(p["safe_literal"], not p["excluded_refs"])
            self.assertTrue(p["same_schema"])
            if p["work"] == "bereshit-rabbah":
                self.assertEqual(p["excluded_refs"], ["48.20"])
                self.assertEqual(p["candidate_paths"], 1035)
            if p["work"] == "aderet-eliyahu":
                self.assertEqual(a["author"], "vilna-gaon")


if __name__ == "__main__":
    unittest.main()
