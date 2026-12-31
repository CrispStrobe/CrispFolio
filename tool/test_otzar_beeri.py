import json,unittest
from pathlib import Path
from unittest.mock import patch
from otzar_beeri import select,validate_row,lines
from otzar_wikisource import _parse_html,_StdHTMLBuilder
from otzar_publish import validate
REG=Path(__file__).with_name("otzar_beeri_editions.json")
class BeeriTalmudTests(unittest.TestCase):
    def test_registered_source_chapters_and_grants(self):
        rows=json.loads(REG.read_bytes())["works"]
        self.assertEqual(sum(len(r["pages"]) for r in rows),16)
        for r in rows:
            validate(r)
            self.assertEqual(r["tier"],"B")
            broken=json.loads(json.dumps(r))
            broken["source_structure"]["file_grants"][0]["page"]="wrong"
            with self.assertRaises(ValueError):validate_row(broken)
            broken=json.loads(json.dumps(r));broken["pages"][0]["key"]="99"
            with self.assertRaises(ValueError):validate_row(broken)
    def test_navigation_and_blank_line_segmentation(self):
        s=dict(kind="beeri-talmud",talmud="בבלי",tractate="ברכות",chapter=1,file="File:test.pdf")
        a='<div><div class="poem"><p>תלמוד בבלי, סדר זרעים<br>מסכת ברכות, פרק ראשון<br>פרק זה בתלמוד הירושלמי<br></p></div></div>'
        b='<div><div class="poem"><p>'+'<br><br>'.join('מילים '+str(i) for i in range(10))+'</p></div></div>'
        html='<div><figure><a href="/wiki/קובץ:test.pdf">PDF</a></figure>'+a+'<div class="mw-heading"><h2>משנה ברכות א,א</h2></div>'+b+'</div>'
        want=['משנה ברכות א,א מילים 0']+['מילים '+str(i) for i in range(1,10)]
        self.assertEqual(select(html,s),want)
        parser=_StdHTMLBuilder();parser.feed(html)
        with patch("otzar_beeri._parse_html",return_value=parser.root.children[0]):
            self.assertEqual(select(html,s),want)
        with self.assertRaises(ValueError):select(html.replace("test.pdf","other.pdf"),s)
    def test_inline_verse_marker_tail(self):
        node=_parse_html('<div><div class="poem"><p>ראשון</p><div id="ב,יא"></div>טקסט אחרי העוגן<br><p>אחרון</p></div></div>')
        self.assertEqual([x for x in lines(node) if x],["ראשון","[ב,יא]","טקסט אחרי העוגן","אחרון"])
if __name__=="__main__":unittest.main()
