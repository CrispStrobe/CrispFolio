import json,unittest
from pathlib import Path
from unittest.mock import patch
from otzar_wikisource import extract,reviewed_page,payload,fetch_payload
from otzar_publish import validate
ROOT=Path(__file__).parent

class SelectedSourceTest(unittest.TestCase):
    def test_exact_heading_and_proofread_partition(self):
        text='<div><p>Navigation</p><div class="mw-heading"><h2>One</h2></div><p>Selected text</p><h2>Two</h2><p>Other text</p></div>'
        self.assertEqual(extract(text,{"kind":"heading","value":"One"}),["Selected text"])
        with self.assertRaises(ValueError):extract(text,{"kind":"heading","value":"Missing"})
        text='<div><div class="ws-noexport">Navigation</div><div class="prp-pages-output"><p>Translation</p></div><div class="prp-pages-output"><p>Scholarly note</p></div></div>'
        self.assertEqual(extract(text,{"kind":"proofread-transclusion","value":"text"}),["Translation"])
        self.assertEqual(extract(text,{"kind":"proofread-transclusion","value":"notes"}),["Scholarly note"])
        with self.assertRaises(ValueError):extract(text.replace("prp-pages-output","other",1),{"kind":"proofread-transclusion","value":"text"})

    def test_legacy_defaults_and_dedup_fetch(self):
        text='<div><div class="prp-pages-output"><p>'+('Translation '*25)+'</p></div><div class="prp-pages-output"><p>Scholarly note text</p></div></div>'
        p={"title":"Test","revid":1,"text":text}
        r={"title":"Test","heTitle":"Test","language":"en","wiki_host":"en.wikisource.org","version":"Test","source_url":"https://en.wikisource.org","credit":"credit"}
        r["pages"]=[reviewed_page(p,k,r["wiki_host"],"en",{"kind":"proofread-transclusion","value":v})[0] for k,v in (("Main","text"),("Notes","notes"))]
        with patch("otzar_wikisource.source_page",return_value=p) as fetch:
            self.assertEqual(fetch_payload(r),payload(r,[p,p]))
            fetch.assert_called_once_with("Test",1,"en.wikisource.org")
        with self.assertRaises(ValueError):reviewed_page(p,"Main","evil.example","en")

    def test_real_registries(self):
        data=json.loads((ROOT/"otzar_section_editions.json").read_bytes())
        self.assertEqual(len(data["works"]),2)
        for r in data["works"]:validate(r)
        self.assertEqual(sum(r["reader_passages"] for r in data["works"]),698)
        self.assertEqual(len(data["rights_holds"]["items"]),1)
        self.assertEqual(data["rights_holds"]["items"][0]["reader_id"],"sefaria-classics.eight-chapters")
