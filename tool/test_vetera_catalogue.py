import json
from pathlib import Path
import unittest
from vetera_catalogue import catalogue, parse_export, RIGHTS
from publish_vetera_library import alignment, validated

ROW=dict(slug='test-work',language='es',original_language='la',author='Test Author',author_death=1300)


def fixture(code='CC-BY-4.0',uri='https://creativecommons.org/licenses/by/4.0/',
            basis='own_contribution',credit='Spanish translation by Vetera Novis, from the 1700 print.',
            source='#src-a',lang='es',sid='section-12'):
    target=f' target="{uri}"' if uri else ''
    return f'''<TEI xmlns="http://www.tei-c.org/ns/1.0" xml:lang="es"><teiHeader><fileDesc>
    <titleStmt><author>Test Author</author></titleStmt><publicationStmt><publisher>Vetera Novis</publisher><idno type="slug">test-work</idno><date when="2026-12-28"/><availability><licence n="contributions">mixed</licence></availability></publicationStmt>
    <sourceDesc><listBibl><bibl xml:id="src-a"><title>Test historical edition 1700</title><ptr target="https://example.org/1700"/><availability n="{basis}"><licence{target}>{code}</licence></availability><note type="attribution">{credit}</note></bibl></listBibl></sourceDesc></fileDesc><profileDesc><langUsage><language ident="es"/></langUsage></profileDesc></teiHeader>
    <text><body><div xml:id="{sid}"><head>Capítulo 1</head><div type="translation" xml:lang="{lang}" source="{source}"><p>Un texto.</p></div></div></body></text></TEI>'''.encode()


class TestVeteraCatalogue(unittest.TestCase):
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
