import json,unittest
from pathlib import Path
from otzar_wikisource import extract, tosefta_beeri_chapters, tosefta_halakhot
from otzar_tosefta import zuck_numbered,zuck_heading,validate_row,commons_grant,COMMONS_SHA1,COMMONS_TITLE
from otzar_publish import validate

class ToseftaTests(unittest.TestCase):
    def test_explicit_beeri_chapter_not_halakhot(self):
        label="פֶּרֶק ז";outer="תּוֹסֶפְתָּא פֶּרֶק ד"
        h=f'<div><h3>{outer}</h3><div><div class="poem"><p>{label}<br/>\nאב<br/>\nגד<br/><br/>\nהו</p></div></div></div>'
        sel=dict(kind="beeri-chapter",value=label,outer_heading=outer)
        self.assertEqual(extract(h,sel),["אב גד","הו"])
        with self.assertRaises(ValueError):extract(h,dict(sel,value="פֶּרֶק ד"))
        with self.assertRaises(ValueError):extract(h,dict(sel,outer_heading="wrong"))
    def test_numbered_print_sections_keep_continuations(self):
        h='<div><p>intro</p><figure>page 1</figure><p>א 1 אב<br/>גד</p><figure>page 2</figure><p>הו<br/>2 זח</p><center>בדפוס וילנא הערה</center><p>3 טי</p><h2>ראו גם</h2><p>navigation</p></div>'
        self.assertEqual(zuck_numbered(h,"א"),{"1":("אב גד הו",),"2":("זח",),"3":("טי",)})
        with self.assertRaises(ValueError):zuck_numbered(h.replace('2 זח','4 זח'),"א")
        with self.assertRaises(ValueError):zuck_numbered(h,"ב")
        self.assertEqual(zuck_numbered('<div><div class="poem"><p>\u202a1\u202cאב<br/>2 גד</p></div></div>',"א"),{"1":("אב",),"2":("גד",)})
        self.assertEqual(zuck_numbered('<div><p>1 אב</p><p>ב</p></div>',"א","ב"),{"1":("אב",)})
        with self.assertRaises(ValueError):zuck_numbered(h,"א","ב")
    def test_heading_and_vilna_navigation_guards(self):
        h='<div><h2>יג</h2><h3>1</h3><p>אב</p><p>גד</p><h3>2</h3><p>הו</p><div>סליק פירקא</div></div>'
        self.assertEqual(zuck_heading(h,"יג"),{"1":("אב גד",),"2":("הו",)})
        with self.assertRaises(ValueError):zuck_heading(h.replace('<h3>2','<h3>3'),"יג")
        self.assertEqual(tosefta_halakhot('<div><h3>הלכה א</h3><p>אב גד</p><h3>הלכה ב</h3><p><a>הלכה ב</a></p></div>'),{"הלכה א":("אב גד",),"הלכה ב":()})
    def test_exact_grant_rejected_when_changed(self):
        d={"query":{"pages":[{"title":COMMONS_TITLE,"imageinfo":[{"sha1":COMMONS_SHA1,"extmetadata":{"LicenseShortName":{"value":"CC BY-SA 4.0"},"LicenseUrl":{"value":"https://creativecommons.org/licenses/by-sa/4.0"},"ImageDescription":{"value":"Pe'a, Demay and Kil'ayim; Dan Be'eri; Hebrew Wikisource"}}}]}]}}
        self.assertEqual(commons_grant(d)["sha1"],COMMONS_SHA1)
        d['query']['pages'][0]['imageinfo'][0]['extmetadata']['LicenseShortName']['value']='CC BY-ND 4.0'
        with self.assertRaises(ValueError):commons_grant(d)
    def test_current_registry(self):
        rows=json.loads(Path(__file__).with_name('otzar_tosefta_editions.json').read_bytes())['works']
        self.assertEqual(len(rows),8)
        self.assertEqual(sum(r['nonempty_segments'] for r in rows),1065)
        for r in rows:validate(r)
        self.assertEqual(sum(r['pointing']['marked_vowel_words'] for r in rows[:3]),13355)
        bad=json.loads(json.dumps(rows[0]));del bad['source_structure']['edition_grant']
        with self.assertRaises(ValueError):validate_row(bad)
