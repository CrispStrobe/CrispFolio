import unittest
from audit_unedited_tei import describe


class DraftMetadataTest(unittest.TestCase):
    def test_extract_credits_without_treating_editor_as_author(self):
        data = b'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc><titleStmt><title>History</title><author>Author</author><editor>Translator</editor></titleStmt></fileDesc></teiHeader><text><body><p>ABC DEF</p></body></text></TEI>'
        result = describe(data)
        self.assertEqual(result["authors"][0]["text"], "Author")
        self.assertEqual(result["editors"][0]["text"], "Translator")
        self.assertEqual(result["body_nonspace_characters"], 6)
