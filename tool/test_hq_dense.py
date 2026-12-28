import copy
import json
from pathlib import Path
import unittest
import mirror_hq_etext as hq

class DenseRightsTests(unittest.TestCase):
    def setUp(self):
        self.rows = json.loads(Path(__file__).with_name("hq_arabic_dense_supplement.json").read_text())["books"]

    def test_records(self):
        self.assertEqual(len(self.rows), 9)
        self.assertEqual(len({r["path"] for r in self.rows}), 9)
        translations = [r for r in self.rows if r["metadata"]["translation"] == "TRUE"]
        self.assertEqual(len(translations), 6)
        for row in self.rows:
            rec = hq.records(row)
            self.assertEqual(rec["variants"]["sha256"], row["sha256"])
            if row in translations:
                self.assertEqual(rec["sources"]["translator"], row["translator"])
                self.assertIn(row["translator"], rec["variants"]["credit"])
                self.assertGreater(row["pointing"]["marked_words"]/row["pointing"]["arabic_words"], .90)

    def test_translation_rights_not_inferred(self):
        row = copy.deepcopy(next(r for r in self.rows if r.get("translator")))
        for key in ("translator", "reviewer", "credit"):
            bad = copy.deepcopy(row); bad.pop(key)
            with self.assertRaises(ValueError):
                hq.records(bad)
        bad = copy.deepcopy(row)
        bad["rights_evidence"] = hq.PD_PHRASE
        with self.assertRaises(ValueError):
            hq.records(bad)

    def test_title_page(self):
        row = next(r for r in self.rows if r.get("translator"))
        text = f'<section class="title fp"><p>ترجمة<br>{row["translator"]}</p><p>مراجعة<br>{row["reviewer"]}</p></section>'
        hq.check_translation_title_page(text.encode(), row)
        with self.assertRaises(ValueError):
            hq.check_translation_title_page(text.replace(row["translator"], "خطأ").encode(), row)

if __name__ == "__main__":
    unittest.main()
