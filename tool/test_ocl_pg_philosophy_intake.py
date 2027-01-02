import json
import unittest

from ocl_pg_philosophy_intake import EXTRA_AUTHORS, SNAPSHOT
from ocl_pg_theology_intake import load_authors


class OclPgPhilosophyIntakeTest(unittest.TestCase):
    def test_snapshot(self):
        doc = json.loads(SNAPSHOT.read_text(encoding="utf-8"))
        works = doc["works"]
        self.assertEqual(30, len(works))
        self.assertEqual("philosophy-gutenberg", doc["collection_id"])
        self.assertEqual(30, len({w["id"] for w in works}))
        self.assertEqual(30, len({w["work_id"] for w in works}))
        self.assertTrue(all(w["licence"] == "LicenseRef-Public-Domain" for w in works))
        self.assertTrue(all("/project-gutenberg/" in w["mirror_path"] for w in works))
        self.assertTrue(all(w["bytes"] > 0 and len(w["sha256"]) == 64 for w in works))
        self.assertTrue(all("Public domain in the US and EU/UK" in w["rights_basis"] for w in works))
        authors = load_authors()
        authors.update(EXTRA_AUTHORS)
        for work in works:
            self.assertIn(work["author"], authors)
            self.assertLessEqual(authors[work["author"]][1], 1955)

    def test_snapshot_has_expected_authors(self):
        doc = json.loads(SNAPSHOT.read_text(encoding="utf-8"))
        authors = {w["author"] for w in doc["works"]}
        self.assertTrue({
            "Francis Bacon", "George Berkeley", "René Descartes", "Richard Hurd",
            "David Hume", "John Locke", "John Stuart Mill", "Adam Smith",
            "Thomas Hobbes", "Voltaire",
        } <= authors)


if __name__ == "__main__":
    unittest.main()
