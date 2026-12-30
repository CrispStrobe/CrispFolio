import tempfile
import unittest
from pathlib import Path

from build_dataset_index import compact_catalog, reader_rows


class DatasetIndexTest(unittest.TestCase):
    def test_exact_dispatcher_shards_and_path_mapping(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            root.joinpath("works.dart").write_text(
                "import 'a.g.dart' deferred as a;\nimport 'b.g.dart' deferred as b;\n"
                "switch (id) { case 'source': await a.loadLibrary(); "
                "await b.loadLibrary(); return a.rows + b.rows; default: return ''; }\n"
            )
            root.joinpath("a.g.dart").write_text(
                "const rows = r'''\nreader.ar\tar\t1\tAl-Farabi\tBook\tEdition\tauthors/a/works/w/s/ar.txt|hash\n''';\n"
            )
            root.joinpath("b.g.dart").write_text(
                "const rows = r'''\nreader.la\tla\t2\tAl-Farabi\tBook\tEdition\tauthors/a/works/w/s/la.txt|hash\n''';\n"
            )
            reader = reader_rows(root)
        self.assertEqual(len(reader), 2)
        data = compact_catalog(
            [{"id": "a", "name": "al-Fārābī"}],
            [{"id": "a/w", "author": "a", "title": "Book"}],
            [
                {"id": "v1", "author": "a", "work": "w", "path": "authors/a/works/w/s/ar.txt", "language": "ar"},
                {"id": "v2", "author": "a", "work": "w", "path": "authors/a/works/w/s/scan.pdf", "format": "pdf"},
            ],
            reader, "a" * 40,
        )
        self.assertEqual(data["counts"]["variants"], 2)
        self.assertEqual(data["counts"]["exactReaderPathMatches"], 1)
        self.assertEqual(data["works"][0][4][0][6], ["reader.ar"])
        self.assertEqual(data["works"][0][4][1][6], [])
        self.assertEqual(data["revision"], "a" * 40)

    def test_malformed_index_fails_closed(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            root.joinpath("works.dart").write_text("case 'bad': return bad.rows;")
            with self.assertRaises((ValueError, KeyError)):
                reader_rows(root)


if __name__ == "__main__":
    unittest.main()
