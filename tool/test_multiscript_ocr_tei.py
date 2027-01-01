import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

from tool.multiscript_ocr_tei import (
    OCR_SPECS,
    parse_barb_1886_ocr,
    parse_freytag_1837_ocr,
    parse_sen_1841_ocr,
    parse_wahrmund_1870_ocr,
    parse_wahrmund_1887_ar_ocr,
    write_ocr_tei,
)


class MultiscriptOcrTeiTest(unittest.TestCase):
    def test_sen_1841_extracts_persian_script_headwords_and_senses(self) -> None:
        pages = [
            {
                "page": 60,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "۲",
                            "\u200fجام\u200e jam, a cup, or goblet; a mirror.",
                            "\u200fجامع\u200e jamia, a compiler, a collector ;",
                            "all, whole; a temple, mosque.",
                            "\u200fجان\u200e jan, the soul, life, spirit.",
                        ],
                    }
                ],
            }
        ]
        entries = parse_sen_1841_ocr(pages)
        self.assertEqual([e["headword"] for e in entries], ["جام", "جامع", "جان"])
        self.assertEqual(len(entries[0]["senses"]), 2)
        self.assertEqual(len(entries[1]["senses"]), 3)
        self.assertEqual(entries[1]["page"], 60)
        self.assertEqual(entries[1]["column"], 1)

    def test_barb_1886_extracts_romanized_persian_and_german_senses(self) -> None:
        pages = [
            {
                "page": 40,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "33",
                            "fyryst: fyrystäd senden,",
                            "schicken.",
                            "gah Ort; Zeit.",
                            "gabr Ketzer, Feueran-",
                            "beter.",
                        ],
                    }
                ],
            }
        ]
        entries = parse_barb_1886_ocr(pages)
        self.assertEqual([e["headword"] for e in entries], ["fyryst", "gah", "gabr"])
        self.assertEqual(entries[0]["pos"], "verb")
        self.assertEqual(entries[1]["pos"], "noun")
        self.assertEqual(len(entries[1]["senses"]), 2)
        self.assertIn("Feueranbeter.", entries[2]["body"])

    def test_wahrmund_1870_extracts_german_headwords_pos_and_arabic_senses(self) -> None:
        pages = [
            {
                "page": 100,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "Aussicht",
                            "Antimon s. n. \u200fكحل\u200e kahl; \u200fأصفهاني\u200e kohl isfahani.",
                            "Aussicht s. f. \u200fنظرة\u200e nazra ; \u200fمنظر\u200e manzar ; eine weite A.",
                        ],
                    }
                ],
            }
        ]
        entries = parse_wahrmund_1870_ocr(pages)
        self.assertEqual([e["headword"] for e in entries], ["Antimon", "Aussicht"])
        self.assertEqual(entries[0]["pos"], "noun")
        self.assertEqual(len(entries[0]["senses"]), 2)
        self.assertEqual(len(entries[1]["senses"]), 3)

        with tempfile.TemporaryDirectory() as tmp:
            _, tei_path = write_ocr_tei(
                OCR_SPECS["wahrmund-1870"],
                entries,
                Path(tmp),
                source_sha256="a" * 64,
            )
            root = ET.fromstring(tei_path.read_text(encoding="utf-8"))
            ns = {"tei": "http://www.tei-c.org/ns/1.0"}
            xml_entries = root.findall(".//tei:entry", ns)
            self.assertEqual(len(xml_entries), 2)
            self.assertEqual(xml_entries[0].findtext(".//tei:orth", namespaces=ns), "Antimon")
            self.assertEqual(
                xml_entries[0].findtext(".//tei:note[@type='review']", namespaces=ns),
                "needs_review",
            )

    def test_freytag_1837_and_wahrmund_1887_extract_edge_arabic_headwords_and_senses(self) -> None:
        freytag_pages = [
            {
                "page": 120,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "\u200fحَشّى\u200e Viscera ventris.",
                            "Stratum farctum : ut lectus.\u200f حشية",
                            "II. Limbo munivit vestem. V. Excepit ab aliorum numero c. من r.",
                            "\u200fحاشية\u200e Pl. \u200fحواشى\u200e Ora vestis; Domestici, asseclae; Tractus.",
                        ],
                    }
                ],
            }
        ]
        fr = parse_freytag_1837_ocr(freytag_pages)
        self.assertEqual([e["headword"] for e in fr], ["حشى", "حشية", "حاشية"])
        self.assertEqual(fr[0]["printed_headword"], "حَشّى")
        self.assertGreaterEqual(len(fr[1]["senses"]), 3)
        self.assertEqual(fr[2]["pos"], "noun")

        wahr_pages = [
            {
                "page": 120,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "afränse Frankreich ; europäisch.\u200f أفرنسة",
                            "ifdal Ueberlegenheit ; afdal pl v. فضل.\u200f أفضال",
                        ],
                    }
                ],
            }
        ]
        wh = parse_wahrmund_1887_ar_ocr(wahr_pages)
        self.assertEqual([e["headword"] for e in wh], ["أفرنسة", "أفضال"])
        self.assertEqual(len(wh[0]["senses"]), 2)
        self.assertEqual(wh[1]["pos"], "noun")


if __name__ == "__main__":
    unittest.main()
