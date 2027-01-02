"""Reading extraction is deterministic, and unknown editorial choices fail closed."""
import unittest
import xml.etree.ElementTree as ET
from prepare_excerpt_comparability import reading, verified, windows

NS='xmlns="http://www.tei-c.org/ns/1.0"'


class PrepareExcerptTest(unittest.TestCase):
    def test_choice_and_nonreading_markup(self):
        node=ET.fromstring(f'<div {NS}><p>one <choice><sic>wrng</sic><corr>right</corr></choice> <note>not text</note> <choice><abbr>ab</abbr><expan>expanded</expan></choice></p><p><gap/> two <del>deleted</del> three</p></div>')
        self.assertEqual(' '.join(reading(node).split()),'one right expanded two three')
    def test_unknown_choice_and_tag(self):
        with self.assertRaises(ValueError):
            reading(ET.fromstring(f'<choice {NS}><orig>a</orig><reg>b</reg></choice>'))
        with self.assertRaises(ValueError):
            reading(ET.fromstring(f'<app {NS}><lem>a</lem><rdg>b</rdg></app>'))
    def test_hash_before_parse(self):
        with self.assertRaisesRegex(ValueError,"Unverified witness"):
            verified(b'not XML',7,'0'*64)


if __name__=="__main__":unittest.main()
