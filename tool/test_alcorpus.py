import unittest

from mirror_alcorpus import LICENSE, RIGHTS, PUBLISHER, metadata, records, merge, TABLES

TEI = f"""<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>
<titleStmt><title type="short">Example</title><author><name>Test author</name></author>
<respStmt><resp>transcribed by</resp><name>Editor</name></respStmt></titleStmt>
<editionStmt><edition>0.4.0</edition></editionStmt>
<publicationStmt><publisher>{PUBLISHER}</publisher><availability status="free">
<licence target="{RIGHTS}">CC BY-SA 4.0</licence></availability></publicationStmt>
<sourceDesc><bibl>Example edition</bibl></sourceDesc></fileDesc></teiHeader>
<text><body><p>كِتاب نص <note>مُلاحَظة</note> <choice><sic>علم</sic><corr>عِلم</corr></choice></p></body></text></TEI>"""


class CorpusTest(unittest.TestCase):
    def test_metadata_and_vocalization(self):
        m = metadata("Test_Book_ar.xml", TEI.encode())
        self.assertEqual(m["coverage"], {"arabic_words": 3, "marked_words": 1})
        r = records([m])[0]
        self.assertEqual(r["variants"]["tier"], "B")
        self.assertEqual(r["variants"]["licence"], LICENSE)
        self.assertEqual(r["sources"]["contributors"], [{"role": "transcribed by", "names": ["Editor"]}])

    def test_matching_editions_and_merge_conflict(self):
        ar = metadata("Test_Book_ar.xml", TEI.encode())
        la = metadata("Test_Book_la.xml", TEI.encode())
        rows = records([ar, la])
        self.assertEqual(rows[0]["works"], rows[1]["works"])
        self.assertNotEqual(rows[0]["sources"]["id"], rows[1]["sources"]["id"])
        tables, manifest = {k: {} for k in TABLES}, {}
        merge(tables, manifest, rows)
        merge(tables, manifest, rows)
        self.assertEqual(len(manifest), 2)
        rows[0] = {**rows[0], "variants": {**rows[0]["variants"], "bytes": 1}}
        with self.assertRaises(ValueError):
            merge(tables, manifest, rows)

    def test_rights_and_path_fail_closed(self):
        for name, text in [("Test_Book_ar.xml", TEI.replace(RIGHTS, "https://creativecommons.org/licenses/by-nc-nd/4.0/")),
                           ("../Test_Book_ar.xml", TEI),
                           ("Test_Book_ar.xml", "<!DOCTYPE TEI>" + TEI)]:
            with self.subTest(name=name), self.assertRaises(ValueError):
                metadata(name, text.encode())


if __name__ == "__main__":
    unittest.main()
