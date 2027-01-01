import unittest
from xml.etree import ElementTree as ET

from weiss_ocr_to_tei import remove_running_heads


class WeissPageFurnitureTest(unittest.TestCase):
    def test_running_title_and_page_number_leave_ordinal_slots(self):
        body = ET.fromstring("""
            <body><div n="1"><div n="intro">
              <pb n="1 p. 9"/><p>EINLEITUNG Qg</p><p>Die Wahrheit.</p>
              <pb n="1 p. 10"/><p>10</p><p>Die folgenden Sätze.</p>
              <pb n="1 p. 11"/><head>Elftes Kapitel</head><p>Gleichnisse.</p>
            </div></div></body>
        """)
        removed = remove_running_heads(body)
        self.assertEqual([row["ref"] for row in removed], ["1.intro.1", "1.intro.3"])
        self.assertEqual(
            [p.text for p in body.findall(".//p")],
            [None, "Die Wahrheit.", None, "Die folgenden Sätze.", "Gleichnisse."],
        )
        self.assertEqual(len(body.findall(".//pb")), 3)
        self.assertEqual(body.findtext(".//head"), "Elftes Kapitel")


if __name__ == "__main__":
    unittest.main()
