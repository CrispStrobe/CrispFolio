"""Offline checks for edition-specific reference navigation."""
from collections import Counter
import hashlib
import json
import unittest

import generate_judaica_navigation as nav
import otzar_index
import torahcloud_index


class JudaicaNavigationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.editions, cls.pairs = nav.rules()
        cls.ids = {key.split(".", 1)[1]: key for key in cls.editions}

    def pair(self, left, right):
        return self.pairs.get("|".join(sorted([self.ids[left], self.ids[right]])))

    def test_generated_and_scoped(self):
        self.assertEqual(nav.OUTPUT.read_text(encoding="utf-8"), nav.generate())
        osp = int("opensiddur-34705-arc" in self.ids)
        self.assertEqual(len(self.editions), 459 + 2 * osp + len(nav.approved_otzar_bible(nav.TOOL)))
        if osp:
            self.assertEqual(self.pair("opensiddur-34705-arc", "opensiddur-34705-en"), ("source-ref", ""))
        self.assertEqual(Counter(method for method, _ in self.pairs.values()),
                         {"source-ref": 183 + osp, "source-except": 7, "review-candidate": 3, "lexical-ref": 63, "lexical-group": 1})
        for key, (method, refs) in self.pairs.items():
            a, b = key.split("|")
            self.assertLess(a, b)
            self.assertEqual(self.editions[a][0], self.editions[b][0])
            self.assertEqual(bool(refs), method != "source-ref")
            self.assertEqual(len(refs.splitlines()), len(set(refs.splitlines())))
        # Two authors share this work slug.
        for_author = [group for group, _, _ in self.editions.values() if group.endswith("/aderet-eliyahu")]
        self.assertEqual(len(set(for_author)), 2)

    def test_otzar_bible_projection_and_abstention(self):
        approved = nav.approved_otzar_bible(nav.TOOL)
        self.assertEqual(len(approved), 43)
        for rid, (edition, fields) in approved.items():
            self.assertEqual(self.editions[rid], edition)
            self.assertNotIn(rid, "|".join(self.pairs))
        self.assertEqual([x[1][2] for x in approved.values() if x[1][2]], ["ISA.36.30"])
        report=nav.read("otzar_bible_links")
        malbim = [r for r in report["editions"] if r["batch"] == "otzar_licensed"]
        self.assertEqual(len(malbim), 12)
        self.assertEqual(sum(r["matched_segments"] for r in malbim), 1590)
        self.assertTrue(all(not r["unmatched_verses"] for r in malbim))
        job = next(r for r in report["editions"]
                   if r["reader_id"] == "otzar-etext-a.sefaria-otz-e1fe96f96c62")
        self.assertEqual((job["book"], job["matched_segments"], job["matched_verses"]),
                         ("JOB", 1183, 1017))
        self.assertEqual(job["unmatched_verses"], [])
        self.assertEqual(sum(r["matched_segments"] for r in report["editions"]), 31743)

    def test_reader_metadata(self):
        for tier in ("a", "b"):
            for row in torahcloud_index.rows("judaica-etext-" + tier):
                self.assertEqual(self.editions[row[0]][1:], (row[5], row[1]))
        dicta = nav.read("tc_dicta_ocr_editions")["works"]
        for row in otzar_index.batch_rows("otzar-dicta", dicta, {"revision": "0"*40}):
            self.assertEqual(self.editions[row[0]][1:], (row[5], row[1]))
        self.assertEqual(sum(k.startswith("otzar-dicta.") for k in self.pairs), 6)

    def test_only_audited_structural_pairs(self):
        held = nav.holds(nav.TOOL)
        for audit in ("torahcloud_alignment_audit", "torahcloud_tractate_alignment_audit"):
            for p in nav.read(audit)["pairs"]:
                actual = self.pair(p["left"], p["right"])
                if p["same_section_names"] and p["common_reference_paths"] > 0 and not any(self.ids[p[side]] in held for side in ("left", "right")):
                    self.assertEqual(actual, ("source-ref", ""))
                else:
                    self.assertIsNone(actual)
        method, refs = self.pair(nav.ch.TORAH_HE, nav.ch.TORAH_EN)
        self.assertEqual((method, len(refs.splitlines())), ("review-candidate", 46))
        self.assertNotIn("Bereshit.2.22", refs.splitlines())
        self.assertEqual(self.pair(nav.ch.KEHOT, nav.ch.WIKI)[0], "lexical-group")
        active = 0
        for key in self.pairs:
            self.assertFalse(held.keys() & set(key.split("|")))
        for p in nav.read("tc_supplement_paths")["pairs"]:
            if any(self.ids[p[side]] in held for side in ("left", "right")):
                self.assertIsNone(self.pair(p["left"], p["right"]))
                continue
            active += p["candidate_paths"]
            method, refs = self.pair(p["left"], p["right"])
            self.assertEqual(method, "source-except" if p["excluded_refs"] else "source-ref")
            self.assertEqual(refs.splitlines(), p["excluded_refs"])
        self.assertEqual(active, 6550)
        # No transitive pair between Tanya translations.
        self.assertIsNone(self.pair("sefaria-tc-5cd57512ac01-en", "sefaria-tc-6feec47b9393-en"))
        for left, right, _ in nav.CHABAD:
            self.assertEqual(self.pair(left, right), ("source-ref", ""))

    def test_lexical_subset(self):
        # Pin the compact output of the full audit independently of total counts.
        digest = hashlib.sha256(json.dumps(nav.KAUFMANN, sort_keys=True).encode()).hexdigest()
        self.assertEqual(digest, "167beef1a1e0d1da46e4bdc417ceb752c96ae51e2471880624cc05f80daccdd4")
        self.assertEqual(sum(len(s.splitlines()) for m, s in self.pairs.values()
                             if m == "lexical-ref"), 1764)
        key = "kaufmann-2017-mishnah-berakhot"
        method, refs = self.pair(key, "sefaria-tc-0481ea9e60bb-he")
        self.assertEqual(method, "lexical-ref")
        self.assertIn("1.1", refs.splitlines())
        self.assertNotIn("1.2", refs.splitlines())
        self.assertIsNone(self.pair(key, "sefaria-tc-06566e205ca8-en"))

    def test_review_candidates_preserve_spaces_and_abstentions(self):
        approved = set()
        for p in nav.read("judaica_passage_review")["pairs"]:
            method, refs = self.pair(p["editions"]["he"]["id"], p["editions"]["en"]["id"])
            self.assertEqual(method, "review-candidate")
            for item in p["passages"]:
                self.assertEqual(item["reader_ref"] in refs.splitlines(), item["decision"] == "candidate")
            approved.update(refs.splitlines())
        self.assertEqual(len(approved), 6)
        self.assertIn("vi; On the Commandments.Laws of mezuzah.2", approved)
        self.assertIn("17.13", approved)


if __name__ == "__main__":
    unittest.main()
