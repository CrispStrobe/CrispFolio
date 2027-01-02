import copy
import json
import unittest
from pathlib import Path

from ocl_eebo_intake import (
    BATCH_DIR,
    named_author,
    is_cc0_tei,
    parse_catalog,
    select_candidates,
    validate_registry,
)


class OclEeboIntakeTest(unittest.TestCase):
    def test_pinned_sermons_batch(self):
        path = BATCH_DIR / "ocl-sermons-b01.json"
        doc = json.loads(path.read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(100, len(doc["entries"]))
        self.assertEqual("Sermons", doc["selection"]["subject"])
        self.assertEqual(100, len({entry["tcp"] for entry in doc["entries"]}))
        self.assertEqual(100, len({entry["author_id"] for entry in doc["entries"]}))
        self.assertTrue(all(entry["licence"] == "CC0-1.0" for entry in doc["entries"]))
        self.assertTrue(all(entry["bytes"] > 0 for entry in doc["entries"]))

    def test_pinned_controversy_batch(self):
        path = BATCH_DIR / "ocl-controversy-b01.json"
        doc = json.loads(path.read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(100, len(doc["entries"]))
        self.assertEqual(["Controversy and apologetics"], doc["selection"].get("subjects") or [doc["selection"].get("subject")])
        self.assertFalse(any("England and Wales" in e["author"] or e["author"] == "Scotland"
                             for e in doc["entries"]))

    def test_second_controversy_batch(self):
        for name in ("ocl-controversy-b02.json", "ocl-controversy-b03.json"):
            with self.subTest(name=name):
                doc = json.loads((BATCH_DIR / name).read_text(encoding="utf-8"))
                validate_registry(doc)
                self.assertEqual(100, len(doc["entries"]))
                self.assertEqual(["Controversy and apologetics"], doc["selection"].get("subjects") or [doc["selection"].get("subject")])
                self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_catholic_reformed_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-catholic-reformed-b01.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(100, len(doc["entries"]))
        self.assertEqual(["Catholic", "Reformed"], sorted(doc["selection"]["traditions"]))
        self.assertEqual(["Catholic", "Reformed"], doc["selection"]["tradition_priority"])
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))
        self.assertGreater(sum(e["tradition"] == "Catholic" for e in doc["entries"]), 50)

    def test_catholic_reformed_followup_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-catholic-reformed-b02.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(74, len(doc["entries"]))
        self.assertEqual(["Catholic", "Reformed"], sorted(doc["selection"]["traditions"]))
        self.assertEqual(["Catholic", "Reformed"], doc["selection"]["tradition_priority"])
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))
        self.assertGreater(sum(e["tradition"] == "Catholic" for e in doc["entries"]), 40)

    def test_fourth_controversy_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-controversy-b04.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(100, len(doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))
        self.assertFalse(any("Person of quality" in e["author"] for e in doc["entries"]))

    def test_core_theology_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-core-theology-b01.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(97, len(doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_second_sermons_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-sermons-b02.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(100, len(doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))
        self.assertFalse(any(e["author"].startswith("Mr ") for e in doc["entries"]))

    def test_devotional_and_lives_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-devotional-lives-b01.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(100, len(doc["entries"]))
        self.assertIsNotNone(doc["selection"]["title_include"])
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_moral_philosophy_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-moral-philosophy-b01.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(100, len(doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))
        self.assertFalse(any(e["author"] == "Massachusetts" for e in doc["entries"]))

    def test_remaining_thought_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-remaining-thought-b01.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(149, len(doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_hymns_and_remaining_core_batches(self):
        for name, count in (("ocl-hymns-b01.json", 56), ("ocl-remaining-core-b01.json", 23)):
            with self.subTest(name=name):
                doc = json.loads((BATCH_DIR / name).read_text(encoding="utf-8"))
                validate_registry(doc)
                self.assertEqual(count, len(doc["entries"]))
                self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_second_hymns_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-hymns-b02.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(57, len(doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_third_hymns_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-hymns-b03.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(104, len(doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b01.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))
        current = {
            w["author"]: w["author_id"]
            for w in json.loads((BATCH_DIR.parent / "early_modern_works.json").read_text(encoding="utf-8"))["works"]
        }
        self.assertTrue(any(current.get(e["author"]) == e["author_id"] for e in doc["entries"]))

    def test_repeat_authors_tradition_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b02.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(
            ["Catholic", "Reformed", "Lutheran", "Presbyterian", "Congregational",
             "Baptist", "Quaker", "Anglican", "Puritan"],
            doc["selection"]["tradition_priority"],
        )
        self.assertEqual(51, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_third_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b03.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(23, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_fourth_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b04.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(6, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_fifth_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b05.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(5, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_sixth_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b06.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(3, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_seventh_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b07.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(2, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_eighth_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b08.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(198, len(doc["entries"]))
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(1, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_ninth_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b09.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertEqual(3, doc["selection"]["works_per_author"])
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(0, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_tenth_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b10.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertEqual(6, doc["selection"]["works_per_author"])
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(0, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_eleventh_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b11.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(200, len(doc["entries"]))
        self.assertEqual(20, doc["selection"]["works_per_author"])
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(0, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_repeat_authors_twelfth_batch(self):
        doc = json.loads((BATCH_DIR / "ocl-repeat-authors-b12.json").read_text(encoding="utf-8"))
        validate_registry(doc)
        self.assertEqual(115, len(doc["entries"]))
        self.assertEqual(50, doc["selection"]["works_per_author"])
        self.assertTrue(doc["selection"]["include_used_authors"])
        self.assertEqual(0, sum(e["tradition"] == "Catholic" for e in doc["entries"]))
        self.assertTrue(all(e["licence"] == "CC0-1.0" for e in doc["entries"]))

    def test_corporate_authors_rejected(self):
        for author in ("England and Wales", "England and Wales. Parliament", "Scotland",
                       "Holy Roman Empire", "Pope Sixtus V", "Anonymous"):
            self.assertFalse(named_author(author), author)
        self.assertTrue(named_author("John Howes"))

    def test_registry_fails_closed(self):
        doc = json.loads((BATCH_DIR / "ocl-sermons-b01.json").read_text(encoding="utf-8"))
        for key, value in (
            ("licence", "CC-BY-4.0"),
            ("rights_evidence", "unknown rights"),
            ("source_url", "https://example.org/a.xml"),
            ("sha256", "bad"),
            ("bytes", 0),
        ):
            with self.subTest(key=key), self.assertRaises(ValueError):
                changed = copy.deepcopy(doc)
                changed["entries"][0][key] = value
                validate_registry(changed)
        duplicate = copy.deepcopy(doc)
        duplicate["entries"][1]["tcp"] = duplicate["entries"][0]["tcp"]
        with self.assertRaises(ValueError):
            validate_registry(duplicate)

    def test_selection_filters_and_one_per_author(self):
        rows = [
            {"tcp": "A1", "author": "John Example", "title": "A Sermon", "year": "1600",
             "subject": "Sermons", "tradition": "Anglican", "license": "Public domain (CC0)"},
            {"tcp": "A2", "author": "John Example", "title": "Another Sermon", "year": "1601",
             "subject": "Sermons", "tradition": "Anglican", "license": "Public domain (CC0)"},
            {"tcp": "A3", "author": "Anonymous", "title": "A Sermon", "year": "1600",
             "subject": "Sermons", "tradition": "Anglican", "license": "Public domain (CC0)"},
            {"tcp": "A4", "author": "Jane Example", "title": "A Letter", "year": "1600",
             "subject": "Sermons", "tradition": "Anglican", "license": "Public domain (CC0)"},
            {"tcp": "A5", "author": "Jane Example", "title": "A Sermon", "year": "1600",
             "subject": "Sermons", "tradition": "Anglican", "license": "All rights reserved"},
            {"tcp": "A6", "author": "Used Author", "title": "A Sermon", "year": "1600",
             "subject": "Sermons", "tradition": "Anglican", "license": "Public domain (CC0)"},
        ]
        selected = select_candidates(
            rows, subject="Sermons", limit=5,
            used_tcp=set(), used_authors={"Used Author"},
        )
        self.assertEqual(["A1"], [row["tcp"] for row in selected])
        selected_with_used = select_candidates(
            rows, subject="Sermons", limit=5,
            used_tcp=set(), used_authors={"Used Author"},
            include_used_authors=True,
        )
        self.assertEqual(["A1", "A6"], [row["tcp"] for row in selected_with_used])
        selected_two = select_candidates(
            rows, subject="Sermons", limit=5,
            used_tcp=set(), used_authors=set(), works_per_author=2,
        )
        self.assertEqual(["A1", "A2", "A6"], [row["tcp"] for row in selected_two])

    def test_catalog_and_cc0_header(self):
        raw = b'<TEI><teiHeader><availability>CC0 1.0</availability></teiHeader><text/></TEI>'
        self.assertTrue(is_cc0_tei(raw))
        self.assertFalse(is_cc0_tei(raw.replace(b"CC0 1.0", b"All rights reserved")))
        self.assertFalse(is_cc0_tei(b"not xml"))
        self.assertTrue(hasattr(parse_catalog, "__call__"))


if __name__ == "__main__":
    unittest.main()
