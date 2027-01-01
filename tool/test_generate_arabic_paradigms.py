import unittest

from generate_arabic_paradigms import build, row_key, signature


class ReferenceTests(unittest.TestCase):
    def test_exact_round_trip_before_grouping(self):
        noun = dict(lex="كِتَاب", root="ك.ت.ب", diac="كِتَابٌ",
                    pos="noun", stt="i", cas="n", num="s")
        dual = dict(noun, num="d", diac="كِتَابَانِ")
        plural = dict(noun, num="p", diac="كُتُبٌ")
        wrong_case = dict(dual, cas="a")
        clitic = dict(noun, prc2="wa_conj", diac="وَكِتَابٌ")

        class MockMorph:
            def call(self, lemma, features):
                return [noun, noun, dual, plural, wrong_case, clitic]

            def analyses(self, word):
                # The plural round trip returned a different headword.
                return {signature(a) for a in [noun, dual, dict(plural, lex="كَاتِب"), clitic]
                        if a["diac"] == word}

        tables = build(MockMorph(), {("noun", noun["lex"])})
        self.assertEqual(tables, {"كتب|كِتَاب|noun": {"n": {"s": {"كِتَابٌ"}, "d": {"كِتَابَانِ"}}}})

    def test_person_mood_and_voice(self):
        form = dict(pos="verb", per="2", gen="m", num="s", asp="c", vox="a", mod="i")
        self.assertEqual(row_key(form), "c2m")
        self.assertEqual(row_key(dict(form, asp="i", gen="f")), "i2f")
        self.assertEqual(row_key(dict(form, asp="p", per="1", gen="u", mod="na")), "p1")
        for change in (dict(asp="i", mod="j"), dict(asp="c", mod="e"), dict(vox="p"),
                       dict(per="3"), dict(enc0="1s_pron"), dict(asp="p", per="1", num="d")):
            self.assertIsNone(row_key(dict(form, **change)))

    def test_shared_gender_dual_and_separate_nominals(self):
        forms = [
            dict(lex="كَتَب", pos="verb", root="ك.ت.ب", per="2", gen="u",
                 num="d", asp="p", vox="a", mod="na", diac="كَتَبْتُمَا"),
            *(dict(lex="طَالِب", pos="noun", root="ط.ل.ب", gen=gen, num="s",
                   stt="i", cas="n", diac=word)
              for gen, word in [("m", "طَالِبٌ"), ("f", "طَالِبَةٌ")]),
        ]

        class MockMorph:
            def call(self, lemma, features):
                return [a for a in forms if a["lex"] == lemma]

            def analyses(self, word):
                return {signature(a) for a in forms if a["diac"] == word}

        tables = build(MockMorph(), {("noun", "طَالِب"), ("verb", "كَتَب")})
        self.assertEqual(tables["طلب|طَالِب|noun"]["fn"]["s"], {"طَالِبَةٌ"})
        self.assertEqual(tables["طلب|طَالِب|noun"]["mn"]["s"], {"طَالِبٌ"})
        for key in ["p2m", "p2f"]:
            self.assertEqual(tables["كتب|كَتَب|verb"][key]["d"], {"كَتَبْتُمَا"})

    def test_indefinite_only(self):
        for state in ("c", "d", "na"):
            self.assertIsNone(row_key(dict(pos="noun", num="p", cas="a", stt=state)))


if __name__ == "__main__":
    unittest.main()
