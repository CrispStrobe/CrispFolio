import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from kaufmann_mishnah import partition,docx_paragraphs,SOURCE_SHA,ATTACHMENT
from judaica_wikisource import render
from mirror_judaica_witnesses import REGISTRY,BASE,validate,merge
from mirror_hq_etext import TABLES
from torahcloud_index import rows

class WitnessTests(unittest.TestCase):
    def test_source_reference_partition_preserves_repetition(self):
        p=["editor intro","מסכת ברכות","פרק א","מסכת ברכות פרק א משנה א","מֵאֵמָתַי",
           "מסכת ברכות פרק א משנה א","מלה","פרק ב","מסכת ברכות פרק ב משנה א <הערה>","טקסט"]
        units=partition(p,{"ברכות":{}})["ברכות"]
        self.assertEqual([u["ref"] for u in units],["1.1","1.1~2","2.1"])
        self.assertTrue(units[0]["repeated"])
        self.assertEqual(units[1]["last_paragraph_exclusive"],7)
        self.assertIn("&lt;הערה&gt;",units[2]["text"])
        self.assertEqual(sum(u["nonempty_paragraphs"] for u in units),len(p))
        with self.assertRaises(ValueError):docx_paragraphs(b"not the verified document")

    def test_wiki_extract_preserves_notes_not_style(self):
        parsed={"title":"Test","text":'<div class="mw-parser-output"><div class="mw-heading mw-heading2"><h2>פרק א</h2></div><p>מִלָּה<style>x{}</style> שנית<br>שלישית</p><ol class="references"><li>הערת עורך</li></ol><figure><img src="x"><figcaption>unneeded image caption</figcaption></figure></div>'}
        text,audit=render(parsed,{"work":"test"},"Part")
        self.assertEqual(audit["main_headings"],["פרק א"])
        self.assertEqual(text["פרק א"],["מִלָּה שנית<br>שלישית"])
        self.assertEqual(text["Part · Wikisource editorial notes"],["הערת עורך"])
        self.assertEqual(audit["skipped"]["figure"],1)

    def test_exact_registry_no_pd_kaufmann(self):
        reg=json.loads(REGISTRY.read_text())
        all_rows=reg["works"];k=[r for r in all_rows if r["kind"]=="kaufmann-docx"]
        self.assertEqual(len(k),63)
        self.assertEqual(sum(r["nonempty_segments"] for r in k),4069)
        self.assertEqual(sum(r["source_reference_notes"]["repeated_occurrences"] for r in k),21)
        self.assertEqual(sum(r["tier"]=="A" for r in all_rows),2)
        self.assertEqual(len(all_rows),69)
        for r in all_rows:validate(r)
        self.assertTrue(all(r["licence"]=="CC-BY-SA-3.0" and r["source_sha256"]==SOURCE_SHA for r in k))
        self.assertEqual(len({r["sha256"] for r in all_rows}),69)
        self.assertTrue(any(x["path"]==ATTACHMENT for x in reg["attachments"]))
        with self.assertRaises(ValueError):validate(dict(k[0],licence="LicenseRef-Public-Domain",tier="A"))

    def test_merge_idempotent_and_collision(self):
        reg=json.loads(REGISTRY.read_text())["works"]
        tables={t:{} for t in TABLES};manifest={}
        merge(tables,manifest,reg)
        first=copy.deepcopy((tables,manifest))
        merge(tables,manifest,reg)
        self.assertEqual((tables,manifest),first)
        r=reg[0]
        bad=dict(r,source_id="other",path=r["path"].replace("/archive-kaufmann-2017/","/other/"))
        with self.assertRaises(ValueError):merge(tables,manifest,[bad])

    def test_separate_receipts_retain_old_pins(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);tool=root/"tool";tool.mkdir()
            for a,b,rev in ((BASE,"torahcloud_revision.json","a"*40),(REGISTRY,"judaica_witnesses_revision.json","b"*40)):
                (tool/a.name).write_bytes(a.read_bytes())
                if rev[0]=="a":
                    (tool/b).write_text(json.dumps({"revision":rev,"registry_sha256":hashlib.sha256(a.read_bytes()).hexdigest()}))
            old_a=list(rows("judaica-etext-a",root));old_b=list(rows("judaica-etext-b",root))
            self.assertEqual((len(old_a),len(old_b)),(271,53))
            pin=tool/"judaica_witnesses_revision.json"
            pin.write_text(json.dumps({"revision":"b"*40,"registry_sha256":"bad"}))
            with self.assertRaises(ValueError):list(rows("judaica-etext-b",root))
            pin.write_text(json.dumps({"revision":"b"*40,"registry_sha256":hashlib.sha256(REGISTRY.read_bytes()).hexdigest()}))
            a=list(rows("judaica-etext-a",root));b=list(rows("judaica-etext-b",root))
            self.assertEqual((len(a),len(b)),(273,120))
            self.assertEqual(a[:271],old_a);self.assertEqual(b[:53],old_b)
            self.assertTrue(all(r[6].endswith("|"+"b"*40) for r in a[271:]+b[53:]))

if __name__=="__main__":unittest.main()
