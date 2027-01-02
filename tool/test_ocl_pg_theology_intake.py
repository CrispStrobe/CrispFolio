import json
import unittest

from ocl_pg_theology_intake import SNAPSHOT, check_credits, check_header, load_authors


class OclPgTheologyIntakeTest(unittest.TestCase):
    def test_snapshot(self):
        doc = json.loads(SNAPSHOT.read_text(encoding="utf-8"))
        works = doc["works"]
        self.assertEqual(184, len(works))
        self.assertEqual("christian-theology", doc["collection_id"])
        self.assertEqual(184, len({w["id"] for w in works}))
        self.assertTrue(all(w["licence"] == "LicenseRef-Public-Domain" for w in works))
        self.assertTrue(all("/project-gutenberg/" in w["mirror_path"] for w in works))
        self.assertTrue(all(w["bytes"] > 0 and len(w["sha256"]) == 64 for w in works))
        self.assertTrue(all("Public domain in the US and EU/UK" in w["rights_basis"] for w in works))
        authors = load_authors()
        for work in works:
            self.assertIn(work["author"], authors)
            self.assertLessEqual(authors[work["author"]][1], 1955)

    def test_credit_allowlist_is_fail_closed(self):
        self.assertEqual([], check_credits({}))
        self.assertEqual(
            [("Editor", "George Offor", 1864)],
            check_credits({"Editor": "George Offor"}),
        )
        with self.assertRaises(ValueError):
            check_credits({"Translator": "Someone Modern"})

    def test_header_requires_pg_marker(self):
        with self.assertRaises(ValueError):
            check_header(b"not a PG text")
        meta = check_header(b"The Project Gutenberg eBook\nTitle: Example\nAuthor: Someone\n")
        self.assertEqual("Example", meta["Title"])


if __name__ == "__main__":
    unittest.main()
