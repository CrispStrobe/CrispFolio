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
