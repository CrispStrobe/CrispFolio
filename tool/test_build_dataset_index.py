import tempfile
import unittest
from pathlib import Path

from build_dataset_index import additional_reader_rows, compact_catalog, dataset_parser, reader_rows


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

    def test_generic_reader_only_for_cleared_text_and_verified_derivatives(self):
        authors = [{"id": "a", "name": "al-Fārābī"}]
        works = [{"id": "a/w", "author": "a", "title": "Book"}]
        sources = [{"id": "a/w/s", "title": "Dieterici 1892", "licence": "public_domain",
                    "rights": {"uri": "https://creativecommons.org/publicdomain/mark/1.0"}}]
        plain = dict(id="a/w/s/de", author="a", work="w", source="s",
                     path="authors/a/w/s/de.txt", language="de", format="txt",
                     licence="LicenseRef-Public-Domain", bytes=1000, sha256="f"*64,
                     quality="raw OCR", credit="Wellcome")
        # Catalogue paths follow authors/<author>/works/<work>/<source>.
        # Source ids omit the literal 'works' directory.
        plain["path"] = "authors/a/works/w/s/de.txt"
        pdf = dict(plain, id="pdf", path="authors/a/works/w/s/scan.pdf", format="pdf")
        blocked = dict(plain, id="held", path="authors/a/works/w/s/held.txt", licence="unknown")
        low = dict(plain, id="low", path="authors/a/works/w/s/low.txt",
                   derived_from=pdf["path"], page_coverage={"pass_gate": False})
        tei = dict(plain, id="tei", path="authors/a/works/w/s/ar-tei.xml", format="xml", language="ar")
        gz = dict(tei, id="tei-gz", path="authors/a/works/w/s/la-tei.xml.gz", format="gz", language="la")
        unknown_xml = dict(plain, id="rawxml", path="authors/a/works/w/s/ar.xml", format="xml")
        rows = additional_reader_rows(authors, works, sources,
                                      [plain, pdf, blocked, low, tei, gz, unknown_xml], [], "a"*40)
        self.assertEqual(len(rows), 3)
        self.assertTrue(all(c == "dataset-etext" for c, _ in rows))
        self.assertTrue(all("|" + "a"*40 + "|" + "f"*64 in row for _, row in rows))
        self.assertEqual(len(additional_reader_rows(authors, works, sources,
                                                    [plain, tei, gz], rows, "a"*40)), 0)

    def test_source_native_formats_and_unrelated_payloads(self):
        def parser(path, form, source, quality):
            return dataset_parser(dict(path=path, format=form, source=source, quality=quality))
        self.assertEqual(parser('en-a80952.xml', 'xml', 'eebo-tcp', 'TEI P5 XML'), 'tei-cited')
        self.assertEqual(parser('enm-tei.xml.gz', 'xml.gz', 'cme', 'transcription'), 'tei')
        self.assertEqual(parser('la-alto.xml', 'xml', 'blb-123', 'raw-ocr'), 'alto')
        self.assertEqual(parser('he-json.json', 'json', 'sefaria-archive-123', 'transcription'), 'sefaria')
        self.assertEqual(parser('en-pg123.txt', 'txt', 'project-gutenberg-123', 'transcription'), 'gutenberg')
        self.assertEqual(parser('en-pg74370.txt', 'txt', 'project-gutenberg', 'plain text'), 'gutenberg')
        self.assertEqual(parser('other.txt', 'txt', 'project-gutenbergiana', 'plain text'), 'plain')
        self.assertIsNone(parser('en-a80952.xml', 'xml', 'unknown', 'TEI P5 XML'))
        self.assertIsNone(parser('he-json.json', 'json', 'unknown', 'transcription'))
        self.assertIsNone(parser('ar-wikitext.txt', 'txt', 'wikisource-ws-ar-1', 'transcription'))
        self.assertIsNone(parser('scan.pdf', 'pdf', 'eebo-tcp', 'TEI P5 XML'))

    def test_malformed_index_fails_closed(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            root.joinpath("works.dart").write_text("case 'bad': return bad.rows;")
            with self.assertRaises((ValueError, KeyError)):
                reader_rows(root)


if __name__ == "__main__":
    unittest.main()
