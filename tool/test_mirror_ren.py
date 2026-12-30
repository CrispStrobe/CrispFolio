import json,unittest,xml.etree.ElementTree as ET
from mirror_ren import read_html,check_record,AUDIT,NS

class RenReadingTests(unittest.TestCase):
    def test_exact_line_and_notes(self):
        raw=b'''<!DOCTYPE html><html xmlns="http://www.w3.org/1999/xhtml"><head><title>Witness</title></head><body><header/><table><tbody><tr><td>1r,01</td><td>de <em>n</em> <strong>wort</strong><a class="footnote-ref" href="#fn1" id="fnref1"><sup>1</sup></a> <del>old</del></td></tr></tbody></table><section class="footnotes"><ol><li id="fn1"><p>unclear<a class="footnote-back" href="#fnref1">back</a></p></li></ol></section></body></html>'''
        e=dict(html_title='Witness',title='Witness',author='Anonymous',notes='Folio 1r',edition_url='https://doi.org/10.25592/uhhfdm.9195',credit='ReN-Team')
        data,n,count,digest=read_html(raw,e)
        r=ET.fromstring(data);p=r.find('.//'+NS+'body/'+NS+'p');self.assertEqual(p.get('n'),'1r,01');self.assertEqual(p.findtext(NS+'ex'),'n');self.assertEqual(p.findtext(NS+'note'),'unclear');self.assertEqual(p.findtext(NS+'del'),'old');self.assertEqual(n,1);self.assertEqual(count,4)
        with self.assertRaises(ValueError):read_html(raw.replace(b'id="fn1"',b'id="fn2"'),e)
        with self.assertRaises(ValueError):read_html(raw.replace(b'<em>n</em>',b'<i>n</i>'),e)
    def test_audit(self):
        a=json.loads(AUDIT.read_text());e=a['editions'];self.assertEqual(len(e),80);self.assertEqual(len(e)+len(a['held']),235)
        for k in ('id','path','source_sha256','uncompressed_sha256','reading_sha256'):
            self.assertEqual(len({x[k] for x in e}),80)
        self.assertTrue(all(x['decision']=='publish-tier-a' and x['licence']=='CC-BY-4.0' and x['language']=='gml' and x['metadata']['base_for_transcription']=='Handschrift/Druck' and x['metadata']['extract'] for x in e))
if __name__=='__main__':unittest.main()
