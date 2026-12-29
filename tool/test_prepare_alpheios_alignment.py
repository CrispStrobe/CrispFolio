import unittest
from prepare_alpheios_alignment import parse_page, GRANT


def token(ident, text, nrefs="", selector=""):
    return f'<span data-alpheios_align_word="{ident}" nrefs="{nrefs}" data-alpheios_align_ref="{selector}">{text}</span>'


def page(a, b):
    return f'<div id="aligned-text-lat"><div>{a}</div></div><div id="aligned-text-eng"><div>{b}</div></div><a href="{GRANT}">licence</a>'


class AlpheiosTest(unittest.TestCase):
    def test_sure_one_way_and_duplicate_occurrences(self):
        a = token("s1_w1", "est", "s1_w1 s1_w2 s1_w1",
                  "#aligned-text-eng *[data-alpheios_align_word=s1_w1],s1_w2 s1_w1")
        b = token("s1_w1", "is", "s1_w1", "#aligned-text-lat *[data-alpheios_align_word=s1_w1]") + token("s1_w2", "it")
        rows, audit = parse_page(page(a, b), "example")
        self.assertEqual(rows[0]["sure"], [[0, 0]])
        self.assertEqual(rows[0]["possible"], [[0, 1]])
        self.assertEqual(audit["repeatedLegacyRefs"], 1)
        self.assertEqual(audit["bareSelectorRefs"], 2)

    def test_hold_whole_ambiguous_segment(self):
        a = token("s1_w1", "est") * 2 + token("s2_w1", "et")
        b = token("s1_w1", "is") + token("s2_w1", "and")
        rows, audit = parse_page(page(a, b), "example")
        self.assertEqual([r["ref"] for r in rows], ["example:s2"])
        self.assertEqual(audit["heldSegments"], ["s1"])
        self.assertEqual(audit["duplicateIds"], 1)

    def test_selector_disagreement_is_held(self):
        a = token("s1_w1", "est", "s1_w1", "s1_w2")
        b = token("s1_w1", "is") + token("s1_w2", "it")
        rows, audit = parse_page(page(a, b), "example")
        self.assertEqual(rows, [])
        self.assertEqual(audit["disagreeingSelectorSets"], 1)

    def test_dangling_cross_segment_wrong_side_and_no_grant_rejected(self):
        for a,b in [
            (token("s1_w1", "est", "s1_w2", "s1_w2"),token("s1_w1", "is")),
            (token("s1_w1", "est", "s2_w1", "s2_w1")+token("s2_w1", "et"),token("s1_w1", "is")+token("s2_w1", "and")),
            (token("s1_w1", "est", "s1_w1", "#aligned-text-lat *[data-alpheios_align_word=s1_w1]"),token("s1_w1", "is")),
        ]:
            with self.assertRaises(ValueError):
                parse_page(page(a,b), "example")
        with self.assertRaises(ValueError):
            parse_page(page(token("s1_w1","est"),token("s1_w1","is")).replace(GRANT,""),"example")


if __name__ == "__main__":
    unittest.main()
