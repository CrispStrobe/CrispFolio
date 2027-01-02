import unittest
from compare_textor_mgh import compare, pages

def tei(body, textor=False):
    inner='<TEI><text xml:lang="la" type="testo"><body>'+body+'</body></text></TEI>'
    return ('<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">'+inner+'</teiCorpus>' if textor else
        '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>'+body+'</body></text></TEI>').encode()

class PageComparisonTests(unittest.TestCase):
    def test_line_wrap_and_structure(self):
        a=tei('<ab><pb n="(1)"/>sapi-<lb/> entia <app><lem>bona</lem><rdg>mala</rdg></app><note>editor</note>.</ab>')
        b=tei('<pb n="1"/><p><persName>sapientia</persName> bona.</p>',True)
        r=compare(a,b)
        self.assertEqual(r['equal_tokens'],2)
        self.assertEqual(r['identical_pages'],1)
        self.assertEqual(r['textor_markup']['p'],1)
    def test_repeat_page_not_compared(self):
        a=tei('<pb n="1"/>ab<pb n="1"/>cd')
        b=tei('<pb n="1"/>ab cd',True)
        r=compare(a,b)
        self.assertEqual(r['ambiguous_pages'],1)
        self.assertEqual(r.get('compared_pages',0),0)
    def test_reading_differences_not_accuracy(self):
        r=compare(tei('<pb n="1"/>verbum'),tei('<pb n="1"/>verba',True),True)
        self.assertEqual(r['mgh_changed_tokens'],1)
        self.assertEqual(r['textor_changed_tokens'],1)
        self.assertEqual(r['examples'][0]['page'],'1')

if __name__=='__main__': unittest.main()
