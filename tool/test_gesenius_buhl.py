import unittest

import gesenius_buhl


class GeseniusBuhlTest(unittest.TestCase):
    def test_plain_strips_html_and_keeps_script(self):
        self.assertEqual(
            gesenius_buhl.plain(
                '<span lang="he" dir="rtl">אָב</span><br>father &amp; <a href="x">link</a>'
            ),
            "אָב\nfather & link",
        )

    def test_entry_keeps_id_language_page_and_strong(self):
        row = {
            "id": 178883,
            "headword": "אָב",
            "lang_code": "heb",
            "entry_de": "Vater",
            "entry_en": "father",
            "page": "1",
            "strongs": "H1",
            "scan": "https://example.test/scan",
        }
        xml = gesenius_buhl.entry(row, "entry_de")
        self.assertIn('xml:id="178883"', xml)
        self.assertIn('<orth xml:lang="he">אָב</orth>', xml)
        self.assertIn("<def>Vater</def>", xml)
        self.assertIn("p. 1", xml)
        self.assertIn("Strong H1", xml)


if __name__ == "__main__":
    unittest.main()
