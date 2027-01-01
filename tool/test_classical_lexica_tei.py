import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

from tool.classical_lexica_tei import (
    PINNED_WITNESSES,
    parse_ducange,
    parse_forcellini,
    parse_payne_smith,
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
            self.assertIn("needs_review", xml_entries[0].findtext(".//tei:note", namespaces=ns) or "")


if __name__ == "__main__":
    unittest.main()
