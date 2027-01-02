#!/usr/bin/env python3
"""Live end-to-end verification of CrispFolio's published 2-tier Quran HF release
and external IIIF endpoints (CUDL / Corpus Coranicum).
"""

import ast
import csv
import gzip
import hashlib
import io
import json
import os
import unittest
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RECEIPT = ROOT / "tool" / "quran_release_receipt.json"
HF_BASE = "https://huggingface.co/datasets/cstr/crispfolio-sources/resolve"


def fetch(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-LiveTest/1.0"})
    with urllib.request.urlopen(req, timeout=45) as resp:
        return resp.read()


@unittest.skipUnless(os.environ.get("FOLIO_LIVE") == "1", "Set FOLIO_LIVE=1")
class QuranLiveTests(unittest.TestCase):
    def test_quranenc_mirrors_against_publisher(self):
        """Check each collated release in memory without caching restricted text."""
        dart = (ROOT / "packages/folio_import/lib/src/catalogue/corpora.dart").read_text(
            encoding="utf-8"
        )
        # These catalogue constants are plain string/integer tuples.
        editions = ast.literal_eval(dart.split("const _quranEnc = ")[1].split(";")[0])
        headers = ast.literal_eval(dart.split("const _quranEncHeaders = ")[1].split(";")[0])
        published = json.loads(fetch("https://quranenc.com/api/v1/translations/list"))
        by_key = {e["key"]: e for e in published["translations"]}
        checked = set()
        for file, author, _, key, version, digest, size in editions:
            if key not in headers:
                continue
            with self.subTest(file=file):
                source = by_key[key]
                self.assertEqual(source["version"], version)
                self.assertIn(author, source["title"])
                url = f"https://quranenc.com/downloads/csv/{key}_v{version}-csv.1.csv"
                self.assertEqual(source["csv_url"], url)
                rows = csv.reader(io.StringIO(fetch(url).decode("utf-8-sig"), newline=""))
                notice = next(rows)[0]
                language, updated = headers[key]
                self.assertIn(f"# Language: {language}\r\n", notice)
                self.assertIn(f"# Last update: {updated} (v{version}-csv.1)", notice)
                next(rows)  # column headings
                data = fetch(f"https://quran.datatins.com/translations/{file}/quran.json")
                self.assertEqual(len(data), size)
                self.assertEqual(hashlib.sha256(data).hexdigest(), digest)
                chapters = json.loads(data)
                self.assertEqual(len(chapters), 114)
                count = 0
                for sura, chapter in enumerate(chapters, 1):
                    self.assertEqual(chapter["id"], sura)
                    for ayah, verse in enumerate(chapter["verses"], 1):
                        self.assertEqual(verse["id"], ayah)
                        count += 1
                        self.assertTrue(verse["translation"].strip())
                        self.assertEqual(
                            next(rows)[1:],
                            [
                                str(sura),
                                str(ayah),
                                verse["translation"],
                                verse.get("footnotes", ""),
                            ],
                            f"{file}, ayah {count}",
                        )
                self.assertEqual(count, 6236)
                self.assertIsNone(next(rows, None))
                checked.add(key)
        self.assertTrue(checked)
        self.assertEqual(checked, set(headers))

    def test_hf_release_unauthenticated_readback_and_schema(self):
        receipt = json.loads(RECEIPT.read_text(encoding="utf-8"))
        rev = receipt["revision"]
        self.assertRegex(rev, r"^[0-9a-f]{40}$")
        self.assertTrue(receipt["readbackVerified"])
        self.assertEqual(len(receipt["records"]), 10)

        for rec in receipt["records"]:
            url = f"{HF_BASE}/{rev}/{rec['path']}"
            data = fetch(url)
            self.assertEqual(len(data), rec["bytes"], rec["path"])
            self.assertEqual(hashlib.sha256(data).hexdigest(), rec["sha256"], rec["path"])

            if rec["itemId"].startswith("quran-en-") or rec["itemId"] == "quran-ar-wikisource-cc-by-sa":
                chapters = json.loads(data.decode("utf-8"))
                self.assertEqual(len(chapters), 114, rec["itemId"])
                self.assertEqual(sum(len(c["verses"]) for c in chapters), 6236, rec["itemId"])
            elif rec["itemId"] == "qac-standoff-morphology-gpl":
                text = gzip.decompress(data).decode("utf-8")
                data_lines = [l for l in text.splitlines() if l and not l.startswith("#")][1:]
                self.assertEqual(len(data_lines), 130030)
                # Verify surface Arabic text column was stripped (exactly 3 columns: loc, tag, features).
                for sample in data_lines[:50]:
                    self.assertEqual(len(sample.split("\t")), 3)
            elif rec["itemId"] == "qac-root-lexicon-gpl":
                lex = json.loads(data.decode("utf-8"))
                self.assertEqual(lex["versesCount"], 6236)
                self.assertEqual(lex["wordsCount"], 77429)
                self.assertEqual(lex["rootsCount"], 1651)

    def test_live_cudl_iiif_and_corpus_coranicum_reachable(self):
        cudl = json.loads(fetch("https://cudl.lib.cam.ac.uk/iiif/MS-ADD-01125").decode("utf-8"))
        self.assertGreaterEqual(len(cudl["sequences"][0]["canvases"]), 4)
        cc_html = fetch("https://corpuscoranicum.de/en/manuscripts/150")
        self.assertGreater(len(cc_html), 500)


if __name__ == "__main__":
    unittest.main()
