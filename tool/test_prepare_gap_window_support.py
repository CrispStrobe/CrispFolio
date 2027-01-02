"""Small parser fixtures; actual external inputs are checked by hashes."""
import unittest
import xml.etree.ElementTree as ET

from prepare_gap_window_support import reading, PANELS, SAMPLE


class GapSupportSourceTest(unittest.TestCase):
    def test_preserve_reading_exclude_editorial(self):
        node = ET.fromstring("<div><head>editorial</head><p>Gallia <name>Roma</name> <note>omit</note> et <add>verba</add>.</p><div><p>Alia</p></div></div>")
        self.assertEqual(" ".join(reading(node).split()), "Gallia Roma et verba. Alia")

    def test_unreviewed_tag_fails(self):
        with self.assertRaises(ValueError):
            reading(ET.fromstring("<div><choice>ambiguous</choice></div>"))

    def test_pinned_selection(self):
        self.assertEqual(SAMPLE, 12)
        self.assertNotEqual(PANELS["development"]["id"], PANELS["qualification"]["id"])
        for spec in PANELS.values():
            self.assertEqual(len(spec["files"]), 2)
            for _, size, sha, blob in spec["files"]:
                self.assertGreater(size, 0)
                self.assertEqual(len(sha), 64)
                self.assertEqual(len(blob), 40)
