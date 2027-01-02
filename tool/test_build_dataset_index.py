import gzip
import json
import re
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path

from build_dataset_index import (build, additional_reader_rows, catalogue_review, compact_catalog, dataset_parser,
                                 reader_gap_ledger, reader_rows, reviewed_openiti, work_gaps, legacy_latin_matches,
                                 verified_scan, cleared_scans, PERSEUS_US,
                                 BKV_LICENCE, bkv_fingerprint, bkv_review, scholarly_pins, scholarly_fingerprint)


class DatasetIndexTest(unittest.TestCase):
    def test_catalogue_review_separates_works_and_flags_ambiguous_routes(self):
        authors = [{"id": "a"}]
        works = [{"id": "a/w"}, {"id": "a/empty"}]
        sources = [{"id": "a/w/s"}]
        v = dict(id="a/w/s/v", author="a", work="w", source="s", path="authors/a/book")
        reader = [("en", "one\ten\t1\tA\tB\tE\tauthors/a/book|pin")]
        self.assertEqual(catalogue_review(authors, works, sources, [v], reader), [])
        catalog = compact_catalog(authors, works, [v], reader, "a"*40, sources)
        self.assertEqual(catalog["counts"]["works"], 2)
        self.assertEqual(catalog["counts"]["worksWithReader"], 1)
        self.assertEqual(catalog["works"][0][4], [])
        reader.append(("en", "one\ten\t1\tA\tB\tE\tauthors/a/other"))
        issues = catalogue_review(authors, works, sources, [v, dict(v, work="bad")], reader)
        self.assertCountEqual([row["reason"] for row in issues], [
            "duplicate-variant", "duplicate-path", "variant-without-source",
            "variant-without-work", "reader-path-outside-index", "conflicting-reader-paths"])

    def test_work_holds_do_not_double_count_missing_editions(self):
        authors = [{"id": "a"}]
        works = [{"id": "a/" + w} for w in ("empty", "held", "readable")]
        variants = [dict(id=w + ext, author="a", work=w, path=w + ext)
                    for w in ("held", "readable") for ext in (".pdf", ".txt")]
        ledger = [dict(path=v["path"], status=status) for v, status in zip(variants, (
            "facsimile-needs-text", "rights-not-admitted", "facsimile-with-reader", "reader-mapped"))]
        reader = [("en", "one\ten\t1\tA\tB\tE\treadable.txt|pin")]
        gaps = list(work_gaps(compact_catalog(authors, works, variants, reader, "a"*40, ledger=ledger)))
        self.assertEqual([(g["id"], g["status"]) for g in gaps],
                         [("a/empty", "no-variants"), ("a/held", "multiple-holds")])
        self.assertEqual(len(gaps[1]["variants"]), 2)

    def test_mime_formats_require_compatible_payloads(self):
        self.assertEqual(dataset_parser(dict(format="text/plain", path="book.txt")), "plain")
        self.assertIsNone(dataset_parser(dict(format="text/plain", path="book.xml")))
        self.assertIsNone(dataset_parser(dict(format="text/plain", path="book-wikitext.txt")))
        tei = dict(format="application/tei+xml", path="a87711.xml", quality="proofread-tei")
        self.assertEqual(dataset_parser(tei), "tei-cited")
        self.assertIsNone(dataset_parser(dict(tei, path="a87711.html")))
        self.assertIsNone(dataset_parser(dict(tei, quality="unknown")))

    def test_legacy_latin_exact_identity(self):
        v = dict(author="archipoeta", work="archipoeta-carmina", language="la",
                 source="latin-library-extra", path="latin-library-extra/archipoeta-carmina.txt",
                 sha256="f6dc2d7bc38929cb6e6ef3389b0cf66dc9e98317fbdf5863bc90b1e234ea8203")
        self.assertTrue(legacy_latin_matches(v))
        for field in v:
            self.assertFalse(legacy_latin_matches(dict(v, **{field: "other"})), field)

    def test_scan_requires_clearance_and_exact_bytes(self):
        path = "authors/bonaventure/works/opera-omnia/quaracchi-1882-1902/t01a-la-ocr.txt"
        r = cleared_scans()[path]
        v = dict(r["catalog"], path=path, licence="Public domain (worldwide)",
                 bytes=r["mirror_bytes"], credit=r["rights"]["basis"],
                 sha256=r["source"]["sha256"], source_sha256=r["source"]["sha256"])
        self.assertTrue(verified_scan(v))
        for field in v:
            self.assertFalse(verified_scan(dict(v, **{field: "other"})), field)

    def test_perseus_us_download_requires_repository_and_jurisdiction(self):
        rev = PERSEUS_US["canonical-angLit"]
        repo = "PerseusDL/canonical-angLit"
        rel = "data/anon/beowulf/anon.beowulf.perseus-ang1.xml"
        url = f"https://raw.githubusercontent.com/{repo}/{rev}/{rel}"
        basis = "Tier B Creative Commons Attribution-ShareAlike 3.0 United States"
        v = dict(id="a/b/canonical-anglit/v", author="a", work="b", source="canonical-anglit",
                 path="perseus-other/canonical-angLit/" + rel, source_url=url, language="ang",
                 format="tei", licence="CC-BY-SA-3.0-US", bytes=310000, sha256="d"*64,
                 credit="Perseus", rights_basis=basis, quality="TEI edition from Perseus canonical repository;")
        source = dict(id="a/b/canonical-anglit", source_kind="tei", quality=v["quality"],
                      rights={"basis": basis}, credit="Perseus", licence=v["licence"],
                      url=f"https://github.com/{repo}/blob/{rev}/{rel}", download_url=url)

        def rows(**changes):
            return additional_reader_rows([dict(id="a", name="Anon")], [dict(id="a/b", title="Beowulf")],
                                          [dict(source, **changes)], [v], [], "e"*40, reviewed={})

        self.assertIn("CC-BY-SA-3.0-US", rows()[0][1])
        self.assertFalse(rows(licence="CC-BY-SA-3.0"))
        self.assertFalse(rows(download_url=url.replace(rev, "main")))
        self.assertFalse(rows(rights={"basis": basis, "pass": False}))

    def test_bkv_needs_both_audited_metadata_and_exact_pins(self):
        pins, _ = bkv_review()
        self.assertEqual(len(pins), 299)
        url = "https://bkv.unifr.ch/works/example/versions/demo"
        v = dict(id="a/b/demo/de-txt", author="a", work="b", source="demo",
                 path="authors/a/works/b/demo/de-txt.txt", language="de", format="txt",
                 licence=BKV_LICENCE, bytes=900, sha256="d"*64, credit="Source", quality="BKV")
        source = dict(id="a/b/demo", url=url, licence=BKV_LICENCE, credit="Source",
                      rights=dict(basis="Source", us_public_domain=True, eu_uk_public_domain=True,
                                  license=BKV_LICENCE, evidence=[url, "https://bkv.unifr.ch/about/copyrights"]))

        def rows(s=source, held=False, **changes):
            receipt = ({bkv_fingerprint(v, s)}, {url} if held else set())
            with patch("build_dataset_index.bkv_review", return_value=receipt):
                return additional_reader_rows([dict(id="a", name="Anon")], [dict(id="a/b", title="Text")],
                                              [s], [dict(v, **changes)], [], "e"*40, reviewed={})

        row = rows()[0][1].split("\t")
        self.assertEqual(row[15], "bkv")
        self.assertIn(url, row[8])
        self.assertFalse(rows(sha256="b"*64))
        self.assertFalse(rows(held=True))
        self.assertFalse(rows(dict(source, translator="Dionys Stiefenhofer")))
        self.assertFalse(rows(dict(source, rights=dict(source["rights"], eu_uk_public_domain=False))))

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
        self.assertEqual(dataset_parser(dict(v, path=v["path"].replace("a28927", "n29553"))), "tei-cited")
        self.assertIsNone(dataset_parser(dict(v, source="unreviewed")))
        self.assertIsNone(dataset_parser(dict(v, quality="plain text")))
        self.assertIsNone(dataset_parser(dict(v, path=v["path"].replace("a28927", "unknown"))))
        self.assertFalse(additional_reader_rows(authors, works, sources,
                                                [dict(v, licence="unknown")], [], "a"*40, {}))

    def test_reviewed_source_native_tei_and_exact_catalogue_mapping(self):
        authors = [{"id":"aeschylus","name":"Aeschylus"}]
        works = [{"id":"aeschylus/w","title":"Dramas"}]
        base = "https://github.com/OpenGreekAndLatin/german_trans-dev/blob/b05197ce93d5db522d6d85709362374c0d1d191d/"
        raw = "https://raw.githubusercontent.com/OpenGreekAndLatin/german_trans-dev/b05197ce93d5db522d6d85709362374c0d1d191d/"
        q = "TEI German translation from Open Greek and Latin; source edition notes are in the TEI header."
        v = dict(id="translation",author="aeschylus",work="w",source="german_trans_dev",
                 path="ogl-german-translations/german_trans-dev/aeschylus_1868.xml",
                 format="tei",language="de",licence="CC-BY-SA-4.0",quality=q,
                 bytes=10,sha256="f"*64,credit="Open Greek and Latin")
        source = dict(id="aeschylus/w/german_trans_dev",licence=v["licence"],quality=q,
                      source_kind="tei",url=base+"aeschylus_1868.xml",download_url=raw+"aeschylus_1868.xml",
                      rights={"basis":"Creative Commons Attribution-ShareAlike 4.0 International. Tier B"})
        def rows(variant, sr=source):
            return additional_reader_rows(authors,works,[sr],[variant],[],"a"*40,{})
        r = rows(v)
        self.assertEqual(len(r),1)
        self.assertEqual(r[0][1].split("\t")[-1],"tei-cited")
        ledger = reader_gap_ledger(authors,works,[source],[v],r,{})
        self.assertEqual(ledger[0]["status"],"reader-mapped")
        cat = compact_catalog(authors,works,[v],r,"a"*40,[source],ledger)
        self.assertEqual(cat["counts"]["worksWithReader"],1)
        self.assertEqual(cat["counts"]["exactReaderPathMatches"],1)
        self.assertFalse(rows(dict(v,path=v["path"].replace("aeschylus", "unreviewed"))))
        self.assertFalse(rows(dict(v,path=v["path"].replace("aeschylus", "../aeschylus"))))
        self.assertFalse(rows(dict(v,path=v["path"].replace("aeschylus", "unedited/aeschylus"))))
        self.assertFalse(rows(dict(v,language="en")))
        self.assertFalse(rows(v,dict(source,url=source["url"].replace("b05197", "a05197"))))
        self.assertFalse(rows(v,dict(source,rights={"basis":"unknown"})))

    def test_ancient_library_numbered_witness_and_archive_evidence(self):
        authors = [{"id":"pseudo-quintilian","name":"Pseudo-Quintilian"}]
        works = [{"id":"pseudo-quintilian/declamationes-minores-244","title":"Declamatio 244"}]
        q = "Public-domain print transcription from Ancient Library; reconstructed tokens/lines; not independently collated against the print edition."
        v = dict(id="declamation",author="pseudo-quintilian",work="declamationes-minores-244",
                 source="ancient-library",path="ancient-library-prints/pseudo-quintilian-declamationes-minores/1.xml",
                 format="tei",language="la",licence="LicenseRef-Public-Domain",quality=q,
                 bytes=10,sha256="f"*64,credit="Ancient Library")
        source = dict(id="pseudo-quintilian/declamationes-minores-244/ancient-library",licence=v["licence"],
                      quality=q,source_kind="tei",url="https://ancientlibrary.net/pseudo-quintilian-declamationes-minores/",
                      download_url="https://ancientlibrary.net/wp-content/uploads/ancientlibrary/texts/_bk/pseudo-quintilian-declamationes-minores.idx.json",
                      year="1884",edition="Ritter 1884",rights={"basis":"Public Domain Mark 1.0; public domain"})
        self.assertEqual(len(additional_reader_rows(authors,works,[source],[v],[],"a"*40,{})),1)
        self.assertFalse(additional_reader_rows(authors,works,[source],[dict(v,path=v["path"].replace("1.xml","2.xml"))],[],"a"*40,{}))
        a = dict(v,id="zip",author="herodotus",work="histories",source="standard-ebooks-macaulay-ace49670eda4",
                 quality="edited-transcription",format="zip",language="en",licence="CC0-1.0",
                 path="authors/herodotus/works/histories/standard-ebooks-macaulay-ace49670eda4/source-xhtml.zip")
        t = dict(a,id="tei",format="tei",path=a["path"].replace("source-xhtml.zip","en-tei.xml"))
        row = ("sample","id\ten\t1\tHerodotus\tHistories\tEdition\t"+t["path"])
        ledger=reader_gap_ledger([],[],[],[a,t],[row],{})
        self.assertEqual(ledger[0]["status"],"source-markup-with-reader")
        self.assertEqual(ledger[0]["relatedReaderPaths"],[t["path"]])

    def test_page_indexed_ocr_supersedes_raw_only_with_exact_pins(self):
        authors = [{"id":"a","name":"Al-Farabi"}]
        works = [{"id":"a/w","title":"Book"}]
        source = dict(id="a/w/internet-archive-test",licence="LicenseRef-Public-Domain",rights={"basis":"historical"})
        raw = dict(id="raw",author="a",work="w",source="internet-archive-test",
                   path="authors/a/works/w/internet-archive-test/de-raw-ocr.txt",format="txt",language="de",
                   licence="LicenseRef-Public-Domain",credit="source",quality="raw OCR",bytes=100,sha256="f"*64)
        new = dict(raw,id="derived",path=raw["path"].replace("raw-ocr","provider-page-ocr"),sha256="a"*64,
                   conversion_type="ia-djvu-page-v1",conversion_verified=True,derived_from=raw["path"],derived_from_sha256=raw["sha256"],
                   licence_tier="B",store_eligible=False,commercial_training_candidate=False,
                   provider_sha256={"_djvu.txt":raw["sha256"],"_djvu.xml":"b"*64,"_scandata.xml":"c"*64},
                   page_audit_sha256="d"*64,page_coverage={"pass_gate":True,"xml_to_text_letter_ratio":1.0,"pages":20,"candidate_pages":19})
        def build(v):
            return additional_reader_rows(authors,works,[source],[raw,v],[],"e"*40,{})
        r=build(new)
        self.assertEqual(len(r),1)
        self.assertIn(new["path"],r[0][1])
        ledger=reader_gap_ledger(authors,works,[source],[raw,new],r,{})
        self.assertEqual(ledger[0]["status"],"source-markup-with-reader")
        bad=dict(new,provider_sha256={})
        held=build(bad)
        self.assertEqual(len(held),1)
        self.assertIn(raw["path"],held[0][1])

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

    def test_van_dyck_admission_requires_the_exact_published_slices(self):
        registry = Path(__file__).with_name("arabic_vocalized_works.json")
        pins = [r for r in json.loads(registry.read_text(encoding="utf-8"))["works"]
                if r["source_id"] == "ebible-van-dyck"]
        authors = [dict(id="bible", name="Bible")]
        works, sources, variants = [], [], []
        for p in pins:
            wid = "bible/" + p["work_id"]
            sid = wid + "/ebible-van-dyck"
            common = dict(author="bible", work=p["work_id"], source="ebible-van-dyck",
                          credit=p["credit"], quality=p["quality"], notes=p["notes"],
                          licence="LicenseRef-Public-Domain")
            works.append(dict(id=wid, title=p["title"]))
            sources.append(dict(common, id=sid, title=p["edition_title"],
                                collection="arabic-vocalized", url=p["source_url"]))
            variants.append(dict(common, id=sid + "/ar-vpl", variant="ar-vpl", path=p["file"],
                                 sha256=p["sha256"], bytes=p["bytes"], language="ar", format="txt",
                                 source_url=p["source_url"]))
        rows = additional_reader_rows(authors, works, sources, variants, [], "a"*40)
        self.assertEqual(len(rows), 66)
        for (_, row), p in zip(rows, pins):
            cells = row.split("\t")
            self.assertEqual(cells[6], p["file"] + "|" + "a"*40 + "|" + p["sha256"])
            self.assertEqual(cells[9:12], ["bible", "", "eng"])
            self.assertEqual(cells[15], "vpl")
        for changed in [dict(sha256="0"*64), dict(bytes=42), dict(credit="other"),
                        dict(language="en"), dict(source_url="https://example.org"),
                        dict(variant="modified"), dict(path=pins[1]["file"])]:
            with self.subTest(changed=changed):
                self.assertEqual(additional_reader_rows(authors, works, sources,
                                 [dict(variants[0], **changed)], [], "a"*40), [])
        for changed in [dict(rights={"pass": False}), dict(url="https://example.org"),
                        dict(credit="other"), dict(licence="CC0-1.0")]:
            with self.subTest(changed=changed):
                self.assertEqual(additional_reader_rows(authors, works, [dict(sources[0], **changed)],
                                 variants[:1], [], "a"*40), [])

    def test_scholarly_review_scope_and_direct_reader_targets(self):
        receipts = scholarly_pins()
        self.assertEqual(len(receipts), 261)
        self.assertEqual(sum(p.startswith("lasciva-roma/") for p in receipts), 134)
        self.assertEqual(sum("/gams-hpe/" in p for p in receipts), 57)
        books = [r["book"] for r in receipts.values() if "book" in r]
        self.assertEqual(len(set(books)), 73)
        self.assertEqual(len(books), 73)
        self.assertEqual(next(r["title"] for r in receipts.values() if r.get("book") == "SNG"),
                         "Vulgate: Song of Songs")
        direct = {p: r for p, r in receipts.items() if "reader" in r}
        self.assertEqual(len({r["reader"] for r in direct.values()}), 70)
        directory = Path(__file__).resolve().parents[1] / "packages/folio_import/lib/src/catalogue"
        static = {}
        for file in ("eiw_openiti.g.dart", "openiti.dart"):
            dart = (directory / file).read_text(encoding="utf-8")
            for block in re.findall(r"if \(!storeBuild\)\s+_openItiReading\((.*?)\n    \),", dart, re.S):
                fields = dict(re.findall(r"^\s+(id|mirror|digest|mirrorRevision):\s*'([^']+)'", block, re.M))
                if "mirror" in fields:
                    static[fields["mirror"]] = fields
        for path, pin in direct.items():
            entry = static[path]
            self.assertEqual(pin["reader"], "openiti-" + entry["id"])
            self.assertEqual(pin["digest"], entry["digest"])
            self.assertEqual(pin["mirror"], entry.get("mirrorRevision", "124ccde40b3fb6f51571eed526ebfb6fefcdcbf5"))

    def test_exact_noncommercial_tei_does_not_admit_neighbours_or_metadata_changes(self):
        rev = "f1717ff5a6f2cb093363dcfade3c3b74965cdb02"
        repo = "lascivaroma/additional-texts"
        rel = "data/tlg0031/tlg001/tlg0031.tlg001.obi-lat1.xml"
        path = "lasciva-roma/" + rel
        credit = "Reviewed source"
        basis = "Tier B CC BY-NC-SA 4.0"
        common = dict(author="a", work="w", source="lasciva-roma", licence="CC-BY-NC-SA-4.0",
                      credit=credit, quality="TEI edition")
        url = f"https://raw.githubusercontent.com/{repo}/{rev}/{rel}"
        v = dict(common, id="a/w/lasciva-roma/v", path=path, language="la", format="tei",
                 bytes=12345, sha256="a"*64, source_url=url, rights_basis=basis)
        source = dict(common, id="a/w/lasciva-roma", source_kind="tei", download_url=url,
                      url=f"https://github.com/{repo}/blob/{rev}/{rel}", rights=dict(basis=basis))
        work = dict(id="a/w", title="Matthew")
        pin = dict(fingerprint=scholarly_fingerprint(v, source, work, "Anon"), book="MAT")

        def admit(variant=v, origin=source, book=work):
            return additional_reader_rows([dict(id="a", name="Anon")], [book], [origin],
                                          [variant], [], "c"*40, reviewed={})

        self.assertFalse(admit())
        with patch("build_dataset_index.scholarly_pins", return_value={path: pin}):
            row = admit()[0][1].split("\t")
            self.assertEqual(row[7:12], ["CC-BY-NC-SA-4.0", credit, "bible", "MAT", "vul"])
            self.assertEqual(row[15], "tei-cited")
            self.assertFalse(admit(dict(v, sha256="b"*64)))
            self.assertFalse(admit(dict(v, path=path.replace("001", "002"))))
            self.assertFalse(admit(origin=dict(source, rights=dict(basis=basis, **{"pass": False}))))
            self.assertFalse(admit(origin=dict(source, credit="different")))
            self.assertFalse(admit(book=dict(work, title="unverified")))
            self.assertFalse(admit(dict(v, licence="CC0-1.0"), dict(source, licence="CC0-1.0")))

    def test_direct_eiw_and_gams_routes_stay_separate_in_the_web_index(self):
        authors = [dict(id="a", name="Author")]
        works, sources, variants, pins = [], [], [], {}
        for sid, licence, filename in [
                ("eiw-openiti-abcdef123456", "CC-BY-NC-SA-4.0", "original.txt"),
                ("gams-hpe", "CC-BY-NC-4.0", "de-tei.xml")]:
            eiw = sid.startswith("eiw-")
            work = "book" if eiw else "letter"
            wid = f"a/{work}"
            path = f"authors/a/works/{work}/{sid}/{filename}"
            url = ("https://raw.githubusercontent.com/OpenITI/RELEASE/edition" if eiw else
                   "https://gams.uni-graz.at/o:hpe.letter.1778")
            common = dict(author="a", work=work, source=sid, credit="Source", licence=licence,
                          quality="source-etext" if eiw else "scholarly-letter-tei")
            source = dict(common, id=f"{wid}/{sid}", url=url)
            v = dict(common, id=source["id"]+"/v", path=path, language="ar" if eiw else "de",
                     bytes=54321, format="txt" if eiw else "xml", sha256="d"*64)
            if eiw:
                source.update(collection="early-islamic-works")
                v.update(source_url=url, licence_tier="B", source_sha256=v["sha256"],
                         store_eligible=False, commercial_training_candidate=False)
            else:
                source.update(rights={"uri": "https://creativecommons.org/licenses/by-nc/4.0/"})
                v.update(source_url=url+"/TEI_SOURCE", tier="B")
            works.append(dict(id=wid, author="a", title=work))
            sources.append(source)
            variants.append(v)
            pins[path] = dict(fingerprint=scholarly_fingerprint(v, source, works[-1], "Author"))
            if eiw:
                pins[path].update(reader="openiti-eiw-book", mirror="b"*40, digest=v["sha256"])
        tables = dict(authors=authors, works=works, sources=sources, variants=variants)
        with (tempfile.TemporaryDirectory() as folder,
              patch("build_dataset_index.reader_rows", return_value=[]),
              patch("build_dataset_index.dataset_rows", side_effect=lambda _, k: tables[k]),
              patch("build_dataset_index.scholarly_pins", return_value=pins)):
            site = Path(folder)
            build(site, "a"*40, "c"*40)
            catalog = json.loads((site / "dataset-index/catalog.json").read_text(encoding="utf-8"))
            self.assertEqual(catalog["counts"]["worksWithReader"], 2)
            self.assertEqual(catalog["counts"]["readerRows"], 1)
            self.assertEqual(catalog["counts"]["catalogueReaderLinks"], 1)
            self.assertEqual(catalog["works"][0][4][0][6], ["openiti-eiw-book"])
            wire = gzip.decompress((site / "assets/reader-index.tsv.gz").read_bytes()).decode()
            self.assertNotIn("openiti-eiw-book", wire)
            self.assertIn("CC-BY-NC-4.0", wire)
            self.assertTrue(wire.rstrip().endswith("\ttei"))
            variants[0]["store_eligible"] = True
            sources[1]["rights"]["uri"] = "https://creativecommons.org/licenses/by/4.0/"
            self.assertFalse(additional_reader_rows(authors, works, sources, variants, [], "c"*40))

    def test_malformed_index_fails_closed(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            root.joinpath("works.dart").write_text("case 'bad': return bad.rows;")
            with self.assertRaises((ValueError, KeyError)):
                reader_rows(root)


if __name__ == "__main__":
    unittest.main()

