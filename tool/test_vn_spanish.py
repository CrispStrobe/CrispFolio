import copy
import json
import tempfile
from pathlib import Path
import unittest
from mirror_vn_spanish import REGISTRY, LICENCE, body, parsed, source_pin, record, restore
from vn_spanish_index import rows


class SpanishWikisourceTest(unittest.TestCase):
    def test_receipt(self):
        works=json.loads(REGISTRY.read_bytes())['works']
        self.assertEqual(len(works),9)
        self.assertEqual(sum(len(w['pages']) for w in works),57)
        for w in works:
            self.assertGreaterEqual(w['comparison']['reference_token_coverage'],.99)
            self.assertEqual(record(w)['variants']['tier'],'B')
            self.assertEqual(w['licence'],LICENCE)
            self.assertTrue(w['source_url'].endswith(str(w['main']['revid'])))

    def test_standalone(self):
        raw="{{encabezado|autor=Platón|traductor=Patricio de Azcárate Corral}}\n\n'''A:''' Uno<ref>Nota</ref>.\n\n[[Categoría:Obras]]"
        p,notes=body(raw)
        self.assertEqual(p,[['A: Uno',0,'.']]);self.assertEqual(notes,['Nota'])
        with self.assertRaises(ValueError):body(raw.replace('Uno','{{unknown|Uno}}'))
        with self.assertRaises(ValueError):body(raw.replace('Patricio de Azcárate Corral','Desconocido'))

    def test_page(self):
        raw='<noinclude><pagequality level="3" user="x" /></noinclude>{{c|A.|clase=dialogo}}\n\nTexto.'
        self.assertEqual(body(raw,page=True),([['A.'],['Texto.']],[]))
        with self.assertRaises(ValueError):body(raw.replace('level="3"','level="1"'),page=True)

    def test_no_pin_no_offer_and_restore_fail_closed(self):
        with tempfile.TemporaryDirectory() as name:
            root=Path(name);self.assertEqual(list(rows(root)),[])
            tables={k:{} for k in ('authors','works','sources','variants')}
            self.assertEqual(restore(root,tables),0)
            r=json.loads(REGISTRY.read_bytes())['works'][0]
            loc=root/record(r)['variants']['path'];loc.parent.mkdir(parents=True);loc.write_bytes(b'wrong')
            with self.assertRaises(ValueError):restore(root,tables)


if __name__=='__main__':unittest.main()
