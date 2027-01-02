import json
import unittest
import xml.etree.ElementTree as ET

from review_vn_scripture import HERE, NS, book_map, readings, reflow, usfm


class ScriptureTest(unittest.TestCase):
    def test_strong_tags_and_punctuation(self):
        self.assertEqual(usfm('\\id GEN\n\\c 1\n\\p\n\\v 1 \\w The|strong="H01"\\w* word.\n'),
                         ('GEN', {'GEN.1.1': 'The word.'}))
        with self.assertRaises(ValueError):
            usfm('\\id GEN\n\\c 1\n\\v 1 \\unknown text')

    def test_empty_and_repeated_milestones(self):
        def read(n):
            return readings(ET.fromstring(
                f'<TEI xmlns="{NS[1:-1]}"><text><body><div type="translation"><p>'
                f'<milestone unit="verse" n="1:1"/><milestone unit="verse" n="{n}"/>ok'
                '</p></div></body></text></TEI>'), 'GEN')
        self.assertEqual(read('1:2'), {'GEN.1.1': '', 'GEN.1.2': 'ok'})
        with self.assertRaises(ValueError):
            read('1:1')

    def test_reflow_keeps_chapters_separate(self):
        left = {'A.1.1': 'one', 'A.1.2': 'two', 'A.2.1': 'three'}
        right = {'A.1.1': 'one two', 'A.2.2': 'three'}
        self.assertEqual(reflow(left, right), {'A.1.1': ['A.1.1', 'A.1.2'], 'A.2.2': ['A.2.1']})
        self.assertEqual(reflow(left, {'A.1.2': 'two three'}), {})

    def test_reviewed_snapshot(self):
        report = json.loads((HERE / 'review_vn_scripture.json').read_bytes())
        self.assertEqual({slug: r['book'] for slug, r in report.items()}, book_map()[0])
        self.assertTrue(all(r['ordered'] for r in report.values()))
        self.assertEqual(sum(r['verses'] for r in report.values()), 35809)
        self.assertEqual(sum(len(r['empty_vn']) for r in report.values()), 6)
        self.assertEqual(sum(len(r['changed']) for r in report.values()), 1015)
