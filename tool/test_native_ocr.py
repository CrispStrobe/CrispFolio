"""Offline checks for the native libraries selected by release builds."""
from pathlib import Path
import re
import unittest


NATIVE = Path(__file__).resolve().parents[1] / "native"


class NativeOcrTest(unittest.TestCase):
    def test_windows_and_posix_select_the_same_engines(self):
        # The optional CrispNLP helper has its own independent revision.
        shell = (NATIVE / "build.sh").read_text()
        windows = (NATIVE / "build.bat").read_text()
        for engine, variable in (("CrispEmbed", "embed"), ("CrispASR", "asr")):
            with self.subTest(engine=engine):
                posix = re.findall(rf"^{variable}=\$\(source_of {engine} ([a-f0-9]{{40}}) ", shell, re.M)
                batch = re.findall(rf"^call :source_of {engine} ([a-f0-9]{{40}}) ", windows, re.M)
                self.assertEqual(len(posix), 1)
                self.assertEqual(batch, posix)

    def test_folio_exports_the_line_and_page_interfaces(self):
        cmake = (NATIVE / "crispembed.cmake").read_text()
        entries = " ".join(re.findall(r"list\(APPEND functions\s+([^)]*)\)", cmake)).split()
        for name, calls in {
            "greek_compact_ocr": "init recognize_raw_with_confidence free",
            "eynollah_seg": "init lines last_error free",
            "eynollah_ocr": "init set_page line baseline_path last_error free",
        }.items():
            for call in calls.split():
                symbol = f"{name}_{call}"
                self.assertEqual(entries.count(symbol), 1, symbol)
