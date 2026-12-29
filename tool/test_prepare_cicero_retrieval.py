import unittest
import xml.etree.ElementTree as ET

from prepare_cicero_retrieval import reading, sections

NS = "http://www.tei-c.org/ns/1.0"


class CiceroReferences(unittest.TestCase):
    def fixture(self, grant="https://creativecommons.org/licenses/by-sa/4.0/", last=104):
        body = "".join(f'<div subtype="section" n="{i}"><p>Text <note>omit</note> here.</p></div>'
                       for i in range(1, last + 1))
        return ET.fromstring(f'<TEI xmlns="{NS}"><teiHeader><licence target="{grant}"/></teiHeader>'
                             '<text><body><div type="edition" n="urn:cts:latinLit:phi0474.phi052.perseus-lat2">'
                             + body + '</div></body></text></TEI>')

    def test_strict_grant_and_census(self):
        rows = sections(self.fixture(), "phi0474.phi052.perseus-lat2.xml")
        self.assertEqual(list(rows), list(range(1, 105)))
        self.assertEqual(rows[1], "Text here.")
        for root in (self.fixture(grant="unknown"), self.fixture(last=103)):
            with self.assertRaises(ValueError):
                sections(root, "phi0474.phi052.perseus-lat2.xml")

    def test_duplicate_section_and_wrong_edition_fail(self):
        root = self.fixture()
        root.find(".//{*}div[@n='2']").set("n", "1")
        with self.assertRaises(ValueError):
            sections(root, "phi0474.phi052.perseus-lat2.xml")
        with self.assertRaises(ValueError):
            sections(self.fixture(), "phi0474.phi052.perseus-eng2.xml")

    def test_notes_and_labels_not_text_and_unknown_tag_rejected(self):
        el = ET.fromstring("<p>A<note>hidden</note> <label>speaker</label><reg>word</reg> <quote>citation</quote>.</p>")
        self.assertEqual(" ".join(reading(el).split()), "A word citation .")
        with self.assertRaises(ValueError):
            reading(ET.fromstring("<p>unexpected <app>reading</app></p>"))


if __name__ == "__main__":
    unittest.main()
