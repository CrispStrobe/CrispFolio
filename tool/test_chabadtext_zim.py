"""Offline regression checks. Synthetic HTML, no archive dependency."""
import json
from pathlib import Path
import tempfile
import unittest

import audit_chabadtext_zim as zim


class OfflineReview(unittest.TestCase):
    def test_strict_attribution(self):
        raw = ('<div class="zim-footer"><a href="https://text.chabadpedia.com/index.php/'
               '?title=Test_Page&amp;oldid=123">origin</a> '
               f'<a href="{zim.GNU}">גרסה 1.3 או חדשה יותר</a></div>').encode()
        self.assertEqual(zim.inspect_footer(raw, "Test Page"), 123)
        for changed in (raw + raw, raw.replace(b"123", b"0123"), raw.replace(b"Test", b"Other"),
                        raw.replace(b"1.3", b"1.2"), raw.replace(b"gnu.org", b"notgnu.org"),
                        raw.replace(b"oldid=123", b"oldid=123&amp;oldid=321"),
                        raw.replace(b"origin", b"creativecommons.org")):
            with self.assertRaises(ValueError):
                zim.inspect_footer(changed, "Test Page")

    def test_unpinned_archive_never_opens(self):
        with tempfile.TemporaryDirectory() as root:
            path = Path(root) / "fake.zim"
            path.write_bytes(b"bad")
            with self.assertRaises(ValueError):
                zim.report(path)

    def test_exact_inventory_and_holds(self):
        result = json.loads(zim.REPORT.read_bytes())
        self.assertEqual(result["status"], "withheld")
        self.assertEqual(result["sha256"], zim.PIN)
        self.assertEqual(result["archive_footer"], "GFDL-1.3-or-later")
        self.assertEqual(result["live_contribution_notice"], "CC-BY-NC-SA-4.0")
        self.assertEqual(result["different_by_work"], {"torat-chaim": 7, "derech-mitzvotecha": 1})
        rows = result["pages"]
        self.assertEqual(len(rows), 79)
        self.assertEqual(sum(r["same_revision"] for r in rows), 71)
        self.assertEqual(len({r["html_sha256"] for r in rows}), 79)
        req = json.loads((zim.HERE / "chabadtext_request.json").read_bytes())
        self.assertEqual([(r["title"], r["requested_oldid"]) for r in rows],
                         [(p["title"], p["oldid"]) for g in req["groups"] for p in g["pages"]])


if __name__ == "__main__":
    unittest.main()
