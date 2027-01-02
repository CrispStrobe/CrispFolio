from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from xml.etree import ElementTree as ET

from dictionary_tei import write_tei
from qamus import aligned, article, entries, expanded_sections, SECTIONS, structured_entry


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

    def test_expanded_preserves_pins_and_separates_credit(self):
        sections = expanded_sections()
        self.assertEqual(set(sections), {98, 101, *range(105, 129)})
        for key in SECTIONS:
            self.assertEqual(sections[key], SECTIONS[key])
        row = structured_entry("ILC-98 #1", "نبأ", ("noun", "ن ب ء", "خبر"), "ar")
        item = ET.fromstring(row)
        self.assertEqual(item.findtext("gramGrp/gram[@type='root']"), "ن ب ء")
        self.assertEqual(item.findtext("sense/def"), "خبر")
        self.assertIn("CC BY-SA", item.findtext("sense/note"))

    def test_examples_are_not_root_evidence(self):
        self.assertTrue(aligned("كِتاب", "ك ت ب", "الكِتابُ: ما يُكْتَبُ فيه"))
        self.assertTrue(aligned("مَدَّ", "م د د", "مَدَّ"))
        self.assertTrue(aligned("نَبَأ", "ن ب ء", "النَّبَأُ"))
        self.assertFalse(aligned("كتاب", "ب و ب", "باباتُ الكتاب"))
        self.assertFalse(aligned("نبيّ", "د ع و", "النبيُّ"))
        self.assertFalse(aligned("علم", "ع ل م", "زاد في العلم"))
