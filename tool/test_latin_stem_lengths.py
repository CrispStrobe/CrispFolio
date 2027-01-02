import hashlib
import re
import unittest
from unittest.mock import patch

from latin_stem_lengths import OUTPUT, collect, fold, render, vocabulary


class LatinStemLengthsTest(unittest.TestCase):
    def test_require_digest_and_latin_to_english_boundaries(self):
        with self.assertRaisesRegex(ValueError, "digest"):
            vocabulary(b"unverified")
        lines = [""] * 18077
        lines[0] = "«rēx, rēgis», m."
        lines[15959:15961] = ["LATIN-ENGLISH VOCABULARY", "«hōra, -ae», f."]
        lines[18075:] = ["ENGLISH-LATIN VOCABULARY", "«lūx, lūcis», f."]
        data = "\r\n".join(lines).encode()
        with patch("latin_stem_lengths.DIGEST", hashlib.sha256(data).hexdigest()):
            self.assertEqual(collect(vocabulary(data)), {"noun:hora": "hōr"})

    def test_distinct_verb_systems_and_unchanged_initial_prefix(self):
        entries = collect(
            [
                "«videō, -ēre, vīdī, vīsus», _see_",
                "«legō, -ere, lēgī, lēctus»",
                "«dīcō, -ere, dīxī, dictus»",
                "«dūcō, -ere, dūxī, ductus»",
                "«ad-dūcō, -ere, -dūxī, -ductus»",
                "«creō, -āre, -āvī, -ātus»",
                "«nūntiō, -āre, -āvī, -ātus»",
                "«rēx, rēgis», m.",
                "«clārus, -a, -um», adj.",
                "«nōn», adv. _not_",
                "«dē», prep, with abl.",
                "«sī», conj.",
            ]
        )
        self.assertEqual(
            entries,
            {
                "perfect:uideo": "vīd",
                "perfect:lego": "lēg",
                "perfect:dico": "dīx",
                "verb:duco": "dūc",
                "perfect:duco": "dūx",
                "verb:adduco": "addūc",
                "perfect:adduco": "addūx",
                "perfect:creo": "creāv",
                "verb:nuntio": "nūnti",
                "perfect:nuntio": "nūntiāv",
                "noun:rex": "rē",
                "adj:clarus": "clār",
                "adv:non": "nōn",
                "prep:de": "dē",
                "conj:si": "sī",
            },
        )
        self.assertEqual(fold("JŪVŌ"), "iuuo")

    def test_reject_conflicts_names_examples_and_grammatical_endings(self):
        self.assertEqual(
            collect(
                [
                    "«mālum, -ī», n.",
                    "«ōs, ōris», n.",
                    "«līber, -brī», m.",
                    "«mūra, -ae», f.",
                    "«mura, -ae», f.",
                    "«Rōma, -ae», f.",
                    "«servus, -ī», m. [[«rēx, rēgis», m.]]",
                    "  «rēx, rēgis», m.",
                    "«patriā», _in the country_",
                    "«amō, -āre, ----, ----»",
                ]
            ),
            {},
        )

    def test_generated_entries_are_aligned_and_reproducible(self):
        text = OUTPUT.read_text(encoding="utf-8")
        entries = dict(re.findall(r"^  '([^']+)': '([^']+)',", text, re.MULTILINE))
        self.assertEqual(render(entries), text)
        self.assertGreater(len(entries), 400)
        for key, stem in entries.items():
            pos, lemma = key.split(":")
            self.assertEqual(fold(lemma), lemma)
            if pos != "perfect":
                self.assertTrue(lemma.startswith(fold(stem)), key)
            self.assertRegex(stem, "[āēīōūȳ]")


if __name__ == "__main__":
    unittest.main()
