#!/usr/bin/env python3
"""Live end-to-end verification of CrispFolio's published 2-tier Quran HF release
and external IIIF endpoints (CUDL / Corpus Coranicum).
"""

import os
import gzip
import hashlib
import json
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
