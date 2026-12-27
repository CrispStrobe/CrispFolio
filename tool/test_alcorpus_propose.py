import os
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET

from alcorpus_find import index
from alcorpus_propose import bibliography, numbered_links, page_links, profiles, propose


def node(body):
    return ET.fromstring(f'<div xmlns="http://www.tei-c.org/ns/1.0">{body}</div>')


class ProposalTest(unittest.TestCase):
    def test_equal_ids_do_not_establish_a_common_edition(self):
        def doc(name):
            return node(f'<sourceDesc><bibl xml:id="a" type="secondary">{name}</bibl></sourceDesc>')

        ch = '<div type="chapter"><pb edRef="#a" n="3"/></div>'
        ar, la = bibliography(doc("Cairo")), bibliography(doc("Paris"))
        for copies, refs, status in [(1, la, "gap"), (2, ar, "ambiguous"), (1, ar, "unique")]:
            row, = page_links([node(ch)], [node(ch * copies)], ar, refs)
            self.assertEqual(row["review"], status)

    def test_duplicate_and_missing_numbers_are_not_unique(self):
        a = node('<p n="1"/><p n="2"/><p/>')
        b = node('<p n="1"/><p n="1"/><p n="3"/>')
        self.assertTrue(all(r["review"] != "unique" for r in numbered_links([a], [b], "p")))

    def test_proportions_and_incomplete_sequences(self):
        def group(n):
            return node("".join(f'<div type="art" n="{i}"><p>word</p></div>' for i in n))

        self.assertFalse(profiles([group("123")], [group("124")]))
        self.assertEqual(profiles([group("123")], [group("123")])[0]["distance"], 0)

    @unittest.skipUnless(os.environ.get("ALCORPUS_LINK_SNAPSHOT"), "requires extended TEI snapshot")
    def test_pinned_proposals(self):
        def run(key, mode, other=None):
            return propose(Path(os.environ["ALCORPUS_LINK_SNAPSHOT"]), f"alcorpus-{key}.ar",
                           f"alcorpus-{other or key}.la", mode)["rows"]

        def key(a):
            return f"{a['division']}.{a['chapter']}"

        gold = {key(l["arabic"]): key(l["latin"]) for l in index()["links"]
                if l["arabic"]["edition"] == "alcorpus-avic-met.ar"}
        rows = run("avic-met", "pages")
        self.assertEqual(len(rows), 61)
        self.assertEqual(sum(r["targets"] == [gold[r["source"]]] for r in rows), 60)
        self.assertEqual([r["source"] for r in rows if r["review"] == "ambiguous"], ["5.5"])
        rows = run("gazali-maqasid", "profile", "gazali-maqasid-log")
        self.assertEqual((rows[0]["source"]["kind"], rows[0]["target"]["kind"]), ("art", "pars"))
        self.assertEqual(rows[0]["count"], 5)
        rows = run("aver-mcint", "pages")
        self.assertEqual(sum(r["shared"] for r in rows), 69)
        self.assertEqual([r["targets"] for r in rows], [[f"1.{i}"] for i in (1,1,1,1,2,3,4,5)])
        rows = run("aver-mcint", "p")
        self.assertEqual(sum(r["review"] == "unique" for r in rows), 96)
        rows = run("aver-mcanprio", "par")
        self.assertEqual(sum(r["review"] == "unique" for r in rows), 319)
        self.assertEqual([r["label"] for r in rows if len(r["target"]) > 1], ["116"])
