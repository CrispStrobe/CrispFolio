import json
from pathlib import Path
import unittest

from audit_ocp import REVIEWED, REVISION
from generate_ocp_catalogue import generate, OUT
from licence_tiers import tier

ROOT = Path(__file__).resolve().parents[1]

class OcpInventoryTest(unittest.TestCase):
    def test_inventory_and_catalogue_agree(self):
        manifest = json.loads((ROOT / "tool/ocp_editions.json").read_text())
        inventory = json.loads((ROOT / "tool/ocp_inventory.json").read_text())
        receipt = json.loads((ROOT / "tool/ocp_receipt.json").read_text())
        self.assertEqual(manifest["revision"], REVISION)
        self.assertEqual(inventory["revision"], REVISION)
        self.assertEqual(len(inventory["files"]), 70)
        rows = manifest["editions"]
        self.assertEqual(len(rows), len(REVIEWED))
        self.assertEqual(len(rows), len({r["info"]["id"] for r in rows}))
        files = {f["file"]: f for f in inventory["files"]}
        receipts = {r["id"]: r for r in receipt}
        self.assertEqual(set(receipts), {r["info"]["id"] for r in rows})
        for row in rows:
            with self.subTest(id=row["info"]["id"]):
                source = files[row["file"]]
                self.assertEqual(source["sha256"], row["sha256"])
                v = source["versions"][row["version"]]
                self.assertEqual(v["title"], row["version_title"])
                witness = next(w for w in v["witnesses"] if w["siglum"] == row["witness"])
                self.assertEqual(witness["status"], "approved A")
                self.assertEqual(tier(row["info"]["licence"]), row["tier"])
                self.assertEqual(receipts[row["info"]["id"]]["source_sha256"], row["sha256"])
                self.assertNotEqual(row["witness"], "OCP-Trans")
        self.assertEqual(generate(manifest, inventory), OUT.read_text())

    def test_explicit_quarantine(self):
        inventory = json.loads((ROOT / "tool/ocp_inventory.json").read_text())
        files = {f["file"]: f for f in inventory["files"]}
        self.assertIn("by-nc", files["ApDan_TEI.xml"]["declared_licence"])
        self.assertIn("Unreviewed draft", files["DeathJos.xml"]["reason"])
        for f in ["5Ezra.xml", "6Ezra.xml"]:
            self.assertTrue(all(w["status"] == "held" for w in files[f]["versions"][0]["witnesses"]))

if __name__ == "__main__":
    unittest.main()
