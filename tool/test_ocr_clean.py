import unittest

from ocr_clean import clean_ocr_text


class OcrCleanTest(unittest.TestCase):
    def test_normalises_umlauts_and_fraktur_characters(self):
        raw = "Grundſa\u0364tzen des chriſtlichen Glaubens, Lehr⸗\nſtuͤkke und ﬅand."
        cleaned = clean_ocr_text(raw)
        self.assertEqual(cleaned, "Grundsätzen des christlichen Glaubens, Lehr-\nstükke und stand.\n")

    def test_removes_page_numbers_boilerplate_and_running_headers(self):
        lines = ["Google", "This is a digital copy of a book", ""]
        for page in range(1, 25):
            lines += [f"{page}", "Der christliche Glaube.", "", f"Text der Seite {page}.", ""]
        cleaned = clean_ocr_text("\n".join(lines))
        self.assertNotIn("Google", cleaned)
        self.assertNotIn("digital copy", cleaned)
        self.assertNotIn("Der christliche Glaube.", cleaned)
        self.assertTrue(cleaned.startswith("Text der Seite 1."))
        self.assertIn("Text der Seite 24.", cleaned)

    def test_preserves_normal_words_and_paragraphs(self):
        raw = "Erster Abschnitt.\nDie Sünde.  \n\n\nZweiter Abschnitt.\n"
        self.assertEqual(clean_ocr_text(raw), "Erster Abschnitt.\nDie Sünde.\n\nZweiter Abschnitt.\n")

    def test_removes_whole_google_books_front_matter(self):
        from ocr_clean import strip_scanner_front_matter

        raw = (
            "Google\n\nThis is a digital copy of a book that was preserved for generations.\n\n"
            "It has survived long enough for the copyright to expire.\n\n"
            "About Google Book Search\n\nGoogle's mission is to organize.\n\n"
            "alkttp: /7sooks. google. com/]\n\nGoogle\n\nDIALEKTIK\n\nErster Abschnitt.\n"
        )
        self.assertEqual(
            strip_scanner_front_matter(raw).lstrip(), "DIALEKTIK\n\nErster Abschnitt.\n"
        )


if __name__ == "__main__":
    unittest.main()
