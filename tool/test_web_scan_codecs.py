"""Offline checks for what the release publishes alongside the app."""

from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import web_scan_codecs as codecs


class WebScanCodecsTest(unittest.TestCase):
    def test_digest_precedes_archive_processing(self):
        with patch("web_scan_codecs.subprocess.check_output", return_value=b"untrusted"):
            with self.assertRaisesRegex(ValueError, "Unexpected digest"):
                list(codecs.files("fake-test", "0", "0" * 64))

    def test_stage_copies_decoder_assets_and_licences(self):
        pdf = ["LICENSE", "legacy/build/pdf.min.mjs", "legacy/build/pdf.worker.min.mjs",
               "standard_fonts/LICENSE_FOXIT", "standard_fonts/FoxitSymbol.pfb",
               "cmaps/LICENSE", "wasm/LICENSE_JBIG2", "wasm/jbig2.wasm", "iccs/LICENSE"]
        djvu = ["LICENSE", "THIRD_PARTY_NOTICES", "djvu_rs.js", "simd128/djvu_rs_bg.wasm",
                "scalar/djvu_rs_bg.wasm"]
        archives = [
            [(p, b"pdf") for p in pdf + ["standard_fonts/LiberationSans-Bold.ttf",
                                         "legacy/build/pdf.sandbox.min.mjs"]],
            [(p, b"djvu") for p in djvu + ["package.json"]],
        ]
        with tempfile.TemporaryDirectory() as root:
            with patch("web_scan_codecs.files", side_effect=archives):
                codecs.stage(Path(root))
            actual = {f.relative_to(root).as_posix(): f.read_bytes()
                      for f in Path(root).rglob("*") if f.is_file()}
            expected = {"pdf/" + p.removeprefix("legacy/build/"): b"pdf" for p in pdf}
            expected.update({"djvu/" + p: b"djvu" for p in djvu})
            self.assertEqual(actual, expected)
