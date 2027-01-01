import gzip
from pathlib import Path
import tempfile
import unittest
from xml.etree import ElementTree as ET

from weiss_ocr_to_tei import Line, heading_lines, ocr_lines, outline, reading, remove_running_heads


class WeissIntakeTest(unittest.TestCase):
    def test_same_page_chapter_starts_are_distinct(self):
        lines = [
            Line("Fortsetzung des vorhergehenden Kapitels", 20, 85, 10, 20, 0, 0),
            Line("Dreiunddreißigstes Kapitel!)", 35, 75, 35, 20, 1, 0),
            Line("Es ist sehr gefährlich, das Studium", 20, 85, 50, 20, 2, 0),
            Line("Vierunddreißigstes Kapitel", 35, 75, 95, 20, 3, 0),
        ]
        self.assertEqual(
            heading_lines(
                lines, ["Dreiundreißigstes Kapitel", "Vierunddreißigstes Kapitel"]
            ),
            [1, 3],
        )
        self.assertEqual(heading_lines(lines, ["Zweiunddreißigstes Kapitel"]), [None])
        self.assertEqual(heading_lines(lines, ["33. Kapitel", "34. Kapitel"]), [1, 3])

    def test_tesseract_tsv_quotes_are_literal(self):
        blob = (
            "level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\twidth\theight\tconf\ttext\n"
            "1\t1\t0\t0\t0\t0\t0\t0\t1000\t1200\t-1\t\n"
            '5\t1\t1\t1\t1\t1\t15\t100\t20\t20\t90\t"fünf\n'
            "5\t1\t1\t1\t2\t1\t15\t130\t20\t20\t91\tUrsachen\n"
        )
        with tempfile.TemporaryDirectory() as folder:
            p = Path(folder) / "words.tsv.gz"
            p.write_bytes(gzip.compress(blob.encode()))
            _, lines = ocr_lines(p)
        self.assertEqual([line.text for line in lines], ['"fünf', "Ursachen"])

    def test_bookmark_repeats_do_not_create_chapters(self):
        with tempfile.TemporaryDirectory() as folder:
            p = Path(folder) / "volume.outline"
            p.write_text(
                '+\t"1. Kapitel."\t#page=19&view=Fit\n'
                '|\t\t"Seite 5"\t#page=19&view=Fit\n'
                '+\t"2. Kapitel."\t#page=19&view=Fit\n'
                '|\t\t"Seite 5"\t#page=19&view=Fit\n'
            )
            self.assertEqual(
                outline(p, 2), ([(19, "1. Kapitel"), (19, "2. Kapitel")], {19: "5"})
            )
            with self.assertRaisesRegex(ValueError, "expected 3"):
                outline(p, 3)

    def test_joining_line_hyphens_leaves_standalone_words_intact(self):
        self.assertEqual(
            reading(
                [
                    Line("Weizen-", 0, 10, 0, 1, 1, 1),
                    Line("brot und Fleisch", 0, 10, 1, 1, 1, 1),
                ]
            ),
            "Weizenbrot und Fleisch",
        )


    def test_running_title_and_page_number_leave_ordinal_slots(self):
        body = ET.fromstring("""
            <body><div n="1"><div n="intro">
              <pb n="1 p. 9"/><p>EINLEITUNG Qg</p><p>Die Wahrheit.</p>
              <pb n="1 p. 10"/><p>10</p><p>Die folgenden Sätze.</p>
              <pb n="1 p. 11"/><head>Elftes Kapitel</head><p>Gleichnisse.</p>
            </div></div></body>
        """)
        removed = remove_running_heads(body)
        self.assertEqual([row["ref"] for row in removed], ["1.intro.1", "1.intro.3"])
        self.assertEqual(
            [p.text for p in body.findall(".//p")],
            [None, "Die Wahrheit.", None, "Die folgenden Sätze.", "Gleichnisse."],
        )
        self.assertEqual(len(body.findall(".//pb")), 3)
        self.assertEqual(body.findtext(".//head"), "Elftes Kapitel")


if __name__ == "__main__":
    unittest.main()
