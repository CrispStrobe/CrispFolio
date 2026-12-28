import json
import unittest
from chabadtext_export import REQUEST, select, verify


class ExportTests(unittest.TestCase):
    def test_inventory(self):
        manifest = json.loads(REQUEST.read_bytes())
        self.assertEqual(len(select(manifest)), 21)
        self.assertEqual(len(select(manifest, "torat-chaim")), 12)
        self.assertEqual(len(select(manifest, "shaarei-orah")), 9)
        with self.assertRaises(ValueError):
            select(manifest, "unknown")

    def test_declaration_and_revision_checks(self):
        page = '<page><title>work</title><revision><id>11</id><text>body</text></revision></page>'
        xml = ('<mediawiki xmlns="http://www.mediawiki.org/xml/export-0.11/">'
               '<siteinfo><base>https://text.chabadpedia.com/index.php</base></siteinfo>'
               +page+'</mediawiki>')
        self.assertNotIn("body", json.dumps(verify(xml.encode(), {"work": 11})))
        for change in (xml.replace(page, ""), xml.replace(page, page*2),
                       xml.replace("11</id>", "12</id>"), xml.replace("text.chabadpedia.com", "example.org"),
                       xml.replace("body", ""), "<!DOCTYPE test>"+xml):
            with self.assertRaises(ValueError):
                verify(change.encode(), {"work": 11})
