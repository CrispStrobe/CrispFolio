import unittest
from close_etext_gaps import reconcile, quality_gate, page_text, staged_variant, script_stats, catalogued_print_candidates

class EtextGapsTest(unittest.TestCase):
    def row(self, path, lang="ar", source="edition", fmt="pdf"):
        return dict(id=path, path=path, author="farabi", work="city", source=source,
                    language=lang, format=fmt, bytes=123, licence="LicenseRef-Public-Domain")

    def test_exact_edition_and_script(self):
        pdf = self.row("authors/scan.pdf")
        different_source = self.row("authors/different.txt", source="different", fmt="txt")
        translation = self.row("authors/translation.txt", lang="la", fmt="txt")
        results = reconcile([pdf, different_source, translation], {"authors/translation.txt"},
                            {"authors/scan.pdf", "authors/different.txt", "authors/translation.txt",
                             "authors/orphan.txt"})
        self.assertEqual([r["status"] for r in results],
                         ["scan-only", "text-candidate-unmapped", "reader-mapped", "uncatalogued-author-payload"])
        paired = self.row("authors/paired.txt", fmt="txt")
        self.assertEqual(reconcile([pdf, paired], set())[0]["status"], "scan-with-text-candidate")

    def test_markup_and_compressed_text_have_distinct_status(self):
        raw = self.row("authors/ar-wikitext.txt", fmt="txt")
        reading = dict(self.row("authors/ar-reading.txt", fmt="txt"),
                       derived_from=raw["path"], conversion_verified=True)
        gz = self.row("authors/la-tei.xml.gz", fmt="xml.gz")
        self.assertEqual(reconcile([raw], set())[0]["status"], "source-markup-needs-conversion")
        self.assertEqual([r["status"] for r in reconcile([raw,reading,gz], {reading["path"]})],
                         ["source-markup-with-reading", "reader-mapped", "text-candidate-unmapped"])

    def test_missing_payload(self):
        row = self.row("authors/scan.pdf")
        self.assertEqual(reconcile([row], set(), set())[0]["status"], "missing-payload")

    def test_new_prints_require_explicit_source_clearance(self):
        pdf = dict(self.row("authors/scan-facsimile.pdf"), sha256="a"*64)
        source = dict(id="farabi/city/edition", source="edition", year="1892",
                      licence="LicenseRef-Public-Domain", quality="historical print facsimile",
                      rights={"basis":"Public Domain Mark https://creativecommons.org/publicdomain/mark/1.0"})
        self.assertEqual(len(list(catalogued_print_candidates([pdf],[source],{}))),1)
        self.assertEqual(list(catalogued_print_candidates([pdf],[dict(source,rights={})],{})),[])
        self.assertEqual(list(catalogued_print_candidates([pdf],[dict(source,quality="manuscript")],{})),[])
        self.assertEqual(list(catalogued_print_candidates([pdf,self.row("authors/text.txt",fmt="txt")],[source],{})),[])

    def test_aco_print_evidence_not_blanket_licence(self):
        pdf = dict(self.row("authors/ar-facsimile.pdf", source="arabic-collections-online-abc"),
                   sha256="a"*64, quality="historical facsimile (PDF; no corrected transcription)")
        source = dict(id="farabi/city/arabic-collections-online-abc", source="arabic-collections-online-abc",
                      year="1907", licence="LicenseRef-Public-Domain", source_kind="digital_facsimile",
                      url="https://aco.dlib.nyu.edu/book/abc/1", rights={"basis":"Arabic Collections Online explicitly digitizes public-domain Arabic books: https://aco.dlib.nyu.edu/about."})
        [entry] = list(catalogued_print_candidates([pdf],[source],{}))
        self.assertEqual(entry["rights_uri"], "https://aco.dlib.nyu.edu/about")
        self.assertEqual(list(catalogued_print_candidates([pdf],[dict(source,rights={})],{})),[])
        self.assertEqual(list(catalogued_print_candidates([pdf],[dict(source,source_kind="manuscript")],{})),[])

    def test_quality_flags_and_script(self):
        text = "الفارابي " * 200
        self.assertGreater(script_stats(text, "ar")["target"], 1000)
        self.assertEqual(script_stats(text, "he")["target"], 0)
        pages = [dict(page=n, status="candidate", text=text, **script_stats(text, "ar"))
                 for n in range(1, 21)]
        self.assertTrue(quality_gate(pages, "ar")["pass_gate"])
        pages[7]["status"] = "review"
        self.assertTrue(quality_gate(pages, "ar")["pass_gate"])
        self.assertFalse(quality_gate(pages, "ar")["complete_screening"])
        pages[9]["status"] = pages[10]["status"] = "review"
        self.assertFalse(quality_gate(pages, "ar")["pass_gate"])
        self.assertIn("[Scan page 8; OCR needs review]", page_text(pages))

    def test_new_variant_retains_source_not_pdf(self):
        original = dict(self.row("authors/scan.pdf"), sha256="a"*64)
        v = staged_variant(original, "authors/ar-page-ocr.txt", "الفارابي", {"pass_gate": True})
        self.assertEqual(v["format"], "txt")
        self.assertEqual(v["derived_from_sha256"], "a"*64)
        self.assertEqual(v["source"], original["source"])
        self.assertEqual(v["bytes"], len("الفارابي".encode()))
        self.assertNotEqual(v["id"], original["id"])

if __name__ == "__main__":
    unittest.main()
