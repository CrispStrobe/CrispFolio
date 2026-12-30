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
