"""Small independent fixtures for the reader import and comparison."""
import unittest
from build_learning_readers import extract, git_id
from check_learning_rouse import compare, numbered


class ReaderTests(unittest.TestCase):
    def test_scoped_labels(self):
        def row(n):
            return f'<div class="ln" id="l{n}"><a class="num" href="#l{n}">{n}</a><span class="t">λόγος</span></div>'
        def parse(a, b, local=True):
            raw = ('<dd>CC BY-NC 4.0</dd>scan'
                   f'<section class="blk" id="s1">{a}</section>'
                   f'<section class="blk" id="s2">{b}</section>').encode()
            return extract({"tier": "B", "licence": "CC-BY-NC-4.0", "source_blob": git_id(raw),
                            "scan_reference": "scan", "numbering": "section-local" if local else "global",
                            "lines": 3}, raw)[0]
        a = row("62.1") + row("62.10")
        self.assertEqual(parse(a, row("62.1")).decode().splitlines(),
                         ["1.62.1\tλόγος", "1.62.10\tλόγος", "2.62.1\tλόγος"])
        with self.assertRaises(ValueError):
            parse(row("1") * 2, row("2"))
        with self.assertRaises(ValueError):
            parse(row("1") + row("2"), row("2"), False)
        with self.assertRaises(ValueError):
            parse(a, row("bad"))

    def test_unique_and_ambiguous(self):
        a = ["001.1 α β γ δ ε ζ", "001.1 η θ ι κ λ μ", "002.1 ν ξ ο π ρ"]
        b = ["1.1\tη θ ι κ λ μ", "1.2\tν ξ ο π ρ"]
        links = []
        stats = compare(a, b, links)
        self.assertEqual(stats["single_window_lines"], 1)
        self.assertEqual(links, [dict(reader_ref="1.1", gltp_ref="001.1~2",
                                      windows=2, same_section_number=True)])
        self.assertEqual(compare(a, ["1.1\tα β γ δ ε ζ η θ ι κ λ μ"])["competing_lines"], 1)
        self.assertEqual(compare(a, b+b[:1])["distinct_reader_lines"], 1)
        self.assertEqual(compare(a, ["1.1\tα β γ", "1.2\tδ ε ζ"])["distinct_reader_lines"], 0)
        self.assertEqual(compare(a, ["1.1\tα β γ δ έ ζ"])["distinct_reader_lines"], 0)
        with self.assertRaises(ValueError):
            list(numbered(["1 a", "1 b", "1~2 c"], " "))

    def test_full_line_review(self):
        target = ["1.1 α β γ δ ε ζ", "1.2 η θ ι κ λ μ", "2.1 ν ξ ο π ρ σ"]
        for words, expected, span in [
            ("α β γ δ ε ζ", "exact", [["1.1", 0], ["1.1", 6]]),
            ("α β γ δ ε ζ η θ", "exact_split", [["1.1", 0], ["1.2", 2]]),
            ("ζ η θ ι κ λ μ", "exact_split", [["1.1", 5], ["1.2", 6]]),
            ("α β γ δ ε ζ ή", "row_boundary", None),
            ("η θ ι κ λ μ ν", "row_boundary", None),
            ("σ α β γ δ ε ζ", "row_boundary", None),
        ]:
            with self.subTest(words=words):
                links = []
                stats = compare(target, ["99.1\t" + words], links, review=True)
                self.assertEqual(stats["agreement"], {expected: 1})
                self.assertEqual(links[0].get("target_span"), span)
                self.assertEqual(stats["exact_in_order"], int(span is not None))

    def test_partial_and_displaced_hits(self):
        a, b = "α β γ δ ε ζ", "η θ ι κ λ μ"
        target = [f"1 {a} {b}"]
        stats = compare(target, [f"1\t{a} ή"], review=True)
        self.assertEqual(stats["agreement"], {"marks_only": 1})
        self.assertEqual(stats["exact_in_order"], 0)
        stats = compare(target, [f"1\t{a} ξ"], review=True)
        self.assertEqual(stats["agreement"], {"partial": 1})
        stats = compare(target, [f"1\t{a} ξ {b}"], review=True)
        self.assertEqual(stats["agreement"], {"inconsistent_offsets": 1})
        self.assertEqual(stats["exact_in_order"], 0)

    def test_both_sides_of_crossings_and_overlaps(self):
        a, b, c = "α β γ δ ε ζ", "η θ ι κ λ μ", "ν ξ ο π ρ σ"
        target = [f"1 {a} {b} {c}"]
        for lines, conflicts in [([a, b, c], 0), ([c, a, b], 3), ([a + " η", b], 2)]:
            stats = compare(target, [f"{i}\t{s}" for i, s in enumerate(lines)], review=True)
            self.assertEqual(stats["order_conflicts"], conflicts)
            self.assertEqual(stats["exact_in_order"], len(lines) - conflicts)

    def test_mu_repair_preserves_baseline_and_reports_lost_support(self):
        text = "α β γ δ ε ζ"
        links = []
        stats = compare([f"1.µ {text} µε", "1.2 η θ ι κ λ µα"],
                        [f"1.1\t{text} με", "1.2\tη θ ι κ λ μα"], links, reconcile=True)
        self.assertEqual(stats["additional_pairs_excluded"], 1)
        self.assertEqual(stats["previously_unresolved"], {"exact": 1})
        self.assertEqual(links[0]["gltp_ref"], "1.µ")
        lost = compare([f"1 {text}", "2 α β γ δ ε µζ"], [f"1\t{text}"], reconcile=True)
        self.assertEqual(lost["baseline_pairs"], 0)
        changed = compare(["1 α β γ δ ε ζµ"], [f"1\t{text}"], reconcile=True)
        self.assertEqual(changed["locations"], {"manual": 1})

    def test_typed_variants_do_not_promote_short_substitutions(self):
        anchor = "α β γ δ ε ζ"
        for a, b, result in [("ἐς", "ἐν", "manual"), ("α", "ά", "marks"),
                             ("λόγος", "λόγου", "one_letter"), ("Λόγος", "λόγος", "case_or_marks")]:
            links = []
            stats = compare([f"1 {anchor} {a}"], [f"1\t{anchor} {b}"], links, reconcile=True)
            self.assertEqual(stats["locations"], {result: 1})
            self.assertNotIn("target_span", links[0])
            self.assertEqual("proposed_span" in links[0], result != "manual")

    def test_split_word_requires_explicit_same_section_hyphen(self):
        a, b = "α β γ δ ε ζ", "η θ ι κ λ μ"
        for sep, section, result in [("-", 1, "hyphenated"), ("", 1, "manual"), ("-", 2, "manual")]:
            rows = [f"1.1\t{a} λό{sep}", f"{section}.2\tγος {b}"]
            stats = compare([f"1 {a} λόγος {b}"], rows, reconcile=True)
            self.assertEqual(stats["locations"], {result: 2})

    def test_bounded_insertion_needs_both_flanks(self):
        a, b = "α β γ δ ε ζ", "η θ ι κ λ μ"
        target = [f"1 ν ξ ο π {a} σ {b} τ υ φ χ"]
        for last, result in [("τ υ φ χ", "context"), ("τ υ φ ψ", "manual")]:
            rows = ["1.1\tν ξ ο π", f"1.2\t{a} {b}", f"1.3\t{last}"]
            self.assertEqual(compare(target, rows, reconcile=True)["locations"], {result: 1})

    def test_pinned_decisions(self):
        import hashlib
        import json
        import os
        from pathlib import Path
        from check_learning_rouse import audit, EDITIONS
        if not os.environ.get("LEARNING_WITNESSES"):
            self.skipTest("Optional local GLTP and Exocortex witnesses")
        receipt = json.loads(Path(__file__).with_name("learning_review_receipt.json").read_text())
        for name in EDITIONS:
            root = Path(os.environ["LEARNING_WITNESSES"]) / name
            result = audit(name, root, root / "readings.tsv", True, reconcile=True)
            rows = result.pop("candidates_for_review")
            payload = json.dumps(rows, sort_keys=True, separators=(",", ":")).encode()
            result["decisions_sha256"] = hashlib.sha256(payload).hexdigest()
            self.assertEqual(receipt[name], {k: result[k] for k in receipt[name]})
