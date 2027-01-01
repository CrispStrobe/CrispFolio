import gzip
import json
import tempfile
import unittest
import zipfile
from pathlib import Path

from dehkhoda_full import convert, parse_article


class DehkhodaFullTest(unittest.TestCase):
    def test_parse_article_normalizes_persian_and_preserves_text(self):
        head, text = parse_article(
            '<article><h1 class="text-justify">كتاب</h1>'
            '<div class="content text-justify"> [ کَ ] (ع مص) نوشتن كتاب.\n'
            '<span style="color:orange">(ناظم)</span> </div></article>'
        )
        self.assertEqual(head, "کتاب")
        self.assertIn("نوشتن کتاب", text)
        self.assertIn("(ناظم)", text)

    def test_convert_keeps_source_ids_in_deterministic_jsonl(self):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            zpath = root / "dehkhoda.zip"
            with zipfile.ZipFile(zpath, "w") as z:
                z.writestr(
                    "dehkhoda/9/95907",
                    '<article><h1>تهييل</h1><div class="content text-justify">'
                    'فروريختن خاك و ريگ.</div></article>',
                )
                z.writestr(
                    "dehkhoda/20/208015",
                    '<article><h1>طباشير</h1><div class="content text-justify">'
                    'دواء سفيد.</div></article>',
                )
                z.writestr("README.txt", "ignored")
            out = root / "out.jsonl.gz"
            count = convert(zpath, out)
            self.assertEqual(count, 2)
            rows = [json.loads(line) for line in gzip.decompress(out.read_bytes()).decode().splitlines()]
            self.assertEqual([r["id"] for r in rows], ["9.95907", "20.208015"])
            self.assertEqual(rows[0]["headword"], "تهییل")
            self.assertEqual(rows[0]["source_file"], "9/95907")
            self.assertIn("فروریختن خاک و ریگ", rows[0]["text"])


if __name__ == "__main__":
    unittest.main()
