import argparse
import gzip
import json
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

from tool.batch_ocr_lexicon import run_merge
from tool.multiscript_ocr_tei import (
    OCR_SPECS,
    load_pages_jsonl,
    parse_alexandre_1861_ocr,
    parse_barb_1886_ocr,
    parse_bretschneider_1840_ocr,
    parse_freytag_1837_ocr,
    parse_pape_1864_ocr,
    parse_quicherat_1892_ocr,
    parse_sen_1841_ocr,
    parse_steingass_1882_en_ar_ocr,
    parse_steingass_1892_fa_ocr,
    parse_vullers_1855_ocr,
    parse_vullers_1864_vol2_ocr,
    parse_wahrmund_1870_ocr,
    parse_wahrmund_1887_ar_ocr,
    parse_zenker_1866_ocr,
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

    def test_zenker_1866_and_vullers_1855_multivolume_parsers_and_merge(self) -> None:
        zenker_pages = [
            {
                "volume": "1",
                "volume_order": 1,
                "page": 15,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "Sbst. lieu cultivé | bewohnter Ort; Stadt.\u200f آباد",
                        ],
                    }
                ],
            },
            {
                "volume": "2",
                "volume_order": 2,
                "page": 100,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "\u200fساغر\u200e Sbst. verre à boire | Trinkglas; Becher.",
                            "\u200fساغره\u200e Adj. sourd. | taub.",
                        ],
                    }
                ],
            },
        ]
        zk = parse_zenker_1866_ocr(zenker_pages)
        self.assertEqual([e["headword"] for e in zk], ["آباد", "ساغر", "ساغره"])
        self.assertEqual(zk[0]["volume"], "1")
        self.assertEqual(zk[1]["volume"], "2")
        self.assertEqual(zk[1]["pos"], "noun")
        self.assertEqual(zk[2]["pos"], "adj")
        self.assertGreaterEqual(len(zk[1]["senses"]), 3)

        vullers_pages = [
            {
                "volume": "1",
                "volume_order": 1,
                "page": 25,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "11 اسپ",
                            "(ignis fumi expers) met. sol; 2) ira; 3) vinum rubrum.\u200f آتش",
                        ],
                    }
                ],
            },
            {
                "volume": "suppl",
                "volume_order": 2,
                "page": 40,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "\u200fآزتریدن\u200e clamorem, strepitum edere; 2) parare, apparare; 3) certiorem facere.",
                        ],
                    }
                ],
            },
        ]
        vu = parse_vullers_1855_ocr(vullers_pages)
        self.assertEqual([e["headword"] for e in vu], ["آتش", "آزتریدن"])
        self.assertEqual(len(vu[0]["senses"]), 3)
        self.assertEqual(vu[1]["pos"], "verb")
        self.assertEqual(vu[1]["volume"], "suppl")

        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            s1 = tmp_dir / "vullers-1855-ocr.shard_0.jsonl"
            s2 = tmp_dir / "vullers-1855-ocr.shard_1.jsonl"
            s1.write_text(
                json.dumps({**vullers_pages[0], "pdf_sha256": "1" * 64, "pdf_bytes": 100, "pdf_total_pages": 976, "script_counts": {"latin": 10, "arabic": 5}}) + "\n",
                encoding="utf-8",
            )
            s2.write_text(
                json.dumps({**vullers_pages[1], "pdf_sha256": "2" * 64, "pdf_bytes": 50, "pdf_total_pages": 154, "script_counts": {"latin": 20, "arabic": 8}}) + "\n",
                encoding="utf-8",
            )
            out_gz = tmp_dir / "merged.pages.jsonl.gz"
            meta_json = tmp_dir / "meta.json"
            run_merge(argparse.Namespace(inputs=[s2, s1], out=out_gz, meta_out=meta_json))
            merged = load_pages_jsonl(out_gz)
            self.assertEqual([(p["volume"], p["page"]) for p in merged], [("1", 25), ("suppl", 40)])
            meta = json.loads(meta_json.read_text(encoding="utf-8"))
            self.assertEqual(meta["pdf_total_pages"], 1130)
            self.assertEqual(len(meta["volumes"]), 2)

    def test_vullers_1864_vol2_mdz_preserves_bsb_canvas_provenance(self) -> None:
        pages = [
            {
                "volume": "bsb10522330",
                "volume_order": 1,
                "page": 15,
                "canvas_label": "8 (0015)",
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "\u200fراست\u200e n. c. rectus, verus; 2) probus, sincerus.",
                        ],
                    }
                ],
            },
            {
                "volume": "bsb11451720",
                "volume_order": 2,
                "page": 11,
                "canvas_label": "757 (0011)",
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "\u200fکردن\u200e facere, agere; 2) constituere.",
                        ],
                    }
                ],
            },
        ]
        entries = parse_vullers_1864_vol2_ocr(pages)
        self.assertEqual([e["headword"] for e in entries], ["راست", "کردن"])
        self.assertEqual(entries[0]["pos"], "noun")
        self.assertEqual(entries[1]["pos"], "verb")
        self.assertIn("bsb10522330", entries[0]["volume"])
        self.assertIn("8 (0015)", entries[0]["volume"])
        self.assertEqual(OCR_SPECS["vullers-1864-vol2"].licence, "LicenseRef-NoC-NC-1.0")
        self.assertIn("digitized by Google", OCR_SPECS["vullers-1864-vol2"].credit)

    def test_pape_1864_extracts_polytonic_greek_and_german_senses(self) -> None:
        pages = [
            {
                "volume": "1",
                "volume_order": 1,
                "page": 150,
                "canvas_label": "0150",
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "182 ᾿Αμφιπεριίσταμαι",
                            "γοντο, die Aerzte waren um ſie geſchäftig, pflegten ſie,",
                            "ἀμφι-περι-ίσταμαι, ſich rings umherſtellen, τινά, um Einen, Qu. Sm. 3, 201.",
                            "a ἀμφι-περι-κλάω, rings umher zerbrechen.",
                            "ἀμφι-πλίσσω (umfalten), die Beine ausſpreizen, Poll. 2, 172.",
                        ],
                    }
                ],
            },
            {
                "volume": "2",
                "volume_order": 2,
                "page": 150,
                "canvas_label": "0150",
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "142 Μεταβολία",
                            "| μετα-βολικός, ή, όν, zur Veränderung, bef. zum Waarenumtauſch gehörig — Bei den Gramm. ſind μεταβολικά die vocales ancipites.",
                            "μετα-βούλευμα, τό, der geänderte Beſchluß, Sp.",
                        ],
                    }
                ],
            },
        ]
        entries = parse_pape_1864_ocr(pages)
        self.assertEqual(
            [e["headword"] for e in entries],
            ["ἀμφιπεριίσταμαι", "ἀμφιπερικλάω", "ἀμφιπλίσσω", "μεταβολικός", "μεταβούλευμα"],
        )
        self.assertEqual(entries[0]["printed_headword"], "ἀμφι-περι-ίσταμαι")
        self.assertEqual(entries[0]["pos"], "verb")
        self.assertIn("sich rings umherstellen", entries[0]["body"])
        self.assertEqual(entries[3]["pos"], "adj")
        self.assertEqual(len(entries[3]["senses"]), 2)
        self.assertEqual(entries[4]["pos"], "noun")
        self.assertIn("Beschluß", entries[4]["body"])
        self.assertIn("scan 0150", entries[0]["volume"])

        with tempfile.TemporaryDirectory() as tmp:
            _, tei_path = write_ocr_tei(
                OCR_SPECS["pape-1864"],
                entries,
                Path(tmp),
                source_sha256="b" * 64,
            )
            root = ET.fromstring(tei_path.read_text(encoding="utf-8"))
            ns = {"tei": "http://www.tei-c.org/ns/1.0"}
            orths = [el.text for el in root.findall(".//tei:entry[1]//tei:orth", ns)]
            self.assertEqual(orths, ["ἀμφιπεριίσταμαι", "ἀμφι-περι-ίσταμαι"])

    def test_bretschneider_1840_extracts_greek_to_latin_entries(self) -> None:
        pages = [
            {
                "page": 60,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "46 ΑΠΟΚ—",
                            "; ᾿Ἀπόκρισις» εως, ἡ, (ab ἀποκρίνομαι, quod vid.) responsio, Luc. 2, 47. — 2) sermo alloquentis.",
                            "Κρημνός. οῦ, ὁ, (a κρεμάννυμι) declivitas loci, locus praeruptus; praecipitium. Matth. 8, 32.",
                            "Δίψυχος, ov, (ex δίς et ψυχή) proprie: divisus mente, ambiguus; dubius, incertus. Iac. 1, 8.",
                        ],
                    }
                ],
            }
        ]
        entries = parse_bretschneider_1840_ocr(pages)
        self.assertEqual([e["headword"] for e in entries], ["ἀπόκρισις", "κρημνός", "δίψυχος"])
        self.assertEqual(entries[0]["printed_headword"], "Ἀπόκρισις")
        self.assertEqual(entries[0]["pos"], "noun")
        self.assertEqual(len(entries[0]["senses"]), 2)
        self.assertEqual(entries[1]["pos"], "noun")
        self.assertEqual(entries[2]["pos"], "adj")
        self.assertGreaterEqual(len(entries[2]["senses"]), 2)

    def test_steingass_1892_fa_and_1882_en_ar_parsers(self) -> None:
        fa_pages = [
            {
                "page": 100,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "۱ اک",
                            "A \u200fاکتساب\u200e iktisab (v.n. 8 of \u200fکسب\u200e), Gaining, acquiring; striving to gain.",
                            "A \u200fاکتم\u200e aktam, Gor-bellied, satiated.",
                            "\u200fیکرو\u200e yak-ru, Unanimous; sincere, pure ;—yak-ru kardan, To give up.",
                        ],
                    }
                ],
            }
        ]
        fa = parse_steingass_1892_fa_ocr(fa_pages)
        self.assertEqual([e["headword"] for e in fa], ["اکتساب", "اکتم", "یکرو"])
        self.assertEqual(fa[0]["romanized"], "iktisab")
        self.assertEqual(fa[0]["pos"], "verb")
        self.assertGreaterEqual(len(fa[0]["senses"]), 2)
        self.assertEqual(fa[2]["romanized"], "yak-ru")

        with tempfile.TemporaryDirectory() as tmp:
            _, tei_path = write_ocr_tei(
                OCR_SPECS["steingass-1892-fa"],
                fa,
                Path(tmp),
                source_sha256="c" * 64,
            )
            root = ET.fromstring(tei_path.read_text(encoding="utf-8"))
            ns = {"tei": "http://www.tei-c.org/ns/1.0"}
            orths = [el.text for el in root.findall(".//tei:entry[1]//tei:orth", ns)]
            self.assertEqual(orths, ["اکتساب", "iktisab"])

        en_pages = [
            {
                "page": 15,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "Abs]",
                            "ABSOLVE, v. \u200fغفر\u200e gafar, yagfir; \u200fأغتفر\u200e igtafar, yagtafir.",
                            "ABSORB, 2. (imbibe) \u200fشرب\u200e sarib, yasrab.—(wholly to engage) \u200fشغل\u200e sagal.",
                            "VELLUM, 8. \u200fرق\u200e raqq (pl. \u200fرقوق\u200e ruquq).",
                        ],
                    }
                ],
            }
        ]
        en = parse_steingass_1882_en_ar_ocr(en_pages)
        self.assertEqual([e["headword"] for e in en], ["absolve", "absorb", "vellum"])
        self.assertEqual(en[0]["pos"], "verb")
        self.assertEqual(en[1]["pos"], "verb")
        self.assertEqual(len(en[1]["senses"]), 2)
        self.assertEqual(en[2]["pos"], "noun")

    def test_alexandre_1861_and_quicherat_1892_parsers(self) -> None:
        alex_pages = [
            {
                "page": 120,
                "columns": [
                    {
                        "column": 1,
                        "lines": [
                            "98 ANA",
                            "ἡ Ἀνακτορία, ας (ἡ), Poët. empire, souveraineté. R. ἀνάσσω.",
                            "* Ἀνακτόριος, α, ον, Poët. royal, d'un maître || consacré aux Dioscures.",
                            "Ἀνάκωλος, ος, ον, qui ne descend que jusqu'aux genoux.",
                        ],
                    }
                ],
            }
        ]
        alex = parse_alexandre_1861_ocr(alex_pages)
        self.assertEqual([e["headword"] for e in alex], ["ἀνακτορία", "ἀνακτόριος", "ἀνάκωλος"])
        self.assertEqual(alex[0]["printed_headword"], "Ἀνακτορία")
        self.assertEqual(alex[0]["pos"], "noun")
        self.assertEqual(alex[1]["pos"], "adj")
        self.assertEqual(len(alex[1]["senses"]), 2)
        self.assertEqual(alex[2]["pos"], "adj")

        quich_txt = (
            "ANI\n"
            "æstifér, éra, érum, qui amène la chaleur : canis æstifer VIRG. | chaud : æstiferæ arva.\n"
            "æstimätio, ônis, f. 1° estimation, appréciation; 2° prix, valeur.\n"
            "1. cÿpärissus, i, f. VIRG. cyprès (arbre).\n"
            "CYR\n"
            "2. Cÿpärissus, i, m. OV. Cyparissus || STAT. ancien nom d'Anticyre.\n"
        )
        with tempfile.TemporaryDirectory() as tmp:
            txt_path = Path(tmp) / "quich.txt"
            txt_path.write_text(quich_txt, encoding="utf-8")
            quich_pages = load_pages_jsonl(txt_path)
            quich = parse_quicherat_1892_ocr(quich_pages)
            self.assertEqual(
                [e["headword"] for e in quich],
                ["aestifer", "aestimatio", "cyparissus", "cyparissus"],
            )
            self.assertEqual(quich[0]["pos"], "adj")
            self.assertEqual(len(quich[0]["senses"]), 2)
            self.assertEqual(quich[1]["pos"], "noun")
            self.assertGreaterEqual(len(quich[1]["senses"]), 2)
            self.assertEqual(quich[2]["pos"], "noun")
            self.assertEqual(quich[2]["printed_headword"], "1. cÿpärissus")
            self.assertEqual(quich[3]["pos"], "noun")
            self.assertEqual(len(quich[3]["senses"]), 2)

            _, tei_path = write_ocr_tei(
                OCR_SPECS["quicherat-1892"],
                quich,
                Path(tmp) / "out",
                source_sha256="d" * 64,
            )
            root = ET.fromstring(tei_path.read_text(encoding="utf-8"))
            ns = {"tei": "http://www.tei-c.org/ns/1.0"}
            orths = [el.text for el in root.findall(".//tei:entry[1]//tei:orth", ns)]
            self.assertEqual(orths, ["aestifer", "æstifér"])


if __name__ == "__main__":
    unittest.main()
