import json
import unittest
from io import BytesIO
import zipfile
import mirror_zwingli_oll as m

class TestZwingli(unittest.TestCase):
    def test_explicit_scope_and_edition(self):
        rows=json.loads(m.REGISTRY.read_text())['editions']
        self.assertEqual(len(rows),5)
        self.assertEqual({e['id'] for e in rows},set(m.SPECS))
        self.assertEqual(sum(e['paragraphs'] for e in rows),368)
        self.assertEqual(sum(e['articles'] for e in rows),67)
        self.assertEqual(sum(e['author_id']=='huldrych-zwingli' for e in rows),2)
        self.assertTrue(all(e['tier']=='A' and e['licence']=='LicenseRef-Public-Domain' for e in rows))
        self.assertEqual(len({e['path'] for e in rows}),5)

    def test_fail_without_pd_declaration(self):
        out=BytesIO()
        with zipfile.ZipFile(out,'w') as z:
            z.writestr('mimetype','application/epub+zip')
            z.writestr('toc.html','<h3>Copyright:</h3><p>All rights reserved.</p>')
        with self.assertRaisesRegex(ValueError,'PD declaration'):m.extract(out.getvalue())

    def test_article_numbering(self):
        self.assertEqual([m.roman(n) for n in (1,9,16,40,49,67)],['I','IX','XVI','XL','XLIX','LXVII'])

if __name__=='__main__':unittest.main()
