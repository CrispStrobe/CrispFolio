"""Offline checks for edition pinning and per-work attribution."""
import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from build_hf_catalog import Catalog, add_sefaria
from mirror_sefaria_vocalized import SNAPSHOT, verified


class PointedTextsTest(unittest.TestCase):
    def setUp(self):
        self.registry = json.loads(SNAPSHOT.read_bytes())
        self.row = self.registry["works"][0]
        self.payload = {
            "title": self.row["title"],
            "versionTitle": self.row["edition_title"],
            "language": "he",
            "license": self.row["expected_json_licence"],
            "text": {"Introduction": ["שָׁלוֹם"]},
        }

    def encode(self):
        raw = json.dumps(self.payload, ensure_ascii=False).encode()
        self.row["sha256"] = hashlib.sha256(raw).hexdigest()
        self.row["bytes"] = len(raw)
        return raw

    def test_six_unique_editions_and_rights(self):
        works = self.registry["works"]
        self.assertEqual(len(works), 6)
        self.assertEqual(len({w["file"] for w in works}), len(works))
        self.assertEqual(sum(w["licence"] == "CC0-1.0" for w in works), 5)
        for w in works:
            self.assertEqual(w["expected_json_licence"], w["rights"]["license"])
            self.assertEqual(w["edition_title"], w["rights"]["versionTitle"])
            self.assertEqual(w["rights"]["language"], "he")
            self.assertRegex(w["sha256"], "^[a-f0-9]{64}$")
            self.assertIn("sefaria-vocalized", w["file"])
            self.assertIn("Sefaria", w["credit"])

    def test_rejects_changed_or_unlicensed_editions(self):
        raw = self.encode()
        verified(self.row, raw, [self.row["rights"]])
        with self.assertRaisesRegex(ValueError, "bytes changed"):
            verified(self.row, raw + b" ")
        with self.assertRaisesRegex(ValueError, "API changed"):
            verified(self.row, raw, [{**self.row["rights"], "license": "unknown"}])
        row = copy.deepcopy(self.row)
        row["licence"] = "LicenseRef-Public-Domain"
        with self.assertRaisesRegex(ValueError, "unresolved rights"):
            verified(row, raw)
        self.payload["license"] = "unknown"
        with self.assertRaisesRegex(ValueError, "mismatched edition"):
            verified(self.row, self.encode())

    def test_catalog_records_checked_edition_and_exact_bytes(self):
        with tempfile.TemporaryDirectory() as d:
            raw = self.encode()
            path = Path(d) / self.row["file"]
            path.parent.mkdir(parents=True)
            path.write_bytes(raw)
            c = Catalog(d)
            add_sefaria(c, {**self.registry, "works": [self.row]})
            c.write()
            record = json.loads((Path(d) / "manifest.jsonl").read_bytes())
            self.assertEqual(record["variant"]["sha256"], hashlib.sha256(raw).hexdigest())
            self.assertEqual(record["source"]["rights"], self.row["rights"])
            self.assertEqual(record["variant"]["credit"], self.row["credit"])
