"""Focused fixture checks for fail-closed panel preparation."""
import tempfile
import unittest
from pathlib import Path
import xml.etree.ElementTree as ET

from prepare_gap_omission_panels import convert, parts, reading


class PrepareGapOmissionPanelsTest(unittest.TestCase):
    def test_reading_drops_editorial_metadata_preserves_reading_and_tail(self):
        node = ET.fromstring(
            '<div xmlns="http://www.tei-c.org/ns/1.0">'
            '<p>alpha <note>not reading</note> beta <del>deleted</del>'
            ' <add>inserted</add><pb n="2"/> gamma <q>quotation</q>.</p>'
            '<p>delta</p></div>'
        )
        self.assertEqual(" ".join(reading(node).split()), "alpha beta inserted gamma quotation. delta")

    def test_unreviewed_tag_or_unordered_addresses_rejected(self):
        with self.assertRaises(ValueError):
            reading(ET.fromstring("<p>alpha<choice>beta</choice></p>"))
        with self.assertRaises(ValueError):
            parts(ET.fromstring('<div><div type="textpart" subtype="section" n="2"/></div>'), "section")

    def test_changed_source_fails_before_parse(self):
        with tempfile.TemporaryDirectory() as directory:
            Path(directory, "tlg0007.tlg004.perseus-grc2.xml").write_bytes(b"modified")
            with self.assertRaisesRegex(ValueError, "Unverified edition"):
                convert("development", Path(directory))


if __name__ == "__main__":
    unittest.main()
