import unittest
from alcorpus_mark_strata import strata


def sample(text):
    return ('<TEI xmlns="http://www.tei-c.org/ns/1.0"><text>' + text +
            '</text></TEI>').encode()


class StrataTest(unittest.TestCase):
    def test_disjoint_categories(self):
        r = strata(sample('<front><p>مُقَدِّمَة</p></front><body>'
                          '<head>عُنْوَان</head><p>كِ<hi>تاب</hi> نص '
                          '<lg><l>شِعر</l><l>بيت</l></lg> قَالَ '
                          '<choice><sic>علم</sic><corr>عِلْمٌ</corr></choice>'
                          '<note>مَتْنٌ</note></p><table><row><cell><p>عَدَد</p>'
                          '</cell></row></table>خارج</body>'))
        self.assertEqual({k: v["words"] for k, v in r.items()},
                         {"prose": 4, "verse": 2, "paratext": 2, "other": 2})
        self.assertEqual({k: v["marked"] for k, v in r.items()},
                         {"prose": 2, "verse": 1, "paratext": 2, "other": 1})

    def test_block_boundaries_and_original_choice(self):
        r = strata(sample('<body><p>نص<lb/>ص</p><p>كِتاب'
                          '<choice><orig>علم</orig><reg>عِلْمٌ</reg></choice></p>'
                          '<p>بيت</p><p>آخر</p><note><p>كِتاب</p></note></body>'))
        self.assertEqual(r["prose"]["words"], 4)
        self.assertEqual(r["prose"]["marked"], 1)
        self.assertEqual(r["verse"]["words"], 0)

    def test_requires_body(self):
        with self.assertRaises(ValueError):
            strata(sample('<front/>'))
