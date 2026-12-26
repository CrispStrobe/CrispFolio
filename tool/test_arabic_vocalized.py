import csv
import io
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from mirror_arabic_vocalized import (
    TABLES, csv_bytes, edition, git_blob, hadith_rows, jsonl,
    lexical, load_jsonl, merge, reviewed_witnesses, sha, stats, validated_rows,
)


class ArabicVocalizedTests(unittest.TestCase):
    def setUp(self):
        self.rows = [("1", 'قَالَ: "عِلْمٌ"'), ("2", "فِي الْبَيْتِ")]
        self.meta = dict(author_id="author", author="Author", work_id="work", title="Work")

    def test_persian_kaf_and_yeh_stay_inside_arabic_words(self):
        rows = [("1", "لَیْسَ الْخَبَرُ کَالْمُعَایَنَةِ")]
        self.assertEqual(lexical(rows[0][1]), "لیس الخبر کالمعاینة")
        self.assertEqual(stats(rows), dict(
            words=3, marked_words=3, vowelled_words=3, final_mark_words=3,
            letters=17, marked_letters=14))
        self.assertEqual(lexical("کی یَک ک"), "کی یک ک")

    def test_roundtrip_keeps_marks_and_quotes(self):
        raw = csv_bytes(self.rows)
        self.assertEqual(list(csv.reader(io.StringIO(raw.decode()))),
                         [list(r) for r in self.rows])
        self.assertEqual(lexical("قَالَ"), lexical("قال"))
        self.assertGreater(stats(self.rows)["final_mark_words"], 0)

    def test_empty_duplicate_partial_and_multiline_rejected(self):
        for rows in ([], [("1", "قال")], self.rows + self.rows,
                     [("1", "قَالَ\nفِي")], [("1", "English only")]):
            with self.subTest(rows=rows), self.assertRaises(ValueError):
                validated_rows(rows)

    def test_hadith_ignores_nontext_fields(self):
        rows, skipped = hadith_rows({"hadiths": [
            {"hadithnumber": 7, "text": "قَالَ\nفِي", "grades": ["do not mirror"]},
            {"hadithnumber": 8, "text": ""},
        ]})
        self.assertEqual(rows, [("7", "قَالَ فِي")])
        self.assertEqual(skipped, 1)

    def test_licence_allowlist(self):
        for bad in ("CC-BY-SA-4.0", "CC-BY-NC-4.0", "GPL-2.0", "unknown"):
            with self.assertRaises(ValueError):
                edition(self.meta, "source", "ar", self.rows, "url", "credit", bad, "note")
        with self.assertRaises(ValueError):
            edition(self.meta, "../bad", "ar", self.rows, "url", "credit", "CC0-1.0", "note")

    def test_merge_idempotence_and_collision(self):
        data, record = edition(self.meta, "source", "ar", self.rows, "url",
                               "credit", "CC-BY-4.0", "note")
        self.assertEqual(record["variants"]["sha256"], sha(data))
        tables = {t: {} for t in TABLES}
        tables["works"]["unrelated"] = {"id": "unrelated"}
        manifest = {}
        merge(tables, manifest, [record])
        before = jsonl(manifest)
        merge(tables, manifest, [record])
        self.assertEqual(before, jsonl(manifest))
        self.assertIn("unrelated", tables["works"])
        self.assertEqual(load_jsonl(before), manifest)
        record["variants"]["bytes"] += 1
        with self.assertRaises(ValueError):
            merge(tables, manifest, [record])

    def test_reviewed_witness_requires_provenance(self):
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            data = csv_bytes(self.rows)
            (root / "book.csv").write_bytes(data)
            row = dict(self.meta, input="book.csv", sha256=sha(data),
                       licence="CC0-1.0", rights_reviewed=True,
                       rights_evidence="https://example.org/rights",
                       source_url="https://example.org/book", vocalization_origin="printed",
                       edition_title="Public-domain historical print", credit="Credit",
                       source_id="print-1900", variant_id="ar-vocalized")
            manifest = root / "witnesses.json"
            manifest.write_text(json.dumps({"witnesses": [row]}))
            self.assertEqual(len(list(reviewed_witnesses(manifest))), 1)
            for key, value in (("rights_reviewed", False),
                               ("vocalization_origin", "synthetic"),
                               ("sha256", "0" * 64), ("licence", "CC-BY-SA-4.0")):
                manifest.write_text(json.dumps({"witnesses": [{**row, key: value}]}))
                with self.assertRaises(ValueError):
                    list(reviewed_witnesses(manifest))

    def test_catalog_rebuild_retains_and_validates_released_witness(self):
        from build_hf_catalog import Catalog, add_arabic_vocalized
        data, record = edition(self.meta, "source", "ar", self.rows, "url",
                               "credit", "CC-BY-4.0", "note")
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            path = root / record["variants"]["path"]
            path.parent.mkdir(parents=True)
            path.write_bytes(data)
            audit = json.dumps({"records": [record]}).encode()
            (root / "audit").mkdir()
            (root / "audit" / f"arabic-vocalized-{sha(audit)[:16]}.json").write_bytes(audit)
            c = Catalog(tmp)
            self.assertEqual(add_arabic_vocalized(c), 1)
            c.write()
            self.assertIn(record["variants"]["id"], load_jsonl((root / "manifest.jsonl").read_bytes()))
            path.write_bytes(b"changed")
            with self.assertRaises(ValueError):
                add_arabic_vocalized(Catalog(tmp))

    def test_duplicate_catalog_id_rejected(self):
        with self.assertRaises(ValueError):
            load_jsonl(b'{"id":"a"}\n{"id":"a"}\n')
        self.assertEqual(git_blob(b""), "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391")


if __name__ == "__main__":
    unittest.main()
