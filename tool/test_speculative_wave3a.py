"""Unit tests for PAIR-03 Wave 3A speculative philosophy registry and publisher."""
import json
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import publish_speculative_wave3a as pub


class SpeculativeWave3ATest(unittest.TestCase):
    def test_registry_schema_and_uniqueness(self):
        rows = json.loads(pub.REGISTRY.read_text(encoding="utf-8"))
        self.assertEqual(len(rows), 16)
        ids = [r["id"] for r in rows]
        self.assertEqual(len(ids), len(set(ids)), "duplicate candidate IDs")
        dests = set()
        for r in rows:
            self.assertIn(r["provider"], ("pg", "ia", "wiki"))
            self.assertTrue(r["raw_sha256"] and len(r["raw_sha256"]) == 64)
            self.assertGreater(r["raw_bytes"], 1000)
            dest = f"authors/{r['author']}/works/{r['work']}/{r['source_slug']}/{r['variant_slug']}.txt"
            self.assertNotIn(dest, dests, f"duplicate dest {dest}")
            dests.add(dest)
            if r["provider"] == "wiki":
                self.assertIn("CC BY-SA 4.0", r["credit"])
                self.assertTrue(r.get("clean_sha256") and len(r["clean_sha256"]) == 64)
                self.assertTrue(r.get("history"))
            elif r["provider"] == "ia":
                self.assertTrue(r.get("md5") and len(r["md5"]) == 32)
                self.assertIn("Public Domain Mark 1.0", r["rights_basis"])

    def test_clean_wikitext_strips_templates_and_keeps_body(self):
        sample = (
            "{{header|title=[[Monadology]]|author=Leibniz}}\n"
            "<div class=prose>\n"
            "== Section 1 ==\n"
            "1. The '''Monad''' is a ''simple'' [[substance|substance]].<ref>Note</ref>\n"
            "[[Category:Philosophy]]\n"
            "</div>\n"
        )
        cleaned = pub.clean_wikitext(sample)
        self.assertNotIn("{{", cleaned)
        self.assertNotIn("<ref>", cleaned)
        self.assertNotIn("Category:", cleaned)
        self.assertIn("Section 1", cleaned)
        self.assertIn("1. The Monad is a simple substance.", cleaned)


if __name__ == "__main__":
    unittest.main()
