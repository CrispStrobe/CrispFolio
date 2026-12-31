"""Exercise the candidate rules and optional full-volume index."""

from contextlib import closing
import json
import os
from pathlib import Path
import sqlite3
import unittest
from xml.etree import ElementTree as ET

from find_ocr import lookup
from index_ocr import audit, candidates, key, HERE, SAMPLE


class IndexTest(unittest.TestCase):
    def test_positions(self):
        anchors = json.loads((HERE / "anchors.json").read_bytes())
        entries = ET.parse(SAMPLE).findall(".//{*}entry")
        positions = {
            (
                entry.get("corresp"),
                anchors[entry.get("{http://www.w3.org/XML/1998/namespace}id")],
            )
            for entry in entries
        }
        self.assertEqual(len(entries), len(positions))
        self.assertEqual(len(entries), len(anchors))

    def test_candidates(self):
        page = ET.fromstring(
            '<Page WIDTH="1800" HEIGHT="2900">'
            + "".join(
                f'<TextLine ID="tl1-{i}" HPOS="{x}" VPOS="{i * 40}" WIDTH="600" HEIGHT="-1">'
                f'<String CONTENT="{s}" HPOS="{x}" VPOS="{i * 40}" WIDTH="600" HEIGHT="30"/>'
                "</TextLine>"
                for i, (x, s) in enumerate(
                    [
                        (190, "continuation"),
                        (222, "cr £ o , avi"),
                        (190, "next line"),
                        (223, "Cr £ o od . Cr £ on"),
                        (190, "last line"),
                    ]
                )
            )
            + "</Page>"
        )
        rows = list(candidates(page))
        self.assertEqual([key(r[-2]) for r in rows], ["", "creo", "", "creo", ""])
        self.assertEqual(rows[1][-1], rows[2][-1])
        self.assertNotEqual(rows[2][-1], rows[3][-1])
        self.assertEqual(rows[1][5], 30)

    @unittest.skipUnless(
        os.getenv("ETH_INDEX"), "set ETH_INDEX to the full SQLite output"
    )
    def test_volumes(self):
        uri = Path(os.environ["ETH_INDEX"]).resolve().as_uri() + "?mode=ro"
        with closing(sqlite3.connect(uri, uri=True)) as db:
            self.assertEqual(
                db.execute("SELECT count(*) FROM pages").fetchone()[0], 1944
            )
            self.assertEqual(
                db.execute("SELECT count(*) FROM lines").fetchone()[0], 275018
            )
            self.assertGreaterEqual(list(audit(db).values()).count("match"), 19)
            for word, count in (
                ("lutum", 2),
                ("verbero", 2),
                ("creo", 2),
                ("terra", 1),
                ("coelum", 1),
            ):
                records = [r for r in lookup(db, word) if "excerpts" in r]
                self.assertEqual(len(records), count, word)
                self.assertEqual(len({r["line"] for r in records}), count)


if __name__ == "__main__":
    unittest.main()
