import json,unittest
from otzar_licensed_stage import translation_metrics,families
from otzar_wikisource import extract,minimum_words,malbim_lexical_blocks
from otzar_malbim_stage import number

class LicensedTest(unittest.TestCase):
    def test_quality_markers_and_metrics(self):
        raw=json.dumps({"text":["normal words", "", "<b>Translated by Chat GPT</b>","translated using DeepL"]}).encode()
        d=translation_metrics(raw)
        self.assertEqual((d["nonempty"],d["empty"],d["suspect_segments"]),(3,1,2))
    def test_grant_gate(self):
        row={"title":"Test","version":"Sefaria Community Translation","source":"https://www.sefaria.org","licence":"CC0","author":"anonymous","author_name":"Anonymous","author_topics":[]}
        self.assertEqual(families({"community":[row]})[-1][5],{"CC0"})
        for change in ({"source":"https://elsewhere.org"},{"licence":"CC-BY-NC"},{"version":"Other"}):
            with self.assertRaises(ValueError):families({"community":[row|change]})
    def test_malbim_lexical_selection(self):
        s="""<div><div><h2>פסוק א</h2></div><p>main commentary</p><div>
        <div class="mw-heading"><h4>ביאור המילות</h4></div><span>למה</span>. פירוש.
        </div><div><h2>פסוק ב</h2></div><div>
        <div class="mw-heading"><h4>ביאור המילות</h4></div><div><h3>דרך הפשוט</h3></div><span>אחר</span>. פירוש.
        </div></div>"""
        self.assertEqual(extract(s,{"kind":"malbim-lexical","value":"פסוק א"}),["למה. פירוש."])
        self.assertIn("דרך הפשוט",extract(s,{"kind":"malbim-lexical","value":"פסוק ב"})[0])
        with self.assertRaises(ValueError):extract(s,{"kind":"malbim-lexical","value":"פסוק ג"})
        with self.assertRaises(ValueError):extract(s.replace("דרך הפשוט","unreviewed heading"),{"kind":"malbim-lexical","value":"פסוק ב"})
        self.assertEqual(minimum_words({"kind":"malbim-lexical"}),1)
        self.assertEqual(number("ל״ט"),39)
        with self.assertRaises(ValueError):number("אל")

class PackCountTest(unittest.TestCase):
    def test_require_exact_complete_log(self):
        from otzar_pack_counts import checked_counts
        rows=[{"id":"a","nonempty_segments":3},{"id":"b","nonempty_segments":4,"reader_passages":2}]
        self.assertEqual(checked_counts(rows,"PASS a 3\nPASS b 2\n"),{"a":3,"b":2})
        for log in ("PASS a 3","PASS a 3\nPASS b 2\nPASS b 2","PASS a 4\nPASS b 2","PASS a 3\nPASS b 3","PASS c 3\nPASS b 2"):
            with self.assertRaises(ValueError):checked_counts(rows,log)
