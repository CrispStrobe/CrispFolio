from contextlib import redirect_stdout
import io
import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import xml.etree.ElementTree as ET

from alcorpus_find import edition, index, linked, main, paragraphs, rank


class PassageFinderTest(unittest.TestCase):
    def test_explicit_links_only(self):
        links = index()["links"]
        key = "alcorpus-avic-met.ar"
        self.assertEqual(list(linked(links, key, 11, 1)), [])
        self.assertEqual(list(linked(links, key + "x", 5, 6)), [])
        for chapter, target, span in [(5, 4, [11, 12]), (6, 6, [1, 8]),
                                      (7, 5, [1, 10]), (8, 5, [11, 17])]:
            pair, = linked(links, key, 5, chapter)
            self.assertEqual(pair["latin"]["chapter"], target)
            self.assertEqual(pair["latin"]["paragraphs"], span)
        alternative = dict(pair, latin=dict(pair["latin"], chapter=9))
        matches = linked([pair, alternative], key, 5, 8)
        self.assertEqual([x["latin"]["chapter"] for x in matches], [5, 9])

    def test_later_ranges_do_not_overlap(self):
        key = "alcorpus-avic-met.ar"
        links = [l for l in index()["links"] if l["arabic"]["edition"] == key]
        for side in ("arabic", "latin"):
            seen = set()
            for link in links:
                a = link[side]
                first, last = a["paragraphs"]
                self.assertLessEqual(first, last)
                for p in range(first, last + 1):
                    ref = (a["division"], a["chapter"], p)
                    self.assertNotIn(ref, seen)
                    seen.add(ref)
            self.assertEqual({book for book, _, _ in seen}, set(range(1, 11)))
        self.assertEqual([x["latin"]["paragraphs"] for x in linked(links, key, 10, 4)],
                         [[1, 2], [3, 3], [4, 5]])

    def test_occurrences_continue_across_sections(self):
        output = io.StringIO()
        args = ["find", ".", "alcorpus-avic-met.ar", "10", "4", "نص"]
        with patch("sys.argv", args), patch("alcorpus_find.edition"), \
                patch("alcorpus_find.paragraphs", side_effect=[["نص"], ["a"]] * 3), \
                redirect_stdout(output):
            main()
        rows = [json.loads(line) for line in output.getvalue().splitlines()]
        self.assertEqual([r["occurrence"] for r in rows], [1, 2, 3])
        self.assertEqual([r["arabic_paragraph"] for r in rows], [1, 5, 9])
        self.assertEqual([r["candidates"][0]["paragraph"] for r in rows], [1, 3, 4])

    def test_slice_and_reading(self):
        book = ET.fromstring('''<div xmlns="http://www.tei-c.org/ns/1.0">
          <div type="chapter"><p>skip</p><p>veri-
          <lb/>tas <note>omit</note><choice><sic>est</sic><corr>erat</corr></choice></p>
          </div></div>''')
        anchor = dict(division=1, chapter=1, paragraphs=[2, 2])
        self.assertEqual(paragraphs([book], anchor), ["veritas est"])
        with self.assertRaises(ValueError):
            paragraphs([book], dict(anchor, paragraphs=[1, 3]))

    def test_forms_and_occurrences(self):
        ar = ["الموجودات وَالمَوْجُود الموجود"]
        la = ["alia", "esse", "alia"]
        rows = list(rank(ar, la, "الموجود", "entis"))
        self.assertEqual(len(rows), 2)
        self.assertEqual(rows[1][1][0], (2, "esse"))
        self.assertEqual(next(rank(ar, la, "الموجود"))[1][0], (2, ""))
        self.assertEqual(list(rank(ar, [""], "الموجود")), [])
        self.assertEqual(list(rank(ar, la, "الحق")), [])
        with self.assertRaises(ValueError):
            list(rank(ar, la, "َ"))

    def test_checksum_before_parsing(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "file").write_bytes(b"not XML")
            with self.assertRaisesRegex(ValueError, "checksum"):
                edition(root, dict(path="file", sha256="0" * 64))
            with self.assertRaisesRegex(ValueError, "path"):
                edition(root, dict(path="../file", sha256="0" * 64))

    @unittest.skipUnless(os.environ.get("ALCORPUS_SNAPSHOT"), "requires pinned TEI files")
    def test_pinned_passage_retrieval(self):
        data = index()
        root = Path(os.environ["ALCORPUS_SNAPSHOT"])
        books = {k: edition(root, info) for k, info in data["editions"].items()}

        def read(anchor):
            return paragraphs(books[anchor["edition"]], anchor)

        for link in data["links"]:
            for side in ["arabic", "latin"]:
                self.assertTrue(read(link[side]))
        ranks = [[], []]
        for case in data["screen"]["checks"]:
            pair, = linked(data["links"], "alcorpus-avic-met.ar",
                           case["division"], case["chapter"])
            source, target = read(pair["arabic"]), read(pair["latin"])
            for results, hint in zip(ranks, ["", case["prediction"]]):
                number, candidates = next(rank(source, target, case["candidate"], hint))
                self.assertEqual(number, case["arabic"]["paragraph"])
                expected = case["latin"]["paragraph"]
                self.assertIn(case["latin"]["context"], target[expected-1])
                results.append([n for n, _ in candidates].index(expected) + 1)
        self.assertEqual(len(ranks[0]), 10)
        self.assertEqual(ranks[0].count(1), 7)
        self.assertGreaterEqual(ranks[1].count(1), 9)
        self.assertLessEqual(max(ranks[1]), 2)
