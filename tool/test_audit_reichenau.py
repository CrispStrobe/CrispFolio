import copy
import json
from pathlib import Path
from types import SimpleNamespace
import unittest

from audit_reichenau import audit, check_hf_metadata


class ReichenauAuditTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tool = Path(__file__).parent
        cls.registry = json.loads((tool / "medieval_followup_acquisition.json").read_text())
        cls.batches = json.loads((tool / "medieval_witness_published.json").read_text())
        cls.review = json.loads((tool / "reichenau_unpaired_review.json").read_text())
        cls.reader = (tool.parent / "packages/folio_import/lib/src/works/medieval_ocr.g.dart").read_text()

    def test_exact_coverage(self):
        result = audit(self.registry, self.batches, self.review, self.reader)
        self.assertEqual(result["catalogue_records"], 249)
        self.assertEqual(result["paired_reader_records"], 237)
        self.assertEqual(result["distinct_nonparent_records"], 243)
        self.assertEqual(result["paired_payload_files"], 474)
        self.assertEqual(result["eligible_unpublished"], [])
        self.assertEqual(result["fully_covered_displayed_parents"], 5)
        self.assertEqual(result["partial_displayed_parents"], 1)
        self.assertEqual(len(result["unpaired_prints"]), 6)
        gerson = next(p for p in result["parent_records"] if p["id"] == "7489865")
        self.assertEqual(gerson["missing_children"], ["7489867"])

    def test_rejects_bad_partition_and_parent(self):
        registry = copy.deepcopy(self.registry)
        registry["blb"]["catalogue"].append("7483634")
        with self.assertRaisesRegex(ValueError, "duplicate catalogue"):
            audit(registry, self.batches, self.review, self.reader)
        review = copy.deepcopy(self.review)
        parent = next(r for r in review["records"] if r["kind"] == "parent")
        parent["children"].append(parent["id"])
        with self.assertRaisesRegex(ValueError, "invalid parent children"):
            audit(self.registry, self.batches, review, self.reader)

    def test_rejects_pin_drift_and_orphan_alto(self):
        reader = self.reader.replace("82fa6be7c03ec5cadd94d5034b4cdb7829e852d1", "f" * 40, 1)
        with self.assertRaisesRegex(ValueError, "reader pin drift"):
            audit(self.registry, self.batches, self.review, reader)
        batches = copy.deepcopy(self.batches)
        record = next(w for b in batches for w in b["files"] if "alto" in w)
        record["alto"]["path"] = record["alto"]["path"].replace("-alto.xml", "-ocr.txt")
        with self.assertRaisesRegex(ValueError, "invalid or duplicate pair path"):
            audit(self.registry, batches, self.review, self.reader)

    def test_hf_metadata_checks_receipts_and_immutable_sizes(self):
        batch = {"revision": "a" * 40, "receipt": "audit/medieval_" + "b" * 64 + ".json",
                 "files": [{"path": "example.txt", "bytes": 12, "sha256": "c" * 64}]}
        class API:
            missing = False
            wrong_size = False
            def get_paths_info(self, repo, paths, *, repo_type, revision):
                assert repo == "cstr/crispfolio-sources" and repo_type == "dataset" and revision == "a" * 40
                result = [SimpleNamespace(path=paths[0], size=11 if self.wrong_size else 12)]
                if not self.missing:
                    result.append(SimpleNamespace(path=paths[1], size=78))
                return result
        api = API()
        self.assertEqual(check_hf_metadata([], batch, api)["verified_payload_paths"], 1)
        api.missing = True
        with self.assertRaisesRegex(ValueError, "missing immutable"):
            check_hf_metadata([], batch, api)
        api.missing = False
        api.wrong_size = True
        with self.assertRaisesRegex(ValueError, "size mismatch"):
            check_hf_metadata([], batch, api)


if __name__ == "__main__":
    unittest.main()
