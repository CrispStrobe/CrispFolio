"""Offline publication and page-identity checks for the six reviewed volumes."""
import json
import unittest

from otzar_publish import TABLES, merge, validate
from tc_dicta_ocr import REGISTRY, VOLUMES, check_pair, source_info


class DictaWitnesses(unittest.TestCase):
    def setUp(self):
        self.rows = json.loads(REGISTRY.read_bytes())["works"]

    def test_scoped_paired_editions(self):
        self.assertEqual(len(self.rows),12)
        self.assertEqual({row["provider_id"] for row in self.rows}, set(VOLUMES))
        self.assertEqual(len({row["sha256"] for row in self.rows}), 12)
        for book, (title,work,hebrew,last,missing) in VOLUMES.items():
            pair = [r for r in self.rows if r["provider_id"]==book]
            self.assertEqual(len(pair), 2)
            self.assertEqual({r["pointed"] for r in pair}, {False, True})
            for r in pair:
                validate(r)
                self.assertEqual((r["title"],r["work"],r["heTitle"]),(title,work,hebrew))
                self.assertEqual(r["source_pages"], last-len(missing))
                self.assertEqual(r["missing_page_numbers"], missing)
                self.assertEqual(r["equal_hebrew_letter_pages"],r["source_pages"])
                self.assertEqual((r["tier"],r["licence"],r["quality"]),("B","CC-BY-SA-4.0","ocr"))
                if r["pointed"]:
                    self.assertEqual(r["pointing_provenance"], "machine-generated")
                    self.assertGreater(r["pointing"]["marked_vowel_words"], 0)
                with self.assertRaises(ValueError):
                    validate(dict(r,tier="A",licence="LicenseRef-Public-Domain"))
        tables={t:{} for t in TABLES}
        manifest={}
        merge(tables,manifest,self.rows)
        merge(tables,manifest,self.rows)
        self.assertEqual(len(tables["sources"]),6)
        self.assertEqual(len(manifest),12)

    def test_identity_change(self):
        book="panimyafotbershit"
        record=dict(fileName=book,displayName=VOLUMES[book][2],authorEnglish="Rabbi Pinchas HaLevi Horowitz",
                    printLocationEnglish="Kleinwardein (Kisvarda)",printYear=1941)
        source_info(book,record)
        for change in (dict(printYear=1884),dict(authorEnglish="Shor"),dict(displayName="Other book")):
            with self.assertRaises(ValueError):
                source_info(book,{**record,**change})

    def test_extra_missing_or_shifted_pages(self):
        book="sifteikohendevarim"
        a={n:"בראשית" for n in range(3,179) if n not in (175,176)}
        b={n:"בְּרֵאשִׁית" for n in a}
        self.assertEqual(check_pair(book,a,b)["equal_hebrew_letter_pages"],174)
        with self.assertRaises(ValueError):
            check_pair(book,a,{**b,175:"בראשית"})
        with self.assertRaises(ValueError):
            check_pair(book,{**a,175:"בראשית"},{**b,175:"בראשית"})
        with self.assertRaises(ValueError):
            check_pair(book,a,{**b,3:"חדש"})

if __name__=="__main__":
    unittest.main()
