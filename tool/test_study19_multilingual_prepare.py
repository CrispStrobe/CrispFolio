import hashlib
import unittest

from study19_multilingual_prepare import freeze, lexical_form


class MultilingualPreparationTest(unittest.TestCase):
    def test_letters_and_marks_only(self):
        for word in ("θεός", "هُوَ", "Straße", "where", "a\u0301"):
            self.assertTrue(lexical_form(word))
        for word in ("", "123", "word-word", "a b", "a1", "\u0301", ".", "ـ", "ʼ"):
            self.assertFalse(lexical_form(word))

    def test_pin_mismatch(self):
        with self.assertRaisesRegex(ValueError, "source bytes differ"):
            freeze(b"bad", {"language": "ar", "source_bytes": 3,
                            "source_sha256": hashlib.sha256(b"foo").hexdigest()})


if __name__ == "__main__":
    unittest.main()
