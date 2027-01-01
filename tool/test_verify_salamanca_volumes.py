import unittest
from verify_salamanca_volumes import signature, new_states, receipt


def tei(text):
    return f'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>Header</fileDesc></teiHeader><text><body>{text}</body></text></TEI>'.encode()


class VolumeSignatureTest(unittest.TestCase):
    def test_equal_split(self):
        full, pieces = new_states(), new_states()
        signature(tei("<p>α b</p><p>c d</p>"), full)
        signature(tei("<p>α b</p>"), pieces)
        signature(tei("<p>c d</p>"), pieces)
        self.assertEqual(receipt(full), receipt(pieces))

    def test_missing_or_different(self):
        full, pieces = new_states(), new_states()
        signature(tei("<p>alpha beta</p>"), full)
        signature(tei("<p>alpha</p>"), pieces)
        self.assertNotEqual(receipt(full), receipt(pieces))
