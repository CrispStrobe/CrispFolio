import json,unittest
from pathlib import Path
from otzar_biur_stage import SELECT
from otzar_wikisource import extract
from otzar_publish import validate
from otzar_coverage_reader import classify
ROOT=Path(__file__).parent
class BiurTest(unittest.TestCase):
    def test_exact_navigation_selection(self):
        nav='<div>►| ביאור הלכה • על שולחן ערוך אורח חיים ג |◄</div>'
        self.assertEqual(extract('<div>'+nav+'<p>Text</p></div>',SELECT),['Text'])
        with self.assertRaisesRegex(ValueError,'empty rendered transcription'):extract('<div>'+nav+'</div>',SELECT)
        with self.assertRaisesRegex(ValueError,'unreviewed leading navigation'):extract('<div><p>Text</p></div>',SELECT)
    def test_registry(self):
        d=json.loads((ROOT/'otzar_biur_editions.json').read_bytes());r=d['works'][0]
        validate(r);self.assertEqual(len(r['pages']),524);self.assertEqual(len(d['navigation_only']),2);self.assertEqual(r['reader_passages'],5338)
        self.assertEqual(r['pointing']['hebrew_script_words'],472513)
        self.assertTrue(all(p['selection']==SELECT for p in r['pages']))
        self.assertFalse({x['title'] for x in d['navigation_only']} & {x['title'] for x in r['pages']})
    def test_coverage_precedence(self):
        self.assertEqual(classify('x',{'x'},{'x'},{'x'}),'held')
        self.assertEqual(classify('x',{'x'},{'x'},set()),'exact HF catalog')
        self.assertEqual(classify('x',set(),{'x'},set()),'direct reader only')
        self.assertEqual(classify('x',set(),set(),set()),'unreconciled')
