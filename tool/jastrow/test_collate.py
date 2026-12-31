"""Synthetic checks for the print-collation transform; no network required."""

from pathlib import Path
import json
import tempfile
import unittest
from xml.etree import ElementTree as ET

from collate import apply_collation


class Collation(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        root = Path(self.tmp.name)
        gap = (
            '<note type="source-gap">[…]'
            '<gap reason="absent" unit="definition" /></note>'
        )
        entries = [
            '<entry xml:id="jastrow-A01175" n="a"><form><orth>a</orth></form><xr>= אֶדְרְעָא</xr></entry>',
            '<entry xml:id="jastrow-A01345" n="c"><form><orth>c</orth></form><xr>= הִמְנוֹן</xr></entry>',
            '<entry xml:id="jastrow-H00049" n="h"><form><orth>h</orth><gramGrp>pr. n. m.</gramGrp></form><sense />'
            + gap
            + "</entry>",
            '<entry xml:id="jastrow-P01112" n="p"><form><orth>p</orth><orth type="variant">q</orth></form>'
            + gap
            + "</entry>",
            '<entry xml:id="jastrow-Q00078" n="q"><form><orth>q</orth><gramGrp>m.</gramGrp></form>'
            + gap
            + "</entry>",
            '<entry xml:id="jastrow-U00622" n="u"><form><orth>u</orth><orth type="variant">v</orth></form>'
            + gap
            + "</entry>",
            '<entry xml:id="jastrow-X00001" n="x"><form><orth>x</orth></form><sense><def>kept</def></sense></entry>',
        ]
        self.xml = (
            '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>'
            + "\n".join(entries)
            + "</body></text></TEI>"
        )
        self.record = {
            "source_xml_sha256": "synthetic",
            "entries": [
                {"rid": "A01175", "finding": "eq"},
                {"rid": "A01345", "finding": "eq"},
                {"rid": "H00049", "definition": "Hăbay & more", "collation_note": "p. 418"},
                {"rid": "P01112", "collation_note": "bare p. 1102"},
                {"rid": "Q00078", "definition": "black <ink>", "collation_note": "pp. 774-775"},
                {"rid": "U00622", "collation_note": "bare p. 1545"},
            ],
        }

    def test_recover_and_bare(self):
        out = apply_collation(self.xml, self.record)
        root = ET.fromstring(out)
        entries = {
            e.get("{http://www.w3.org/XML/1998/namespace}id"): e
            for e in root.iter()
            if e.tag.endswith("entry")
        }
        self.assertEqual(entries["jastrow-H00049"].findtext(".//{*}def"), "Hăbay & more")
        self.assertIsNotNone(entries["jastrow-H00049"].find("{*}note[@type='collation']"))
        self.assertEqual(entries["jastrow-Q00078"].findtext(".//{*}def"), "black <ink>")
        self.assertIsNone(entries["jastrow-Q00078"].find("{*}note[@type='source-gap']"))
        for rid in ("P01112", "U00622"):
            e = entries[f"jastrow-{rid}"]
            self.assertIsNotNone(e.find("{*}note[@type='source-gap']"))
            self.assertIsNotNone(e.find("{*}note[@type='collation']"))
        self.assertEqual(entries["jastrow-X00001"].findtext(".//{*}def"), "kept")

    def test_rejects_changed_equivalence(self):
        with self.assertRaises(ValueError):
            apply_collation(self.xml.replace("= אֶדְרְעָא", "= אחר"), self.record)

    def test_record_has_six_entries(self):
        self.assertEqual(len(self.record["entries"]), 6)


if __name__ == "__main__":
    unittest.main()
