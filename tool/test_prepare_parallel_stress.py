"""Small deterministic tests; historical source data stays outside Git."""
import hashlib
from pathlib import Path
import tempfile
import unittest

from prepare_parallel_stress import checked, keyed, select


class ParallelStressPreparationTest(unittest.TestCase):
    def test_exact_hash_and_size(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            data = b"example"
            (directory / "source").write_bytes(data)
            digest = hashlib.sha256(data).hexdigest()
            self.assertEqual(checked(directory, "source", len(data), digest), data)
            for size, checksum in [(len(data)+1, digest), (len(data), "0"*64)]:
                with self.assertRaises(ValueError):
                    checked(directory, "source", size, checksum)

    def test_selection_independent_of_text_content(self):
        left = keyed((str(i), f"left {i}") for i in range(12))
        right = keyed((str(i), f"right {i}") for i in range(12))
        refs = [r["ref"] for r in select(left, right, 6)]
        self.assertEqual(refs, ["0", "2", "4", "6", "8", "11"])
        with self.assertRaises(ValueError):
            select(left, dict(reversed(list(right.items()))), 6)

    def test_duplicate_or_empty_source_rejected(self):
        with self.assertRaises(ValueError):
            keyed([("x", "first"), ("x", "second")])
        with self.assertRaises(ValueError):
            keyed([("x", "   ")])


if __name__ == "__main__":
    unittest.main()
