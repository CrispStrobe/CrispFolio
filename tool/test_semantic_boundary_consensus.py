"""Model-free short boundary and consensus tests. No source or model assets."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

try:
    import numpy as np
    import scipy
except ModuleNotFoundError as e:
    if e.name not in ("numpy", "scipy"):
        raise
    raise unittest.SkipTest("Optional NumPy/SciPy diagnostics unavailable") from e

from semantic_boundary_consensus import (
    EncodedWindow, Policy, View, boundary_windows, corroborate,
)
from benchmark_short_boundary_consensus import build, load_vectors, cases, cross_diagnostics
from benchmark_tatoeba_retrieval import MODEL, digest, json_bytes

D = {(0, 0), (1, 1)}
F = frozenset(D | {(1, 0)})
R = frozenset(D | {(0, 1)})
GEOMETRY = dict(anchorMargin=.1, gapMargin=.1, closedGap=False)
P = Policy()


def view(*, reverse=False, duplicate=False, missing=False, tie=False,
         mismatch=False, unrelated=False):
    """Orthogonal vectors: only the intended later-prefix/earlier-tail match."""
    eye = np.eye(8)
    a, b = {}, {}
    for scale, span in (("2", (0, 2)), ("4", (0, 4))):
        if duplicate:
            span = (0, 2)
        source = [(1, "prefix", 0), (0, "suffix", 1)]
        target = [(0, "suffix", 0), (1, "prefix", 2)]
        if reverse:
            target = [(0, "suffix", 2), (1, "prefix", 1)]
        if tie:
            target = [(0, "suffix", 0), (1, "prefix", 0)]
        for i, edge, v in source:
            a[i, edge, scale] = EncodedWindow(eye[v], span)
        for i, edge, v in target:
            if missing and i == 1:
                continue
            b[i, edge, scale] = EncodedWindow(eye[v], span if not mismatch else (1, span[1]+1))
        if unrelated:
            b[2, "prefix", scale] = EncodedWindow(eye[0], span)
    return View(a, b, 2, 3 if unrelated else 2)


class ConsensusTests(unittest.TestCase):
    def test_windows_short_clause_not_repeated_widths(self):
        w = boundary_windows("one two")
        self.assertEqual(set(w), {("prefix", "2"), ("suffix", "2"),
                                  ("prefix", "clause"), ("suffix", "clause")})
        self.assertEqual(w["prefix", "2"].span, w["prefix", "clause"].span)
        self.assertNotIn(("prefix", "4"), w)
        self.assertEqual(boundary_windows("! ?"), {})
        self.assertEqual(boundary_windows("x"), {})
        with self.assertRaises(ValueError):
            boundary_windows(" ")

    def test_clause_punctuation_and_raw_span(self):
        w = boundary_windows("أهل المدينة؛ جاء رجل صالح. آخر القول")
        self.assertEqual(w["prefix", "clause"].text, "أهل المدينة؛")
        self.assertEqual(w["suffix", "clause"].text, "آخر القول")
        self.assertEqual(w["suffix", "clause"].span, (5, 7))
        self.assertNotIn(("prefix", "clause"), boundary_windows(" ".join(["word"]*13)))

    def test_positive_consensus_no_cartesian_edge(self):
        self.assertEqual(corroborate(D, D, [(F, GEOMETRY)], view(), view(), P), F)
        self.assertNotIn((0, 1), F)
        self.assertEqual(corroborate(D, D, [(R, GEOMETRY)], view(reverse=True),
                                    view(reverse=True), P), R)

    def test_disagreeing_views_abstain(self):
        self.assertEqual(corroborate(D, D, [(F, GEOMETRY)], view(),
                                    view(reverse=True), P), D)

    def test_duplicate_spans_do_not_vote_twice(self):
        v = view(duplicate=True)
        self.assertEqual(corroborate(D, D, [(F, GEOMETRY)], v, v, P), D)
        self.assertEqual(corroborate(D, D, [(F, GEOMETRY)], v, v,
                                    Policy(min_distinct=1)), F)

    def test_missing_competitor_and_tie_abstain(self):
        for v in (view(missing=True), view(tie=True)):
            self.assertEqual(corroborate(D, D, [(F, GEOMETRY)], v, v, P), D)

    def test_outside_competitor_tie_abstains(self):
        v = view(unrelated=True)
        self.assertEqual(corroborate(D, D, [(F, GEOMETRY)], v, v, P), D)

    def test_span_mismatch_and_shape_mismatch_rejected(self):
        with self.assertRaises(ValueError):
            corroborate(D, D, [(F, GEOMETRY)], view(), view(mismatch=True), P)
        with self.assertRaises(ValueError):
            corroborate(D, D, [(F, GEOMETRY)], view(), view(unrelated=True), P)

    def test_weak_anchors_gap_and_conflicting_prior(self):
        v = view()
        for g in ({**GEOMETRY, "anchorMargin": 0.},
                  {**GEOMETRY, "closedGap": True, "gapMargin": -.1}):
            self.assertEqual(corroborate(D, D, [(F, g)], v, v, P), D)
        other = D | {(0, 1)}
        self.assertEqual(corroborate(D, other, [(F, GEOMETRY)], v, v, P), other)
        with self.assertRaises(ValueError):
            corroborate(D, set(), [(F, GEOMETRY)], v, v, P)

    def test_conflicting_hypotheses_abstain(self):
        class Both:
            n = m = 2
            def evidence(self, edges, scale):
                if scale in ("2", "4"):
                    return dict(cosine=.99, localMargin=.1, oppositeMargin=.1,
                                globalLoss=0., outsideMargin=.1), ((0, int(scale)), (0, int(scale)))
        v = Both()
        self.assertEqual(corroborate(D, D, [(F, GEOMETRY), (R, GEOMETRY)], v, v, P), D)
        self.assertEqual(corroborate(D, D, [(F, GEOMETRY), (F, GEOMETRY)], v, v, P), F)

    def test_nonfinite_vector_and_bad_policy(self):
        with self.assertRaises(ValueError):
            View({(0, "prefix", "2"): EncodedWindow(np.array([np.nan]), (0, 2))},
                 {}, 2, 2)
        with self.assertRaises(ValueError):
            Policy(local_margin=-.01)

    def test_deterministic_label_free_manifest_and_verified_cache(self):
        panels = {"p": {"ar": [{"windows": ["one two three four"], "refs": ["secret"]}],
                        "la": [{"windows": ["five six"], "refs": ["secret"]}]}}
        with patch("benchmark_short_boundary_consensus.read_units", return_value=(panels, "sha")):
            _, specs, strings, manifest, sha = build(Path("."), str.upper)
            self.assertEqual(build(Path("."), str.upper)[3], manifest)
        self.assertEqual(sha, "sha")
        self.assertNotIn(b"secret", manifest)
        self.assertEqual(len(strings), len(set(strings)))
        self.assertTrue(specs)
        with tempfile.TemporaryDirectory() as d:
            f = Path(d)/"vectors.jsonl"
            header = dict(format="crispfolio-semantic-diagnostic-v1",
                          inputSha256=digest(manifest), modelSha256=MODEL,
                          prompt="query: ", count=len(strings),
                          sequenceSha256=digest(json_bytes(strings)))
            rows = [dict(index=i, truncated=False, vector=[1.]+[0.]*383)
                    for i in range(len(strings))]
            def write():
                f.write_text("\n".join(json.dumps(r) for r in [header, *rows]))
            write()
            self.assertEqual(set(load_vectors(f, manifest, strings)[0]), set(strings))
            # A complete verified prefix can replay the fixed first panel
            # without treating an unencoded or incomplete tail as evidence.
            prefix = "\n".join(json.dumps(r) for r in [header, rows[0]])+"\n"
            f.write_text(prefix+"{unfinished")
            self.assertEqual(set(load_vectors(f, manifest, strings, prefix_count=1)[0]), {strings[0]})
            with self.assertRaises((ValueError, json.JSONDecodeError)):
                load_vectors(f, manifest, strings)
            write()
            rows[0]["truncated"] = True
            write()
            with self.assertRaises(ValueError):
                load_vectors(f, manifest, strings)
            rows[0]["truncated"] = False
            header["inputSha256"] = "wrong"
            write()
            with self.assertRaises(ValueError):
                load_vectors(f, manifest, strings)

    def test_cross_diagnostics_only_actual_off_diagonal(self):
        v = view()
        rows = cross_diagnostics([(F, GEOMETRY)], {(1, 0), (0, 0)}, v, v)
        self.assertEqual(rows[0]["eligibleGeometryCount"], 0)
        self.assertEqual(rows[1]["eligibleGeometryCount"], 1)
        scores = rows[1]["candidates"][0]["scales"]["2"]["raw"]["scores"]
        self.assertEqual(scores["cosine"], 1.)
        self.assertIsNone(scores["outsideMargin"])
        json.dumps(rows, allow_nan=False)

    def test_cross_work_negatives_both_directions(self):
        panels = {p: {"ar": [{}]*4, "la": [{}]*4} for p in ("a", "b", "c")}
        rows = list(cases(panels))
        self.assertEqual(len(rows), 27)
        self.assertEqual(len([r for r in rows if r[1] != r[2]]), 6)


if __name__ == "__main__":
    unittest.main()
