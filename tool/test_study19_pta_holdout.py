import copy
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import xml.etree.ElementTree as ET

from study19_blind_review import score_panel, template
from study19_pta_holdout import (
    AUTHORS_PER_ROLE, BUDGET, GREEK_PRESET, METHODS, PROTOCOL, REVISION,
    QUERIES_PER_AUTHOR, SOURCES_PER_AUTHOR, WINDOW, bm25, canonical_digest,
    eligible_work, prepare, reading, tokens, validated_panel,
)


class HoldoutTest(unittest.TestCase):
    def test_reading_drops_editorial_reference_and_variants(self):
        node = ET.fromstring('<div xmlns="http://www.tei-c.org/ns/1.0">'
                             '<p>λόγος <note>SECRET</note><app><lem>ἀλήθεια</lem>'
                             '<rdg>OTHER</rdg></app> <ref target="gold">CITATION</ref>'
                             '<choice><orig>θεός</orig><reg>REGULAR</reg></choice></p></div>')
        self.assertEqual(tokens(reading(node)), ["λόγος", "ἀλήθεια", "θεός"])

    def make_work(self, root, i, license="https://creativecommons.org/licenses/by-sa/4.0/"):
        author = f"pta{i:04d}"
        path = root / "data" / author / "pta001" / f"{author}.pta001.pta-grc1.xml"
        path.parent.mkdir(parents=True)
        words = "λόγος ἀλήθεια " * (WINDOW * SOURCES_PER_AUTHOR // 2)
        path.write_text(f'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>'
                        f'<titleStmt><author><persName key="{author}">Author</persName></author></titleStmt>'
                        f'<publicationStmt><availability><licence target="{license}"/></availability>'
                        f'</publicationStmt></fileDesc></teiHeader><text><body>'
                        f'<div type="edition" xml:lang="grc"><p>{words}</p></div>'
                        f'</body></text></TEI>', encoding="utf-8")
        return path

    def test_selection_disjoint_reproducible_licensed(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for i in range(AUTHORS_PER_ROLE * 2):
                self.make_work(root, i + 1)
            blocked = self.make_work(root, 99, "https://creativecommons.org/licenses/by-nd/4.0/")
            self.assertIsNone(eligible_work(blocked, root))
            with patch("study19_pta_holdout.subprocess.check_output", side_effect=[REVISION, "", REVISION, ""]):
                manifest, rows = prepare(root, root / "out")
                replay, replay_rows = prepare(root, root / "again")
            self.assertEqual(manifest, replay)
            self.assertEqual(rows, replay_rows)
            self.assertEqual(manifest["protocol"], PROTOCOL)
            self.assertEqual(len([r for r in rows if r["role"] == "source"]), AUTHORS_PER_ROLE * SOURCES_PER_AUTHOR)
            self.assertEqual(len([r for r in rows if r["role"] == "query"]), AUTHORS_PER_ROLE * QUERIES_PER_AUTHOR)
            self.assertTrue(all("tokens" not in m for m in manifest["windows"]))
            src = {r["author"] for r in rows if r["role"] == "source"}
            qry = {r["author"] for r in rows if r["role"] == "query"}
            self.assertFalse(src & qry)
            sources = [r["id"] for r in rows if r["role"] == "source"]
            queries = [r["id"] for r in rows if r["role"] == "query"]
            ranks = {q: sources[:BUDGET] for q in queries}
            counts = {q: len(sources) for q in queries}
            methods = {}
            for method in set(METHODS) - {"bm25"}:
                methods[method] = {"rankings": ranks, "candidate_counts": counts,
                                   "config": {"legacy_top_n": 10 if method == "legacy_top10" else 0,
                                              "exclude_terms": GREEK_PRESET if method == "greek_preset" else [],
                                              "max_source_df_ratio": .1 if method == "source_df_10pct" else None,
                                              "min_shared_terms": 2, "sound_weight": 0, "concept_bridge": False}}
            methods["bm25"] = bm25(rows)
            receipt = {"manifest": manifest, "methods": methods}
            panel, rankings, lookup = validated_panel(receipt)
            self.assertTrue(all(set(p) == {"pair_id", "query_id", "source_id"} for p in panel["pairs"]))
            empty_one, empty_two = template(panel, "a"), template(panel, "b")
            scored, _ = score_panel(panel, rankings, lookup, empty_one, empty_two)
            self.assertFalse(scored["complete"])
            self.assertTrue(all(m["precision_all_returned"] is None for m in scored["methods"].values()))
            drift = copy.deepcopy(receipt)
            drift["manifest"]["windows"][0]["token_start"] += 1
            with self.assertRaises(ValueError):
                validated_panel(drift)
            drift = copy.deepcopy(receipt)
            drift["methods"]["no_exclusions"]["config"]["legacy_top_n"] = 9
            with self.assertRaises(ValueError):
                validated_panel(drift)

    def test_bm25_relevant_lexical_overlap_and_ties(self):
        rows = [
            {"id": "q", "role": "query", "tokens": ["Λόγος"]},
            {"id": "b", "role": "source", "tokens": ["λογος"]},
            {"id": "a", "role": "source", "tokens": ["λόγος"]},
            {"id": "c", "role": "source", "tokens": ["ἄλλος"]},
        ]
        run = bm25(rows)
        self.assertEqual(run["rankings"]["q"], ["a", "b"])
        self.assertEqual(run["candidate_counts"]["q"], 2)


if __name__ == "__main__":
    unittest.main()
