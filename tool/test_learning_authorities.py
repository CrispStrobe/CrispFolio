"""Small synthetic witnesses for the numbered register."""
import unittest
from build_learning_authorities import register


class AuthorityTests(unittest.TestCase):
    def test_only_direct_unique_identifiers_agreed_by_all_sources(self):
        xml = """<entries>
<entry strongs="1"><greek unicode="ἄλφα"/><strongs_derivation>from <strongsref language="GREEK" strongs="2"/>;</strongs_derivation></entry>
<entry strongs="2"><greek unicode="βῆτα"/></entry></entries>"""
        dictionary = '<d><entry n="ἄλφα | 0001"/><entry n="βῆτα | 0002"/></d>'
        tokens = 'lemma\tstrong\nἄλφα\t1\nβῆτα\t2\n'
        self.assertEqual(list(register(xml, dictionary, tokens)), ["G0001 ἄλφα G0002 βῆτα 2"])
        for x, d, m in [
            (xml, dictionary, tokens + 'βῆτα\t3\n'),
            (xml, dictionary, tokens + 'γ\t1\n'),
            (xml, dictionary.replace('</d>', '<entry n="γ | 0001"/></d>'), tokens),
            (xml.replace("from", "probably from"), dictionary, tokens),
            (xml.replace("GREEK", "HEBREW"), dictionary, tokens),
        ]:
            self.assertEqual(list(register(x, d, m)), [])
