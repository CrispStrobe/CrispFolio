import json
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET

from generate_vn_links import generate, DEST, column
from prepare_vn_commentaries import hayduck_slices, taylor_slice, Q, checked

HERE=Path(__file__).resolve().parent


class CommentaryTest(unittest.TestCase):
    def test_inventory_and_generated_links(self):
        data=json.loads((HERE/'vn_commentary_inventory.json').read_text())
        self.assertEqual(len(data['works']),21)
        self.assertEqual(sum(bool(x['existing_vn_hf']) for x in data['works']),9)
        self.assertEqual(sum(len(x['links']) for x in data['works']),531)
        self.assertEqual(len({x['slug'] for x in data['works']}),21)
        self.assertEqual(DEST.read_text(),generate(data))
        with self.assertRaises(ValueError):
            column('402c5',False)

    def test_hayduck_exact_chapters_only(self):
        chapters=''.join(f'<div n="{n}"><p>Greek {n}<pb n="{n*3}"/></p></div>' for n in range(1,15))
        raw=f'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><licence target="https://creativecommons.org/licenses/by-sa/4.0/"/></teiHeader><text><body><div>{chapters}</div></body></text></TEI>'.encode()
        slices=list(hayduck_slices(raw))
        self.assertEqual([x[0]['books'] for x in slices], [list(range(1,6)),list(range(6,15))])
        for meta, text in slices:
            tree=ET.fromstring(text)
            parts=tree.find(f'.//{Q("body")}/{Q("div")}')
            self.assertEqual([int(x.get('n')) for x in parts],meta['books'])
            self.assertEqual([int(x.get('n')) for x in parts.iter(Q('pb'))],[n*3 for n in meta['books']])
        with self.assertRaises(ValueError):
            list(hayduck_slices(raw.replace(b'by-sa/4.0/',b'by-nd/4.0/')))

    def test_taylor_excludes_other_dialogues_and_preserves_notes(self):
        raw='''## Additional Notes on the Parmenides
Excluded.
## Additional Notes on the Cratylus
Historical text²⁶.
Next paragraph²⁷.
## Notes
[25] Excluded.
[26] First note
Continuation.
[27] Second note.
'''.encode()
        meta,data=taylor_slice(raw)
        self.assertEqual(meta['notes'],2)
        text=data.decode()
        self.assertIn('Continuation.',text)
        self.assertNotIn('Excluded.',text)
        self.assertNotIn('[25]',text)
        with self.assertRaises(ValueError):
            taylor_slice(raw.replace(b'[27]',b'[28]'))

    def test_digest_gate(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp)/'wrong'
            path.write_bytes(b'wrong')
            with self.assertRaises(ValueError):
                checked(path,'a'*64)
