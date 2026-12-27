"""Offline checks for browser OCR release assets."""

from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import web_ocr_codecs as codecs


class WebOcrCodecsTest(unittest.TestCase):
    def test_digest_precedes_cache_write(self):
        with patch("web_ocr_codecs.subprocess.check_output", return_value=b"untrusted"):
            with self.assertRaisesRegex(ValueError, "Unexpected digest"):
                codecs.trained_data("fake-test.traineddata", "0" * 64)

    def test_layout_and_language_manifest(self):
        js = ["LICENSE.md", "dist/tesseract.esm.min.js", "dist/tesseract.min.js.LICENSE.txt",
              "dist/worker.min.js", "dist/worker.min.js.LICENSE.txt"]
        core = ["LICENSE", "tesseract-core-lstm.wasm.js", "tesseract-core-simd-lstm.wasm.js",
                "tesseract-core-relaxedsimd-lstm.wasm.js"]
        archives = [[(n, b"js") for n in js], [(n, b"core") for n in core + ["unused"]]]
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            with patch.object(codecs, "files", side_effect=archives), \
                    patch.object(codecs, "trained_data", return_value=b"model"):
                codecs.stage(root)
            actual = {f.name for f in root.iterdir()}
            self.assertEqual(actual, {Path(n).name for n in js + core} | {codecs.REVISION})
            codes = 'eng deu deu_latf lat fra spa ita por grc ell ara heb syr fas'
            self.assertEqual({f.name for f in (root / codecs.REVISION).iterdir()},
                             {lang + '.traineddata' for lang in codes.split()} | {'LICENSE'})
            module = (Path(__file__).parents[1] / 'app/web/ocr_browser.mjs').read_text()
            self.assertIn(codecs.REVISION, module)
            self.assertIn(codes, module)
