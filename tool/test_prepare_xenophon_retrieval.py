"""Synthetic XML checks: no edition text in tests."""
import unittest
import xml.etree.ElementTree as ET
from prepare_xenophon_retrieval import reading


class PrepareXenophonTest(unittest.TestCase):
    def test_reading_selects_corrected_form_and_omits_apparatus(self):
        xml = '<p xmlns="http://www.tei-c.org/ns/1.0">one <del>deleted</del><choice><sic>bad</sic><corr>good</corr></choice><note>note<gloss>skip</gloss></note> <add>added</add> <sic>printed</sic></p>'
        self.assertEqual(" ".join(reading(ET.fromstring(xml)).split()), "one good added printed")

    def test_fail_closed_on_unreviewed_content(self):
        for xml in ('<p><gap/></p>', '<choice><orig>x</orig><reg>y</reg></choice>', '<p><unknown/></p>'):
            with self.assertRaises(ValueError):
                reading(ET.fromstring(xml))


if __name__ == "__main__":
    unittest.main()
