import tempfile
import unittest
from pathlib import Path

from build_dataset_index import (additional_reader_rows, compact_catalog, dataset_parser,
                                 reader_gap_ledger, reader_rows, reviewed_openiti)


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

    def test_mislabelled_eebo_xml_is_admitted_by_existing_tei_gate(self):
        authors = [{"id": "a", "name": "Author"}]
        works = [{"id": "a/w", "title": "Work"}]
        sources = [{"id": "a/w/eebo-tcp", "title": "EEBO", "licence": "CC0-1.0",
                    "rights": {"basis": "TCP CC0"}}]
        v = dict(id="eebo", author="a", work="w", source="eebo-tcp",
                 path="authors/a/works/w/eebo-tcp/en-a28927.xml", format="txt",
                 language="en", licence="CC0-1.0", bytes=100, sha256="f"*64,
                 credit="TCP", quality="TEI P5 XML (EEBO-TCP keyboarded transcription)")
        rows = additional_reader_rows(authors, works, sources, [v], [], "a"*40, {})
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0][1].split("\t")[-1], "tei-cited")
        ledger = reader_gap_ledger(authors, works, sources, [v], rows, {})
        self.assertEqual((ledger[0]["status"], ledger[0]["format"], ledger[0]["declaredFormat"]),
                         ("reader-mapped", "xml", "txt"))
        catalog = compact_catalog(authors, works, [v], rows, "a"*40, sources, ledger)
        self.assertEqual(catalog["works"][0][4][0][4], "xml")
        self.assertEqual(dataset_parser(dict(v, path=v["path"].replace("a28927", "b29316"))), "tei-cited")
        self.assertIsNone(dataset_parser(dict(v, source="unreviewed")))
        self.assertIsNone(dataset_parser(dict(v, quality="plain text")))
        self.assertIsNone(dataset_parser(dict(v, path=v["path"].replace("a28927", "unknown"))))
        self.assertFalse(additional_reader_rows(authors, works, sources,
                                                [dict(v, licence="unknown")], [], "a"*40, {}))

    def test_reviewed_openiti_reading_only_with_exact_tier_b_source(self):
        reviewed = reviewed_openiti()
        path, item = next((p, r) for p, r in reviewed.items() if r["author"] == "al-farabi")
        aid, work, source = path.split("/")[1], path.split("/")[3], path.split("/")[4]
        authors = [{"id": aid, "name": "al-Fārābī"}]
        works = [{"id": f"{aid}/{work}", "title": item["title"]}]
        revision = item["url"].split("/RELEASE/")[1].split("/")[0]
        licence = "CC-BY-NC-SA-4.0"
        basis = "OpenITI corpus grant https://kitab-project.org/docs/openITI"
        sr = dict(id=f"{aid}/{work}/{source}", licence=licence,
                  credit=item["credit"], url=item["meta_url"], download_url=item["url"],
                  rights={"basis": basis})
        v = dict(id="openiti", author=aid, work=work, source=source, path=path,
                 language="ar", format="txt", licence=licence, credit=item["credit"],
                 bytes=item["bytes"], sha256=item["sha256"], source_sha256=item["sha256"],
                 source_revision=revision, source_url=item["url"], attribution_url=item["meta_url"],
                 quality="pinned OpenITI mARkdown community transcription", rights_basis=basis,
                 licence_tier="B", store_eligible=False, commercial_training_candidate=False)
        def rows(variant, s=sr):
            return additional_reader_rows(authors, works, [s], [variant], [], "a"*40, reviewed)
        row = rows(v)
        self.assertEqual(len(row), 1)
        self.assertEqual(row[0][1].split("\t")[-1], "openiti")
        self.assertEqual(row[0][1].split("\t")[7], licence)
        self.assertFalse(rows(dict(v, sha256="f"*64)))
        self.assertFalse(rows(dict(v, store_eligible=True)))
        self.assertFalse(rows(dict(v, commercial_training_candidate=True)))
        self.assertFalse(rows(dict(v, source_revision="f"*40)))
        self.assertFalse(rows(dict(v, path=path.replace("-markdown", "-unreviewed"))))
        self.assertFalse(rows(v, dict(sr, licence="CC-BY-4.0")))
        self.assertFalse(rows(v, dict(sr, rights={"basis": basis, "pass": False})))

    def test_gap_ledger_distinguishes_reader_source_and_held_text(self):
        authors = [{"id": "a", "name": "Author"}]
        works = [{"id": "a/w", "title": "Work"}]
        sources = [{"id": "a/w/s", "title": "Source", "licence": "public_domain",
                    "rights": {"basis": "historical print"}}]
        base = dict(author="a", work="w", source="s", language="ar",
                    licence="public_domain", bytes=100, sha256="f"*64,
                    credit="Owner", quality="transcription")
        def var(i, name, fmt, **extra):
            return dict(base, id=i, path="authors/a/works/w/s/" + name, format=fmt, **extra)
        original = var("raw", "ar-wikitext.txt", "txt")
        text = var("reading", "ar-reading.txt", "txt", derived_from=original["path"],
                   derived_from_sha256="f"*64, conversion_type="wikitext-reading-v1",
                   conversion_verified=True)
        scan = var("scan", "ar-facsimile.pdf", "pdf")
        missing = dict(scan, id="scan2", language="he", path=scan["path"].replace("/ar-", "/he-"))
        blocked = dict(var("held", "held.txt", "txt"), licence="unknown")
        oversized = dict(var("huge", "huge.txt", "txt"), bytes=51_000_000)
        unsupported = var("xml", "raw.xml", "xml")
        variants = [original, text, scan, missing, blocked, oversized, unsupported]
        rows = additional_reader_rows(authors, works, sources, variants, [], "a"*40, {})
        ledger = reader_gap_ledger(authors, works, sources, variants, rows, {})
        self.assertEqual({r["id"]:r["status"] for r in ledger}, {
            "raw": "source-markup-with-reader", "reading": "reader-mapped",
            "scan": "facsimile-with-reader", "scan2": "facsimile-needs-text",
            "held": "rights-not-admitted", "huge": "oversized-text", "xml": "unsupported-format"})
        catalog = compact_catalog(authors, works, variants, rows, "a"*40, sources, ledger)
        self.assertEqual(catalog["counts"]["worksWithReader"], 1)
        self.assertEqual(sum(catalog["counts"]["readerStatusCounts"].values()), len(variants))
        self.assertEqual(catalog["works"][0][4][0][8], "source-markup-with-reader")

    def test_compact_alto_requires_pinned_parent_and_reading_signature(self):
        authors = [{"id": "a", "name": "Author"}]
        works = [{"id": "a/w", "title": "Work"}]
        sources = [{"id": "a/w/blb-3", "title": "BLB", "licence": "public_domain",
                    "rights": {"basis": "historical print"}}]
        original = dict(id="original", author="a", work="w", source="blb-3", language="und",
                        path="authors/a/works/w/blb-3/und-alto.xml", format="xml", licence="public_domain",
                        bytes=70_000_000, sha256="f"*64, credit="BLB", quality="raw OCR")
        derivative = dict(original, id="compact", path="authors/a/works/w/blb-3/und-lines-alto.xml",
                          bytes=2_000_000, sha256="e"*64, derived_from=original["path"],
                          derived_from_sha256=original["sha256"], conversion_type="alto-line-reading-v1",
                          conversion_verified=True, conversion_coverage={"pages":2,"blocks":3,"lines":4,
                              "characters":50,"reading_sha256":"b"*64})
        def build(v):
            return additional_reader_rows(authors, works, sources, [original,v], [], "a"*40, {})
        readers = build(derivative)
        self.assertEqual(len(readers),1)
        self.assertEqual(readers[0][1].split("\t")[-1],"alto")
        self.assertFalse(build(dict(derivative,derived_from_sha256="b"*64)))
        self.assertFalse(build(dict(derivative,conversion_coverage={})))
        ledger = reader_gap_ledger(authors, works, sources, [original,derivative], readers, {})
        self.assertEqual([r["status"] for r in ledger],["source-markup-with-reader","reader-mapped"])

    def test_malformed_index_fails_closed(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            root.joinpath("works.dart").write_text("case 'bad': return bad.rows;")
            with self.assertRaises((ValueError, KeyError)):
                reader_rows(root)


if __name__ == "__main__":
    unittest.main()
