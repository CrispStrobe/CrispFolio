import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

from tool.classical_lexica_tei import (
    PINNED_WITNESSES,
    parse_ducange,
    parse_forcellini,
    parse_kazimirski,
    parse_payne_smith,
    parse_smith_hall,
    parse_steingass_ar,
    parse_steingass_fa,
    write_tei_and_jsonl,
)


class ClassicalLexicaTeiTest(unittest.TestCase):
    def test_forcellini_extracts_allcaps_headwords_and_skips_abbreviations(self) -> None:
        sample = (
            "II. Translate est amovere.\n"
            "ABJUGO, as, a. 1. (ab et jugo) separare a jugo.\n"
            "ABJUNGO, jungis, junxi, junctum, jungere, a. 3.\n"
            "separare, disjun¬\n"
            "gere.\n"
            "CF. 1. 2. Non est caput.\n"
        )
        entries = parse_forcellini(sample)
        self.assertEqual([e["headword"] for e in entries], ["abjugo", "abjungo"])
        self.assertIn("disjungere.", entries[1]["body"])
        self.assertEqual(entries[0]["status"], "needs_review")

    def test_ducange_handles_numbered_homographs(self) -> None:
        sample = (
            "1. OBTINERE. Occupare. Frontinus de aquaeductibus.\n"
            "2. OBTINERE, Vincere, victoriam obti-\n"
            "nere in bello.\n"
            "MS. Ecclesiae.\n"
        )
        entries = parse_ducange(sample)
        self.assertEqual([e["headword"] for e in entries], ["obtinere", "obtinere"])
        self.assertEqual([e["printed_headword"] for e in entries], ["1. OBTINERE", "2. OBTINERE"])
        self.assertIn("obtinere in bello.", entries[1]["body"])

    def test_steingass_fa_extracts_romanized_headwords_and_origin(self) -> None:
        sample = (
            "A. tex abras, Leprous.\n"
            "ey ab-rujt, A stone worn smooth by water.\n"
            "ye ab-khez, A spring, an issue of water.\n"
        )
        entries = parse_steingass_fa(sample)
        self.assertEqual([e["headword"] for e in entries], ["abras", "ab-rujt", "ab-khez"])
        self.assertEqual(entries[0]["origin"], "A")
        self.assertIn("Leprous.", entries[0]["body"])

    def test_payne_smith_extracts_vocalized_syriac_and_consonantal_lemma(self) -> None:
        sample = (
            "\n"
            "wid), .ܐܡ ܐܘܽܪܚܳܐ‎ rt. .ܐܪܚ‎ a) a way,\n"
            "road, journey.\n"
            "\n"
            "ܐܘܽܚ̣ܰܕ݁ܬ݁ܳܐ‎ pl. a riddle, dark saying.\n"
        )
        entries = parse_payne_smith(sample)
        self.assertEqual(len(entries), 2)
        self.assertEqual(entries[0]["headword"], "ܐܘܪܚܐ")
        self.assertEqual(entries[0]["printed_headword"], "ܐܘܽܪܚܳܐ")
        self.assertIn("road, journey.", entries[0]["body"])

    def test_write_tei_and_jsonl_produces_valid_xml(self) -> None:
        sample = "ABJURO, as, avi, atum, are, a. 1. negare cum jurejurando.\n"
        entries = parse_forcellini(sample)
        with tempfile.TemporaryDirectory() as tmp:
            jsonl_path, tei_path = write_tei_and_jsonl(
                PINNED_WITNESSES["forcellini"],
                entries,
                Path(tmp),
                source_sha256="0" * 64,
            )
            self.assertTrue(jsonl_path.exists())
            root = ET.fromstring(tei_path.read_text(encoding="utf-8"))
            ns = {"tei": "http://www.tei-c.org/ns/1.0"}
            xml_entries = root.findall(".//tei:entry", ns)
            self.assertEqual(len(xml_entries), 1)
            self.assertEqual(xml_entries[0].findtext(".//tei:orth", namespaces=ns), "abjuro")
            self.assertEqual(xml_entries[0].findtext(".//tei:gramGrp/tei:pos", namespaces=ns), "verb")
            review_note = xml_entries[0].find(".//tei:note[@type='review']", ns)
            self.assertIsNotNone(review_note)
            self.assertEqual(review_note.text, "needs_review")

    def test_parsers_distinguish_multiple_senses_stems_and_etymology(self) -> None:
        forc = parse_forcellini(
            "RATIO, onis, f. computus, calculus. § 1. Supputatio pecuniae. § 2. Facultas mentis.\n"
        )
        self.assertEqual(forc[0]["pos"], "noun")
        self.assertGreaterEqual(len(forc[0]["senses"]), 3)
        self.assertEqual([s["n"] for s in forc[0]["senses"][1:]], ["1", "2"])

        stein = parse_steingass_fa(
            "A. آب ab, s. Water, splendour; dignity, honour; edge of a sword.\n"
        )
        self.assertEqual(stein[0]["etym"], "Arabic")
        self.assertEqual(stein[0]["pos"], "noun")
        self.assertEqual(len(stein[0]["senses"]), 3)

        ps = parse_payne_smith(
            "\n"
            "ܩܰܕܶܫ‎ verb Peal to be holy. Pa. to hallow, consecrate. Ethpa. to be sanctified.\n"
        )
        self.assertEqual(ps[0]["headword"], "ܩܕܫ")
        self.assertEqual([s["n"] for s in ps[0]["senses"]], ["Peal", "Pa", "Ethpa"])

    def test_wave2_parsers_smith_hall_steingass_ar_and_kazimirski(self) -> None:
        sh = parse_smith_hall(
            "\n"
            "administration: |. Execution, management : 1, administratio, Cic. "
            "II. The persons constituting the government : gubernatores, Cic.\n"
            "\n"
            "apply : A, Trans.: 1. To lay or put on: adhibeo, 2. 2. admoveo, 2.\n"
        )
        self.assertEqual([e["headword"] for e in sh], ["administration", "apply"])
        self.assertEqual([s["n"] for s in sh[0]["senses"]], ["I", "II"])
        self.assertEqual(sh[1]["pos"], "verb")

        sa = parse_steingass_ar(
            "\n"
            "fakar, u, INF. fakr, think, ponder over ; — II. tafkir, remind ; — V. tafakkur, meditate.\u200f (فكر)\n"
            "\n"
            "باغ bag, pl. bagat, garden (Pers.) ; orchard.\n"
        )
        self.assertEqual([e["headword"] for e in sa], ["فكر", "باغ"])
        self.assertEqual(sa[0]["pos"], "verb")
        self.assertEqual([s["n"] for s in sa[0]["senses"]], ["I", "II", "V"])
        self.assertEqual(sa[1]["pos"], "noun")
        self.assertEqual(len(sa[1]["senses"]), 2)

        kz = parse_kazimirski(
            "\n"
            "قَابِلٌ 1° Qui vient, qui arrive à nous. 2. Futur, qui doit venir. 3. Prochain.\n"
            "\n"
            "ME 1. Noise without Arabic headword.\n"
            "\n"
            "قَابِلِيَةٌ fém. Aptitude, disposition pour quelque chose.\n",
            vol_tag="v2",
        )
        self.assertEqual([e["headword"] for e in kz], ["قابل", "قابلية"])
        self.assertEqual(kz[0]["printed_headword"], "قَابِلٌ")
        self.assertEqual([s["n"] for s in kz[0]["senses"]], ["1", "2", "3"])
        self.assertEqual(kz[1]["pos"], "noun")
        self.assertEqual(kz[0]["volume"], "v2")


if __name__ == "__main__":
    unittest.main()
