"""Regression tests for the fail-closed exact-version import."""
import copy,json,unittest
from pathlib import Path
from otzar_sefaria_live import validate_live,checked_text,checked_absent,part_url,payload
from otzar_acquire import dump,sha,edition_source_paths
from otzar_publish import records,merge

ROOT=Path(__file__).resolve().parent

class LiveEditionTest(unittest.TestCase):
    def setUp(self):
        self.row=next(r for r in json.loads((ROOT/'otzar_thought_editions.json').read_text())['works'] if r['provider']=='sefaria-live')
    def test_exact_metadata_and_coverage(self):
        validate_live(self.row)
        for key,value in [('source_license','unknown'),('quality','ocr'),('source_url','https://example.com')]:
            row=copy.deepcopy(self.row);row[key]=value
            with self.assertRaises(ValueError):validate_live(row)
        row=copy.deepcopy(self.row);row['parts'].pop()
        with self.assertRaises(ValueError):validate_live(row)
    def test_no_fallback_or_rights_drift(self):
        r=self.row;p=copy.deepcopy(r['parts'][0]);text=['שלום']
        p.update(segments=1,text_sha256=sha(dump(text)))
        v=dict(versionTitle=r['version'],language=r['export_language'],actualLanguage=r['language'],
               languageFamilyName=r['language_family'],license=r['source_license'],versionSource=r['version_source'],
               versionNotes=r['version_notes'],text=text)
        d=dict(ref=p['ref'],indexTitle=r['title'],versions=[v],warnings=[])
        self.assertEqual(checked_text(r,p,d),text)
        for key,value in [('license','unknown'),('actualLanguage','he'),('versionTitle','merged'),('text',['אחר'])]:
            bad=copy.deepcopy(d);bad['versions'][0][key]=value
            with self.assertRaises(ValueError):checked_text(r,p,bad)
        for versions in [[],[v,v]]:
            with self.assertRaises(ValueError):checked_text(r,p,{**d,'versions':versions})
        with self.assertRaises(ValueError):checked_text(r,p,{**d,'warnings':[{'fallback':True}]})
        absent=r['absent_parts'][0];key=r['language_family']+'|'+r['version']
        d=dict(ref=absent['ref'],indexTitle=r['title'],versions=[],warnings=[{key:{'warning_code':101}}])
        self.assertEqual(checked_absent(r,absent,d),[])
        with self.assertRaises(ValueError):checked_absent(r,absent,{**d,'versions':[v]})
        with self.assertRaises(ValueError):checked_absent(r,absent,{**d,'warnings':[]})
    def test_exact_whole_work_root(self):
        r=next(iter(json.loads((ROOT/'otzar_radak_editions.json').read_text())['works']))
        validate_live(r)
        text=[[["אב"],[],["גד"]]]
        r=copy.deepcopy(r);p=r['parts'][0]
        p.update(segments=2,text_sha256=sha(dump(text)))
        v=dict(versionTitle=r['version'],language=r['export_language'],actualLanguage=r['language'],
               languageFamilyName=r['language_family'],license=r['source_license'],versionSource=r['version_source'],
               versionNotes=r['version_notes'],text=text)
        d=dict(ref=r['title'],indexTitle=r['title'],sectionRef=r['title'],sections=[],toSections=[],warnings=[],versions=[v])
        self.assertEqual(json.loads(payload(r,lambda _:d))['text'],text)
        for override in (dict(sections=['1']),dict(toSections=['1']),dict(sectionRef=r['title']+' 1'),
                         dict(warnings=[{'fallback':True}]),dict(versions=[v|{'license':'unknown'}]),
                         dict(versions=[v|{'text':[['אב']]}])):
            with self.assertRaises(ValueError):payload(r,lambda _:d|override)
        bad=copy.deepcopy(r);bad['parts'][0]['path']=['unexpected']
        with self.assertRaises(ValueError):validate_live(bad)

    def test_duplicate_export_alias(self):
        r=self.row;alias=next(iter(edition_source_paths(r)))
        self.assertIn('Judeo Arabic, Paris, 1856 [jrb].json',alias)
        bad=copy.deepcopy(r);bad['source_text_comparison']['all_sections_equal']=False
        self.assertEqual(edition_source_paths(bad),set())
        tables={x:{} for x in ('authors','works','sources','variants')};manifest={}
        merge(tables,manifest,[r]);merge(tables,manifest,[r])
        self.assertEqual(len(tables['variants']),1)
        existing=records(r)['variants']
        self.assertEqual(edition_source_paths(existing),{alias})

if __name__=='__main__':unittest.main()
