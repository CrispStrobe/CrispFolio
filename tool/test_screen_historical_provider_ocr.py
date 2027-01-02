import unittest
from screen_historical_provider_ocr import parse, page_records

SCAN = b'<book><pageData><page leafNum="0"><addToAccessFormats>false</addToAccessFormats></page><page leafNum="1"/><page leafNum="2"/></pageData></book>'


class ProviderOcrTest(unittest.TestCase):
    def test_explicit_access_leaf_mapping(self):
        raw = b'<DJVUXML><BODY><OBJECT><LINE><WORD>One</WORD><WORD>two</WORD></LINE></OBJECT><OBJECT><LINE><WORD>Three</WORD></LINE></OBJECT></BODY></DJVUXML>'
        records, excluded = page_records(parse(raw), parse(SCAN), "de")
        self.assertEqual(excluded, [0])
        self.assertEqual([r["leaf"] for r in records], [1, 2])
        self.assertEqual([r["text"] for r in records], ["One two", "Three"])

    def test_mismatch_and_unmapped_word_held(self):
        with self.assertRaises(ValueError):
            page_records(parse(b'<DJVUXML><OBJECT/></DJVUXML>'), parse(SCAN), "de")
        with self.assertRaises(ValueError):
            page_records(parse(b'<DJVUXML><OBJECT><WORD>stray</WORD></OBJECT><OBJECT/></DJVUXML>'), parse(SCAN), "de")

    def test_entity_held(self):
        with self.assertRaises(ValueError):
            parse(b'<!DOCTYPE x [<!ENTITY a "unsafe">]><x>&a;</x>')


if __name__ == "__main__":
    unittest.main()
