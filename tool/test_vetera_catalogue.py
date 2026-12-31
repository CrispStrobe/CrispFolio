import json
from pathlib import Path
import unittest
from unittest.mock import patch
from tempfile import TemporaryDirectory
from types import SimpleNamespace
from urllib.error import HTTPError
from vetera_catalogue import catalogue, parse_export, digest, RIGHTS, review_queue, run
from publish_vetera_library import alignment, record, validated

ROW=dict(slug='test-work',language='es',original_language='la',author='Test Author',author_death=1300)


def fixture(code='CC-BY-4.0',uri='https://creativecommons.org/licenses/by/4.0/',
            basis='own_contribution',credit='Spanish translation by Vetera Novis, from the 1700 print.',
            source='#src-a',lang='es',sid='section-12'):
    target=f' target="{uri}"' if uri else ''
    return f'''<TEI xmlns="http://www.tei-c.org/ns/1.0" xml:lang="es"><teiHeader><fileDesc>
    <titleStmt><author>Test Author</author></titleStmt><publicationStmt><publisher>Vetera Novis</publisher><idno type="slug">test-work</idno><date when="2026-12-28"/><availability><licence n="contributions">mixed</licence></availability></publicationStmt>
    <sourceDesc><listBibl><bibl xml:id="src-a"><title>Test historical edition 1700</title><ptr target="https://example.org/1700"/><availability n="{basis}"><licence{target}>{code}</licence></availability><note type="attribution">{credit}</note></bibl></listBibl></sourceDesc></fileDesc><profileDesc><langUsage><language ident="es"/></langUsage></profileDesc></teiHeader>
    <text><body><div xml:id="{sid}"><head>Capítulo 1</head><div type="translation" xml:lang="{lang}" source="{source}"><p>Un texto.</p></div></div></body></text></TEI>'''.encode()


def mixed_translation():
    second=fixture('CC0-1.0',None,source='#src-b',sid='section-13',
                   credit='Second part by another contributor.')
    bibl=second.split(b'<listBibl>')[1].split(b'</listBibl>')[0].replace(b'src-a',b'src-b')
    body=second.split(b'<body>')[1].split(b'</body>')[0]
    raw=fixture().replace(b'</listBibl>',bibl+b'</listBibl>').replace(b'</body>',body+b'</body>')
    review={'sha256':digest(raw),'components':{'src-a':['CC-BY-4.0',1],'src-b':['CC0-1.0',1]},
            'scope':{'CC-BY-4.0':'Part I','CC0-1.0':'Part II'}}
    return raw,{**ROW,'author_id':'test-author','work_url':'https://example.org','title':'Example',
                'component_review':review,'review':'Checked both components.'}


class TestVeteraCatalogue(unittest.TestCase):
    def test_mixed_translation_requires_pinned_review_and_preserves_credit(self):
        raw,row=mixed_translation()
        self.assertIn('mixed component licences require individual review',parse_export(ROW,raw)['holds'])
        row['metadata']=parse_export(row,raw)
        self.assertEqual(validated(row,raw.replace(b'2026-12-28',b'2026-12-29')),raw)
        src=record(row)['sources']
        self.assertEqual(src['licence'],'CC-BY-4.0')
        self.assertEqual(src['quality'],'provisional-ai-translation')
        self.assertEqual([s['licence_code'] for s in src['rights']['sources']],['CC-BY-4.0','CC0-1.0'])
        self.assertIn('Part I (CC-BY-4.0)',src['credit'])
        self.assertIn('Part II (CC0-1.0)',src['credit'])
        for s in src['rights']['sources']:
            self.assertIn(s['credit'],src['credit'])

    def test_historical_translation_with_credited_additions(self):
        raw,row=mixed_translation()
        raw=raw.replace(b'CC0-1.0',b'public_domain').replace(
            b'own_contribution"><licence>public_domain',b'public_domain_life_70"><licence>public_domain')
        raw=raw.replace(b'Second part by another contributor.',b'Historical edition of 1890.')
        review=row['component_review']
        review['components']['src-b'][0]='public_domain'
        review['scope']['public_domain']=review['scope'].pop('CC0-1.0')
        review['sha256']=digest(raw)
        self.assertTrue(parse_export(ROW,raw)['holds'])
        row['metadata']=parse_export(row,raw)
        self.assertEqual(validated(row,raw),raw)
        src=record(row)['sources']
        self.assertEqual(src['licence'],'CC-BY-4.0')
        self.assertEqual(src['quality'],'mixed-translation-review-required')
        self.assertIn('Part II (public_domain)',src['credit'])
        with self.assertRaises(ValueError):
            parse_export(row,raw.replace(b'1890',b'1891'))

    def test_mixed_review_rejects_drift_other_licences_and_unreferenced_components(self):
        raw,row=mixed_translation()
        review=row['component_review']
        with self.assertRaises(ValueError):
            parse_export(row,raw.replace(b'Un texto',b'Otro texto'))
        for modified in (raw.replace(b'#src-b',b'#src-a'),
                         raw.replace(b'CC0-1.0',b'CC-BY-SA-4.0'),
                         raw.replace(b'Second part by another contributor.',b'')):
            review['sha256']=digest(modified)
            with self.assertRaises(ValueError):
                parse_export(row,modified)
        review['sha256']=digest(raw)
        review['components']['src-a'][1]=2
        with self.assertRaises(ValueError):
            parse_export(row,raw)
    def test_new_run_skips_prior_denials_holds_and_other_inspections(self):
        def work(slug, lang='en'):
            return dict(slug=slug,language=lang,status='candidate')
        states=['access-denied','hold','published-verified','export-error','reviewed-for-publication']
        prior={'rows':[dict(work(s),inspection={'state':s}) for s in states]+
                      [dict(work('under-review'),status='rights-review')]}
        rows=[work(s) for s in states]+[work('under-review'),work('existing'),
              work('elementatio-theologica-proclus','grc'),work('access-denied','pt')]
        self.assertEqual(list(review_queue(rows,prior,{('existing','en')})),[rows[-1]])

    def test_access_denial_is_persisted_before_stopping(self):
        with TemporaryDirectory() as name:
            out=Path(name)
            inputs=out/'source.json'
            inputs.write_text('[]')
            args=SimpleNamespace(output=out,catalogue=inputs,acquire=True,limit=0,delay=0,ca=None)
            rows=[dict(ROW,status='candidate',slug=s) for s in ('one','two')]
            with patch('vetera_catalogue.catalogue',return_value=rows), patch(
                    'vetera_catalogue.fetch',side_effect=HTTPError('',403,'blocked',None,None)) as get:
                run(args)
                logged=json.loads((out/'receipts.jsonl').read_text())
                self.assertEqual((logged['slug'],logged['state']),('one','access-denied'))
                run(args)
                self.assertEqual(get.call_count,2)
                self.assertIn('/two/export',get.call_args.args[0])

    def test_explicit_licence_and_structural_id(self):
        m=parse_export(ROW,fixture());self.assertEqual(m['holds'],[]);self.assertEqual(m['licence'],'CC-BY-4.0');self.assertEqual(m['section_ids'],['section-12']);self.assertEqual(m['quality'],'provisional-ai-translation');self.assertFalse(m['commercial_training_candidate'])
    def test_pd_permission_not_cleared(self):
        m=parse_export(ROW,fixture('public_domain',None,'public_domain_edition','1700 text supplied with written permission.'));self.assertTrue(any('permission' in h for h in m['holds']))
    def test_nd_and_unknown_licences_held(self):
        for code in ('CC-BY-ND-4.0','research-only','mixed',''):
            self.assertTrue(parse_export(ROW,fixture(code))['holds'])
    def test_source_reference_and_language_rejected(self):
        for raw in (fixture(source='#absent'),fixture(lang='en'),fixture(sid='chapter-1'),b'<!DOCTYPE x>'+fixture()):
            with self.assertRaises(ValueError):parse_export(ROW,raw)
    def test_cc0_explicit_own_contribution(self):
        self.assertEqual(parse_export(ROW,fixture('CC0-1.0',None))['holds'],[])
        self.assertTrue(parse_export(ROW,fixture('CC0-1.0',None,basis='public_domain_edition'))['holds'])
    def test_explicit_ai_credit_under_open_license_is_provisional(self):
        m=parse_export(ROW,fixture(basis='open_license',credit='New AI-assisted translation.'))
        self.assertEqual(m['quality'],'provisional-ai-translation')
        self.assertFalse(m['commercial_training_candidate'])
    def test_modern_additions_held(self):
        self.assertTrue(parse_export(ROW,fixture('public_domain',None,'public_domain_life_70','1804 translation with modern additions'))['holds'])
    def test_sharealike_not_upgraded(self):
        m=parse_export(ROW,fixture('CC-BY-SA-4.0','https://creativecommons.org/licenses/by-sa/4.0/','open_license'));self.assertEqual(m['licence'],'CC-BY-SA-4.0');self.assertEqual(m['holds'],[])
    def test_alignment_is_not_word_gold(self):
        m=alignment(['section-1','section-2'],['section-2','section-3']);self.assertEqual(m['shared'],['section-2']);self.assertEqual(m['left_only'],['section-1']);self.assertEqual(m['right_only'],['section-3']);self.assertFalse(m['lexical_verified'])
        with self.assertRaises(ValueError):alignment(['x','x'],['x'])
    def test_release_refuses_unreviewed_or_changed_payload(self):
        raw=fixture();row={**ROW,'metadata':parse_export(ROW,raw)}
        with self.assertRaises(ValueError):validated(row,raw)
        row['review']='Source explicitly licensed';self.assertEqual(validated(row,raw),raw)
        with self.assertRaises(ValueError):validated(row,raw.replace(b'Un texto',b'Otro texto'))
    def test_duplicates_and_existing_language(self):
        w=dict(slug='test-work',title='Title',author={'name':'Test Author','slug':'test-author','death_year':1300},original_language='la',available_languages=['la','es'],is_complete=True,source_rights_status='mixed_open',contribution_license='mixed',align_parallel_paragraphs=True)
        orig={'works':[dict(slug='test-work',language='la',author='Test Author',author_id='test-author')]}
        rows=catalogue(json.dumps([w]),orig,{'works':[]});self.assertEqual({r['language']:r['status'] for r in rows},{'la':'existing-original','es':'candidate'})
        with self.assertRaises(ValueError):catalogue(json.dumps([w,w]),orig,{'works':[]})

if __name__=='__main__':unittest.main()
