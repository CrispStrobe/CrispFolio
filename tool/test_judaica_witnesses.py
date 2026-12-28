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
        self.assertEqual(sum(r["tier"]=="A" for r in all_rows),12)
        self.assertEqual(len(all_rows),81)
        for r in all_rows:validate(r)
        self.assertTrue(all(r["licence"]=="CC-BY-SA-3.0" and r["source_sha256"]==SOURCE_SHA for r in k))
        self.assertEqual(len({r["sha256"] for r in all_rows}),81)
        self.assertTrue(any(x["path"]==ATTACHMENT for x in reg["attachments"]))
        with self.assertRaises(ValueError):validate(dict(k[0],licence="LicenseRef-Public-Domain",tier="A"))

    def test_residual_translation_and_noncommercial_gates(self):
        registry=json.loads(REGISTRY.read_text())
        rows=registry["works"]
        english=[r for r in rows if r.get("quality")=="unreviewed-community-translation"]
        self.assertEqual(len(english),9)
        self.assertTrue(all(r["tier"]=="A" and r["licence"]=="CC0-1.0" and "incomplete" in r["scope"] for r in english))
        parashat=next(r for r in rows if r["title"]=="Parashat Derakhim" and r["language"]=="he")
        self.assertEqual((parashat["licence"],parashat["tier"]),("CC-BY-NC-4.0","B"))
        with self.assertRaises(ValueError):validate(dict(parashat,tier="A"))
        with self.assertRaises(ValueError):validate(dict(english[0],quality="transcription"))
        chomat=next(r for r in rows if r["kind"]=="wikisource-he" and r["work"]=="chomat-anakh")
        self.assertEqual(len(chomat["source_pages"]),12)
        self.assertEqual(len({p["revision"] for p in chomat["source_pages"]}),12)
        self.assertEqual(len(registry["attachments"]),38)

    def test_chomat_drops_template_but_retains_notes(self):
        parsed={"title":"Test","text":'<div class="mw-parser-output"><div>חומת אנך navigation</div><div>על פסוק זה</div><p>Scripture label</p><center>template verse</center><p>commentary <style>css</style> text</p><div>חומת אנך navigation</div><ol class="references"><li>editor note</li></ol></div>'}
        text,audit=render(parsed,{"work":"chomat-anakh"},"I Samuel 21:1")
        self.assertEqual(text,{"I Samuel 21:1":["commentary text"],"I Samuel 21:1 · Wikisource editorial notes":["editor note"]})
        self.assertEqual(audit["skipped"]["template-navigation-or-verse"],4)
        self.assertEqual(audit["skipped"]["navigation"],1)
        with self.assertRaises(ValueError):
            render({"title":"Test","text":'<div class="mw-parser-output"><p>changed layout</p></div>'},{"work":"chomat-anakh"},"x")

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
            self.assertEqual((len(a),len(b)),(283,122))
            self.assertEqual(a[:271],old_a);self.assertEqual(b[:53],old_b)
            self.assertTrue(all(r[6].endswith("|"+"b"*40) for r in a[271:]+b[53:]))

if __name__=="__main__":unittest.main()
