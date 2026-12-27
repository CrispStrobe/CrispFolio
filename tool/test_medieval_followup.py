import unittest
from mirror_medieval_followup import scta_sections, scta, berlin, NCSA, BYSA, ZERO, sha


def doc(grant, label, content='Verbum'):
    return f'<TEI><teiHeader><fileDesc><titleStmt><title>{label}</title></titleStmt><publicationStmt><ref target="{grant}/"/></publicationStmt></fileDesc></teiHeader><text><body><p xml:id="{label}">{content}</p></body></text></TEI>'


class FollowupTests(unittest.TestCase):
    def test_scta_split_rejects_nd_and_preserves_ids(self):
        raw = ('<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">' + doc(NCSA, 'safe') + doc(BYSA, 'share') +
               doc('https://creativecommons.org/licenses/by-nc-nd/4.0', 'held', 'Excluded') + '</teiCorpus>').encode()
        groups, held = scta_sections(raw)
        self.assertEqual({k:len(v) for k,v in groups.items()}, {NCSA:1, BYSA:1})
        self.assertEqual(held, ['held'])
        meta = dict(id='sample', author_id='author', author='Author', title='Title', url='https://scta.info/api/corpus/v1/texts/sample?format=xml', bytes=len(raw), sha256=sha(raw), coverage={NCSA:1,BYSA:1}, held=held)
        rows = scta(meta, raw, {'sample'})
        self.assertEqual([r[1]['licence'] for r in rows], ['CC-BY-NC-SA-4.0','CC-BY-SA-4.0'])
        self.assertTrue(all(b'Excluded' not in r[2] for r in rows))
        with self.assertRaises(ValueError):
            scta(meta, raw, set())

    def test_berlin_placeholder_must_be_empty(self):
        raw = (f'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><ref target="{ZERO}/"/><msIdentifier><idno>Sample</idno></msIdentifier></teiHeader><sourceDoc><surface><line><w>verbum</w></line></surface><surface/></sourceDoc></TEI>').encode()
        meta = dict(author_id='anonymous',author='Anonymous',work='sample',source='faithful-transcriptions',title='Title',edition='Sample',year='2021',credit='CC0',source_url='https://lab.sbb.berlin/',rights_uri=ZERO+'/',url='https://labcontent.sbb.berlin/sample.xml',language='la',identifiers=['Sample'],pages=1,placeholder=True,bytes=len(raw),sha256=sha(raw))
        self.assertEqual(berlin(meta,raw)[0][2],raw)
        with self.assertRaises(ValueError):
            berlin(dict(meta,placeholder=False),raw)

    def test_receipt_requires_independent_verification(self):
        from integrate_medieval_followup import verified_batches
        rev = 'a'*40
        receipt = 'audit/medieval_'+'b'*64+'.json'
        log = f'Receipt: {receipt}\nVerified HF revision: {rev}\n'
        self.assertEqual(list(verified_batches(log)), [])
        self.assertEqual(list(verified_batches(log+f'Independent verification passed 2 {rev}')), [(rev,receipt,2)])
        with self.assertRaises(ValueError):
            list(verified_batches(log+'Independent verification passed 2 '+'c'*40))

    def test_receipt_cannot_add_changed_berlin_data(self):
        import json
        from integrate_medieval_followup import checked_batch
        registry = {'blb':{'candidates':[]},'scta':[], 'berlin':[dict(work='berlin-sbb-demo-excerpts',author='Anonymous',title='Title',edition='Shelf',url='https://labcontent.sbb.berlin/demo.xml',sha256='a'*64,bytes=100)]}
        v = dict(author='anonymous',work='berlin-sbb-demo-excerpts',source='faithful-transcriptions',variant='la-tei',format='xml',path='authors/anonymous/works/berlin-sbb-demo-excerpts/faithful-transcriptions/la-tei.xml',language='la',licence='CC0-1.0',tier='A',sha256='a'*64,bytes=100,credit='CC0',notes='Partial')
        def make():
            data = json.dumps({'registry':registry,'published':[v]}).encode()
            return checked_batch(registry,'b'*40,'audit/medieval_'+sha(data)+'.json',1,data)
        self.assertEqual(make()['files'][0]['id'],'medieval-tei.berlin-demo')
        v['sha256']='c'*64
        with self.assertRaises(ValueError):
            make()
