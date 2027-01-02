"""Regression cases for held-out neighboring text and two-way passage indices."""
import json
import os
from pathlib import Path
import unittest

from build_learning_navigation import generate
from check_learning_context import assess, audit, navigable

A = "α β γ δ ε ζ"
B = "η θ ι κ λ μ"
C = "ν ξ ο π ρ σ"
D = "τ υ φ χ ψ ω"


def lines(*texts):
    return [f"1.{i}\t{text}" for i, text in enumerate(texts, 1)]


class ContextTest(unittest.TestCase):
    def test_exact_middle_needs_both_neighbors(self):
        rows = assess([f"1 {A} {B} {C}"], lines(A, B, C))
        self.assertEqual([navigable(row) for row in rows], [False, True, False])
        self.assertEqual(rows[1]["context"], "supported")

    def test_displaced_repetition_rejected_even_when_whole_line_is_exact(self):
        rows = assess([f"1 {A} {D} {C}", f"2 {B}"], lines(A, B, C))
        self.assertEqual(rows[1]["agreement"], "exact")
        self.assertEqual(rows[1]["context"], "outside")
        self.assertFalse(navigable(rows[1]))

    def test_variants_get_context_but_never_navigation(self):
        rows = assess([f"1 {A} {B} ἄν {C}"], lines(A, B+" ἂν", C))
        self.assertEqual(rows[1]["context"], "supported")
        self.assertFalse(navigable(rows[1]))

    def test_two_paragraphs_must_form_one_contiguous_line(self):
        reader = lines(A, B+" "+C, D)
        rows = assess([f"1.1 {A} {B}", f"1.2 {C} {D}"], reader)
        self.assertEqual(rows[1]["group"], "competing")
        self.assertEqual(rows[1]["candidate_span"], [["1.1", 6], ["1.2", 6]])
        for right in [f"2.1 {C} {D}", f"1.2 ω {C} {D}"]:
            self.assertFalse(navigable(assess([f"1.1 {A} {B}", right], reader)[1]))

    def test_no_evidence_for_repeated_flank(self):
        rows = assess([f"1 {A} {B} {C} {A}"], lines(A, B, C))
        row = next(r for r in rows if r["reader_ref"] == "1.2")
        self.assertEqual(row["context"], "missing")
        self.assertFalse(navigable(row))

    @unittest.skipUnless(os.environ.get("LEARNING_WITNESSES"), "Requires local teaching texts")
    def test_all_witnesses_and_displacement_controls(self):
        root = Path(os.environ["LEARNING_WITNESSES"])
        tool = Path(__file__).parent
        expected = json.loads((tool / "learning_context_receipt.json").read_text())
        result = audit(root, details=True, controls=True)
        for name, report in result.items():
            decisions = {r["reader_ref"]: r for r in report.pop("decisions")}
            if name == "rouse":
                self.assertFalse(navigable(decisions["6.118"]))
                self.assertEqual(decisions["83.3029"]["alternatives"]["75.1.1.text"], "outside")
                self.assertFalse(navigable(decisions["83.3029"]))
                self.assertTrue(navigable(decisions["85.3500"]))
            self.assertEqual(report["displacement_test"]["accepted_after_move"], 0)
        self.assertEqual(result, expected)
        generated = tool.parent / "packages/folio_tools/lib/src/teaching_pairs.g.dart"
        self.assertEqual("\n".join(generate(root)) + "\n", generated.read_text())
