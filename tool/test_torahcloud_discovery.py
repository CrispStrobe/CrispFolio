import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from mirror_torahcloud_discovery import checked, merge, records, validate_row, LICENCES, REGISTRY
from mirror_hq_hebrew import stats


class TorahCloudDiscoveryTests(unittest.TestCase):
    def setUp(self):
        self.payload = {"title": "Sample", "versionTitle": "Edition", "license": "CC-BY",
                        "language": "he", "text": ["אב", "", "גָּד"]}
        raw = json.dumps(self.payload).encode()
        self.raw = raw
        self.row = dict(title="Sample", version="Edition", source_license="CC-BY",
                        export_language="he", language="he", licence="CC-BY-3.0", tier="A",
                        source_url="https://storage.googleapis.com/sefaria-export/json/Sample/Hebrew/Edition.json",
                        api="https://www.sefaria.org/api/texts/versions/Sample", author="author",
                        author_name="Author", work="sample", source_id="edition", variant="he-json",
                        path="authors/author/works/sample/edition/he-json.json", bytes=len(raw),
                        sha256=hashlib.sha256(raw).hexdigest(), credit="Attribution", heTitle="דוגמה",
                        scope="as supplied", version_source="https://example.org", version_notes="",
                        pointing=stats(self.payload), nonempty_segments=2, empty_segments=1)
        self.versions = [dict(versionTitle="Edition", language="he", actualLanguage="he",
                              license="CC-BY", versionSource="https://example.org", versionNotes="")]

    def test_exact_verification_and_rights_drift(self):
        checked(self.row, self.raw, self.versions)
        drift = copy.deepcopy(self.versions)
        drift[0]["license"] = "CC-BY-NC"
        with self.assertRaises(ValueError):
            checked(self.row, self.raw, drift)

    def test_torahcloud_assets_never_accepted(self):
        r = dict(self.row, source_url="https://torahcloud.org/assets/text.json")
        with self.assertRaises(ValueError):
            validate_row(r)

    def test_tier_and_no_unclear_rights(self):
        for r in (dict(self.row, source_license="CC-BY-NC", licence="CC-BY-NC-4.0"),
                  dict(self.row, source_license="CC-BY-ND", licence="CC-BY-ND-4.0")):
            with self.assertRaises(ValueError):
                validate_row(r)

    def test_dedup_and_idempotence(self):
        tables = {t: {} for t in ("authors", "works", "sources", "variants")}
        manifest = {}
        merge(tables, manifest, [self.row])
        first = copy.deepcopy((tables, manifest))
        merge(tables, manifest, [self.row])
        self.assertEqual(first, (tables, manifest))
        duplicate = dict(self.row, source_id="another", path="authors/author/works/sample/another/he-json.json")
        with self.assertRaises(ValueError):
            merge(tables, manifest, [duplicate])

    def test_base_tractates_and_kaufmann_hold(self):
        rows = json.loads(REGISTRY.read_text())["works"]
        base = [r for r in rows if r.get("base_reader_id")]
        self.assertEqual(len(base), 100)
        self.assertEqual(len({r["base_reader_id"] for r in base}), 100)
        self.assertEqual(sum(r["tier"] == "A" for r in base), 63)
        self.assertEqual(sum(r["language"] == "arc" for r in base), 37)
        self.assertFalse(any("Kaufmann manuscript" in r["version"] for r in rows))
        bavli = next(r for r in base if r["language"] == "arc")
        validate_row(bavli)
        with self.assertRaises(ValueError):
            validate_row(dict(bavli, version="unrelated edition"))

    def test_reader_rows_fail_closed(self):
        from torahcloud_index import rows
        from tc_rights import effective
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "tool").mkdir()
            (root / "tool/torahcloud_editions.json").write_bytes(REGISTRY.read_bytes())
            self.assertEqual(list(rows("judaica-etext-a", root)), [])
            pin = root / "tool/torahcloud_revision.json"
            pin.write_text(json.dumps({"revision": "a" * 40, "registry_sha256": "bad"}))
            with self.assertRaises(ValueError):
                list(rows("judaica-etext-a", root))
            pin.write_text(json.dumps({"revision": "a" * 40,
                                       "registry_sha256": hashlib.sha256(REGISTRY.read_bytes()).hexdigest()}))
            all_rows = json.loads(REGISTRY.read_text())["works"]
            for tier in ("a", "b"):
                generated = list(rows("judaica-etext-" + tier, root))
                expected = [r for r in all_rows if r["tier"] == tier.upper()]
                self.assertEqual(len(generated), len(expected))
                self.assertTrue(all(c[6].endswith("|" + "a" * 40) for c in generated))
                self.assertEqual({c[7] for c in generated}, {effective(r)["licence"] for r in expected})

    def test_registry(self):
        rows = json.loads(REGISTRY.read_text())["works"]
        self.assertTrue(rows)
        self.assertEqual(len(rows), len({r["sha256"] for r in rows}))
        self.assertEqual(len(rows), len({r["path"] for r in rows}))
        for r in rows:
            validate_row(r)
            self.assertIn(r["tier"], ("A", "B"))
            self.assertGreater(r["nonempty_segments"], 0)


if __name__ == "__main__":
    unittest.main()
