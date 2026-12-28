import unittest
from xml.etree import ElementTree as ET
import mirror_ref_transcriptions as imp

HEADER = '''F065: Büchlein der ewigen Weisheit   Diplomatischer Lesetext
+H
text-author: Heinrich Seuse
library-shelfmark: ms. 2929
@H
F065-082v,01  Daz ſtuͦnt
hier
F065-082v,01  ſunder
Referenzkorpus Frühneuhochdeutsch 1.0.1 (https://linguistics.rub.de/ref/) 1
\fF065: Büchlein der ewigen Weisheit   Diplomatischer Lesetext
wîsheit
F065-082v,02  endet [… ]
Referenzkorpus Frühneuhochdeutsch 1.0.1 (https://linguistics.rub.de/ref/) 2
\f'''

class ReF(unittest.TestCase):
    def test_exact_blocks_and_duplicates(self):
        title, meta, blocks, pages=imp.parse('F065',HEADER)
        self.assertEqual(pages,2)
        self.assertEqual(blocks,[('F065-082v,01','Daz ſtuͦnt hier'),('F065-082v,01','ſunder wîsheit'),('F065-082v,02','endet [… ]')])
        row,raw=imp.audited('F065',b'%PDF-test',HEADER)
        root=ET.fromstring(raw)
        ps=root.findall('.//{'+imp.TEI+'}body/{'+imp.TEI+'}p')
        self.assertEqual([x.get('n') for x in ps],['F065-082v,01','F065-082v,01~2','F065-082v,02'])
        self.assertEqual(row['duplicates'],1)
        self.assertEqual(row['tier'],'B')
        self.assertEqual(row['sha256'],imp.sha(raw))

    def test_multpage_metadata(self):
        text=HEADER.replace('library-shelfmark: ms. 2929\n','Referenzkorpus Frühneuhochdeutsch 1.0.1 (https://linguistics.rub.de/ref/) 1\n\fF065: Büchlein der ewigen Weisheit   Diplomatischer Lesetext\nlibrary-shelfmark: ms. 2929\n')
        self.assertEqual(imp.parse('F065',text)[3],3)

    def test_fail_wrong_grant_identity_or_missing_block(self):
        imp.check_rights(b'<a rel="license" href="http://creativecommons.org/licenses/by-sa/4.0/">CC</a>')
        for f in [lambda:imp.check_rights(b'<a rel="license" href="https://creativecommons.org/licenses/by-nc/4.0/">CC</a>'),
                  lambda:imp.parse('F268',HEADER),
                  lambda:imp.parse('F065',HEADER.replace('F065-082v,01  Daz','unexpected Daz')),
                  lambda:imp.extract_pdf(b'not a PDF')]:
            with self.assertRaises(ValueError):f()

    def test_registry(self):
        import json
        rows=json.loads(imp.REGISTRY.read_text())['editions']
        self.assertEqual(set(imp.AUTHORS),{x['id'] for x in rows})
        self.assertEqual(len({x['path'] for x in rows}),17)
        self.assertTrue(all(x['blocks']>0 and x['tier']=='B' for x in rows))

if __name__=='__main__':unittest.main()
