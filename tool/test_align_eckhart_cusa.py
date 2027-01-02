"""Unit tests for EC-05 Eckhart & Cusa concordance-anchored stand-off alignments."""
from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import align_eckhart_cusa as aec
import align_pair


def _pack(pack_id: str, lang: str, texts: list[str]) -> dict:
    passages = []
    total_toks = 0
    for idx, txt in enumerate(texts):
        toks = txt.split()
        after = [" " if i + 1 < len(toks) else "" for i in range(len(toks))]
        passages.append({"index": idx, "ref": str(idx + 1), "tokens": toks, "after": after})
        total_toks += len(toks)
    return {
        "info": {
            "id": pack_id,
            "title": pack_id,
            "author": "Meister Eckhart",
            "language": lang,
            "edition": "test",
            "revision": "rev1",
            "licence": "CC0-1.0",
            "references": "paragraph",
            "passageCount": len(passages),
            "tokenCount": total_toks,
        },
        "passages": passages,
    }


class AlignEckhartCusaTest(unittest.TestCase):
    def test_roman_to_int(self) -> None:
        self.assertEqual(aec.roman_to_int("I"), 1)
        self.assertEqual(aec.roman_to_int("IIII"), 4)
        self.assertEqual(aec.roman_to_int("XLIV"), 44)
        self.assertEqual(aec.roman_to_int("XCVIII"), 98)
        self.assertEqual(aec.roman_to_int("CX"), 110)
        self.assertIsNone(aec.roman_to_int("ZZZ"))

    def test_paradisus_and_pfeiffer_non_monotonic_anchoring(self) -> None:
        # DW 38 = Paradisus 4 = Pfeiffer 29; DW 9 = Paradisus 33 = Pfeiffer 84
        src = _pack(
            "paradisus-test",
            "gmh",
            [
                "=== Paradisus 1 | eckhart.pr.dw87 | DW 87 ===",
                "Ecce dies veniunt sprichet der prophête.",
                "=== Paradisus 4 | eckhart.pr.dw38 | DW 38 ===",
                "In illo tempore missus est angelus Gabriel. Got hât gesant sînen engel.",
                "=== Paradisus 33 | eckhart.pr.dw9 | DW 9 ===",
                "Quasi stella matutina. Diu sêle ist ein bilde gotes in der wârheit.",
            ],
        )
        # Build Pfeiffer passages with XXIX (29) and LXXXIV (84) plus an unrelated sermon I.
        pf_texts = ["I.", "Unrelated sermon one."]
        for n in range(2, 29):
            pf_texts.append(f"{self._to_roman(n)}.")
            pf_texts.append(f"Filler sermon {n}.")
        pf_texts.extend([
            "XXIX.",
            "In illo tempore missus est angelus Gabriel. Got hât gesant sînen engel zuo der sêle.",
        ])
        for n in range(30, 84):
            pf_texts.append(f"{self._to_roman(n)}.")
            pf_texts.append(f"Filler sermon {n}.")
        pf_texts.extend([
            "LXXXIV.",
            "Quasi stella matutina. Diu sêle ist ein bilde gotes und der wârheit.",
        ])
        tgt = _pack("pfeiffer-test", "gmh", pf_texts)

        anchors = aec.build_concordance_anchors(src, tgt, "eckhart-paradisus-pfeiffer")
        self.assertEqual(len(anchors), 2)

        with tempfile.TemporaryDirectory() as td:
            terms_path = Path(td) / "terms.json"
            terms_path.write_text(
                json.dumps({
                    "concepts": [
                        {
                            "id": "soul",
                            "label": "Soul",
                            "expressions": [
                                {"language": "de", "script": "Latn", "forms": ["Seele"]},
                                {"language": "en", "script": "Latn", "forms": ["soul"]},
                            ],
                        },
                        {
                            "id": "god",
                            "label": "God",
                            "expressions": [
                                {"language": "de", "script": "Latn", "forms": ["Gott"]},
                                {"language": "en", "script": "Latn", "forms": ["God"]},
                            ],
                        },
                    ]
                }),
                encoding="utf-8",
            )
            terms = align_pair.TerminologyIndex(terms_path)
            enc = align_pair.DenseEncoder("none")
            doc, receipt = align_pair.align_packs(src, tgt, terms, enc, anchored_sections=anchors)

        self.assertEqual(doc["schemaVersion"], 2)
        self.assertGreaterEqual(receipt["paragraphUnitsAligned"], 2)
        self.assertGreaterEqual(receipt["wordLinksTotal"], 4)
        self.assertGreater(receipt["terminologyAnchorHits"], 0)
        # Unmatched Paradisus 1 (refs "1", "2") must remain omitted, never paired with Pfeiffer I
        p_units = [u for u in doc["units"] if u["granularity"] == "paragraph"]
        par1_units = [u for u in p_units if any(s["ref"] in ("1", "2") for s in u["source"])]
        self.assertTrue(par1_units)
        for u in par1_units:
            self.assertEqual(u["target"], [])

    def test_abegescheidenheit_field_anchoring(self) -> None:
        src = _pack(
            "vab-test",
            "gmh",
            [
                "VON ABEGESCHEIDENHEIT.",
                "Ich habe der geschrift vil gelesen, beide von heidenischen meistern unde von wîssagen.",
                "Von der wâren abegescheidenheit der sêle in gote.",
            ],
        )
        tgt = _pack(
            "field-test",
            "en",
            [
                'ST JOHN vi. 44.—"No one can come unto Me."',
                "Our Lord Jesus Christ hath spoken these words.",
                'ST Luke x. 42.—"One thing is needful."',
                "I have read many writings both of heathen philosophers and inspired prophets.",
                "Of true detachment of the soul in God.",
                'ST. LUKE i. 28.—"Hail, thou that art highly favoured."',
                "The angel Gabriel came unto Mary.",
            ],
        )
        anchors = aec.build_concordance_anchors(src, tgt, "eckhart-abegescheidenheit-field")
        self.assertEqual(anchors, [([0, 1, 2], [2, 3, 4])])

    @staticmethod
    def _to_roman(n: int) -> str:
        vals = [
            (100, "C"), (90, "XC"), (50, "L"), (40, "XL"),
            (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I"),
        ]
        out = []
        for v, sym in vals:
            while n >= v:
                out.append(sym)
                n -= v
        return "".join(out)


if __name__ == "__main__":
    unittest.main()
