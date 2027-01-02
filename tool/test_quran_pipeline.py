import json
import tempfile
import unittest
from pathlib import Path

from licence_tiers import tier
from mirror_quran import (
    audit_clearance,
    load_clearance,
    stage_payload,
    verify_staged_audit,
    write_audit_receipt,
)


class QuranPipelineTests(unittest.TestCase):
    def test_ogl_uk_is_tier_a(self):
        self.assertEqual(tier("LicenseRef-OGL-UK-3.0"), "A")
        self.assertEqual(tier("LicenseRef-Etalab-2.0"), "A")
        self.assertEqual(tier("LicenseRef-Tanzil-Verbatim"), "excluded")
        self.assertEqual(tier("LicenseRef-QuranEnc"), "excluded")

    def test_clearance_ledger_valid(self):
        ledger = load_clearance()
        buckets = audit_clearance(ledger)
        self.assertGreaterEqual(len(buckets["A"]), 4)
        self.assertGreaterEqual(len(buckets["B"]), 1)
        self.assertGreaterEqual(len(buckets["excluded"]), 3)
        # Tanzil verbatim and AlQuran Cloud must stay excluded.
        excluded_ids = {i["id"] for i in buckets["excluded"]}
        self.assertIn("tanzil-uthmani-simple", excluded_ids)
        self.assertIn("alquran-cloud-api", excluded_ids)

    def test_stage_and_verify_two_tiers(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            # Excluded licence must fail.
            with self.assertRaises(ValueError):
                stage_payload(
                    staging_dir=root,
                    item_id="tanzil",
                    author_id="tanzil",
                    author_name="Tanzil",
                    work_id="quran",
                    work_title="Quran",
                    source_id="tanzil",
                    variant_id="simple",
                    language="ar",
                    licence="LicenseRef-Tanzil-Verbatim",
                    credit="Tanzil",
                    source_url="https://tanzil.net",
                    payload=b"{}",
                )
            # Tier B without explicit opt-in must fail.
            with self.assertRaises(ValueError):
                stage_payload(
                    staging_dir=root,
                    item_id="qac",
                    author_id="qac",
                    author_name="Kais Dukes",
                    work_id="quran-morph",
                    work_title="QAC Morphology",
                    source_id="qac-0.4",
                    variant_id="overlay",
                    language="ar",
                    licence="GPL-3.0-or-later",
                    credit="Kais Dukes, GPL-3.0",
                    source_url="https://corpus.quran.com",
                    payload=b'{"layer":"morphology"}',
                )
            rec_a = stage_payload(
                staging_dir=root,
                item_id="pickthall",
                author_id="pickthall",
                author_name="Marmaduke Pickthall",
                work_id="quran",
                work_title="The Meaning of the Glorious Koran",
                source_id="pd-1930",
                variant_id="en",
                language="en",
                licence="LicenseRef-Public-Domain",
                credit="Public Domain",
                source_url="https://example.org/pickthall",
                payload=b'{"1.1":"In the name of Allah"}',
            )
            rec_b = stage_payload(
                staging_dir=root,
                item_id="qac",
                author_id="qac",
                author_name="Kais Dukes",
                work_id="quran-morph",
                work_title="QAC Morphology",
                source_id="qac-0.4",
                variant_id="overlay",
                language="ar",
                licence="GPL-3.0-or-later",
                credit="Kais Dukes, GPL-3.0",
                source_url="https://corpus.quran.com",
                payload=b'{"layer":"morphology"}',
                tier_b_opt_in=True,
            )
            self.assertEqual(rec_a["variant"]["licence_tier"], "A")
            self.assertTrue(rec_a["variant"]["store_eligible"])
            self.assertEqual(rec_b["variant"]["licence_tier"], "B")
            self.assertFalse(rec_b["variant"]["store_eligible"])
            self.assertFalse(rec_b["variant"]["commercial_training_candidate"])

            audit_path = write_audit_receipt(root, [rec_a, rec_b])
            verified = verify_staged_audit(root, audit_path)
            self.assertEqual(len(verified), 2)

            # Tampering with staged bytes must fail verification.
            (root / rec_a["variant"]["path"]).write_bytes(b"tampered")
            with self.assertRaises(ValueError):
                verify_staged_audit(root, audit_path)


if __name__ == "__main__":
    unittest.main()
