"""Offline publication invariants for the reviewed historical additions."""
from collections import Counter
import json
import unittest

import publish_author_witnesses as pub


class AuthorWitnessTests(unittest.TestCase):
    def test_review(self):
        audit=json.loads(pub.AUDIT.read_text())
        gams=audit['gams']
        ids=set(sum(gams['contexts'].values(),[]))
        self.assertEqual(len(ids),139)
        self.assertEqual(len(gams['metadata_only']),82)
        self.assertEqual(set(gams['letters']),ids-set(gams['metadata_only']))
        rows=audit['entries']
        self.assertEqual(len({x['path'] for x in rows}),len(rows))
        self.assertEqual(len({x['id'] for x in rows}),len(rows))
        groups=Counter()
        for x in rows:
            group=x['id'].split('.')[0]
            groups[group]+=1
            self.assertEqual(x['licence'],pub.GRANTS[group])
            for k in ['source_sha256','sha256','metadata_sha256']:
                self.assertRegex(x[k],r'^[a-f0-9]{64}$')
            if group=='author-expansion':
                self.assertIn(x['id'].split('letter-')[1],gams['letters'])
                self.assertEqual(x['source_sha256'],x['sha256'])
        self.assertEqual(groups,{'scta':4,'author-expansion':57,'historical-author-ocr':14,'hammer-readings':5,
                                 'rem-readings':23,'medieval-readings':1,'swiss-readings':40})

    def test_reject_licence_changes_and_bad_sequence(self):
        rem=pub.rem_tauler
        rem.check_rights(f'<a href="{rem.RIGHTS}" rel="license">'.encode())
        for grant in ('',rem.RIGHTS.replace('by-sa','by-nd')):
            with self.assertRaises(ValueError):
                rem.check_rights(f'<a href="{grant}" rel="license">'.encode())
        with self.assertRaises(ValueError):
            rem.parse('M340','norm',['incorrect title'])

    def test_changed_tier_content_or_duplicate(self):
        meta=dict(author_id='author',author='Author',work='work',source='historical',
                  title='Title',edition='Edition',credit='Translator',source_url='https://example.org',
                  rights_uri='https://creativecommons.org/publicdomain/mark/1.0/',language='de',year='1850',
                  licence=pub.PD,tier='A',notes='Note',download_url='https://example.org/text',quality='raw-ocr')
        row=pub.convert('historical-author-ocr',(meta,b'text'))
        self.assertEqual(len(pub.reviewed([row])),1)
        for rows in ([row,row],[(row[0],row[1],b'edit')],[(row[0],dict(row[1],tier='B'),row[2])]):
            with self.assertRaises(ValueError):
                pub.reviewed(rows)

    def test_missing_public_domain_statement(self):
        with self.assertRaisesRegex(ValueError,'public domain'):
            pub.hammer_readings.extract('31713',b'',b'/ebooks/31713')


if __name__=='__main__':
    unittest.main()
