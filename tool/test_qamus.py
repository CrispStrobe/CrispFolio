from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from xml.etree import ElementTree as ET

from dictionary_tei import write_tei
from qamus import article, entries, SECTIONS


class QamusTest(unittest.TestCase):
    def test_exact_lemma_with_distinct_root_and_no_automatic_translation(self):
        item = ET.fromstring("""<lexical_entry><lemma>كَتَبَ</lemma><root>ك ت ب</root>
        <pos>Verb</pos><plain_text>كَتَبَ.</plain_text>
        <lemma_translate value="unverified"/></lexical_entry>""")
        row = article(item, 110, "fixture.xml", 9)
        self.assertEqual(row[1], "كَتَبَ")
        self.assertIn("ك ت ب", row[2])
        self.assertIn("ILC-110", row[2])
        self.assertIn("CC BY-SA 4.0", row[2])
        self.assertNotIn("unverified", row[2])
        item.find("lemma").text = "null"
        self.assertIsNone(article(item, 110, "fixture.xml", 10))

    def test_changed_archive_leaves_no_dictionary(self):
        with TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder / f"{min(SECTIONS)}.zip").write_bytes(b"changed")
            target = folder / "test.xml"
            with self.assertRaisesRegex(ValueError, "Unexpected"):
                write_tei(target, "ar", entries(folder, {}))
            self.assertFalse(target.exists())
