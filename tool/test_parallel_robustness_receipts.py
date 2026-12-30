"""No-network, stdlib integrity and safety checks for committed diagnostic receipts."""
import hashlib
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


def receipt(name):
    raw = (ROOT / f"parallel-robustness-{name}.json").read_bytes()
    return json.loads(raw), hashlib.sha256(raw).hexdigest()


def totals(rows):
    rows = list(rows)
    return tuple(sum(r[k] for r in rows) for k in ("gold", "correct", "wrong"))


class RobustnessReceiptsTest(unittest.TestCase):
    def test_source_controls(self):
        audit, _ = receipt("source-audit")
        mem = {e["language"]: e for e in audit["editions"] if e["work"] == "Mem"}
        self.assertEqual((mem["grc"]["words"], mem["eng"]["words"]), (2493, 4759))
        self.assertEqual((mem["grc"]["parentheticalWords"], mem["eng"]["parentheticalWords"]), (31, 544))
        for name in ("full-poet", "full-Poet-eng"):
            doc, _ = receipt(name)
            panels = doc["panels"]
            self.assertEqual(len(panels), 1)
            if name == "full-poet":
                greek = panels[0]["inputs"][0]["sha256"]
                refs = panels[0]["selectedRefs"]
            else:
                self.assertEqual(panels[0]["inputs"][0]["sha256"], greek)
                self.assertEqual(panels[0]["selectedRefs"], refs)

    def test_frozen_transfers_remain_unqualified(self):
        dev, dev_sha = receipt("development")
        qual, qual_sha = receipt("qualification")
        ref, ref_sha = receipt("refinement")
        conf, _ = receipt("confirmation")
        self.assertEqual(qual["developmentReceiptSha256"], dev_sha)
        self.assertEqual(ref["originalDevelopmentSha256"], dev_sha)
        self.assertEqual(ref["originalQualificationSha256"], qual_sha)
        self.assertEqual(conf["refinementSha256"], ref_sha)
        self.assertEqual(qual["selected"], dev["selected"])
        self.assertEqual(conf["selected"], ref["selected"])
        self.assertEqual(ref["examinedAudits"], [dev["audit"], qual["audit"]])
        self.assertEqual([x["audit"]["vectors"] for x in (dev, qual, conf)], [421, 126, 131])
        self.assertEqual([len(x["results"]) for x in (dev, qual, ref, conf)], [60, 20, 80, 20])
        self.assertEqual([len(x["panels"]) for x in (dev, qual, conf)], [6, 2, 2])
        self.assertEqual([x["gridSize"] for x in (dev, qual, ref, conf)], [688, 688, 1712, 1712])
        self.assertEqual([x["safe"] for x in (dev, qual, ref, conf)], [True, False, True, False])
        self.assertTrue(all(not x["qualified"] for x in (dev, qual, ref, conf)))
        self.assertEqual(totals(r["methods"]["balanced"] for r in dev["results"]), (650, 455, 66))
        self.assertEqual(totals(r["extension"] for r in dev["results"]), (650, 468, 63))
        self.assertEqual(totals(r["methods"]["balanced"] for r in qual["results"]), (122, 58, 16))
        self.assertEqual(totals(r["extension"] for r in qual["results"]), (122, 59, 16))
        self.assertEqual(totals(r["baseline"] for r in ref["results"]), (772, 513, 82))
        self.assertEqual(totals(r["repaired"] for r in ref["results"]), (772, 525, 80))
        self.assertEqual(totals(r["baseline"] for r in conf["results"]), (122, 48, 12))
        self.assertEqual(totals(r["repaired"] for r in conf["results"]), (122, 50, 17))
        for x in (qual, conf):
            cases = x["results"]
            old = lambda r: r["methods"]["balanced"] if x is qual else r["baseline"]
            new = lambda r: r["extension"] if x is qual else r["repaired"]
            self.assertTrue(any(new(r)["correct"] < old(r)["correct"] or
                                any(new(r)[k] > old(r)[k] for k in ("wrong", "absentSource", "absentTarget"))
                                for r in cases))
        ids = [{p["id"] for p in x["panels"]} for x in (dev, qual, conf)]
        self.assertTrue(all(not ids[i] & ids[j] for i in range(3) for j in range(i)))

    def test_full_controls_are_distinct_and_not_promoted(self):
        for name, count, expected in (
            ("full-poet", 324, ((61, 44, 4), (61, 61, 4), (61, 61, 5))),
            ("full-Poet-eng", 311, ((61, 44, 1), (61, 60, 3), (61, 61, 3))),
            ("full-Mem", 402, ((68, 24, 11), (68, 51, 4), (68, 63, 7))),
        ):
            with self.subTest(name=name):
                doc, _ = receipt(name)
                self.assertIsNone(doc["maxWindowsPerUnit"])
                self.assertEqual(doc["audit"]["vectors"], count)
                self.assertEqual(doc["audit"]["truncated"], 0)
                self.assertIsNone(doc["selected"])
                self.assertFalse(doc["qualified"])
                self.assertEqual(tuple(totals(r["methods"][method] for r in doc["results"])
                                       for method in ("balanced", "window-scaled", "centered")), expected)
                disjoint = next(r["methods"] for r in doc["results"] if r["scenario"] == "disjoint")
                for method in ("window-scaled", "centered"):
                    self.assertGreater(disjoint[method]["wrong"], disjoint["balanced"]["wrong"])

    def test_base_model_comparison_uses_identical_input(self):
        small, _ = receipt("mem-small")
        base, _ = receipt("mem-base")
        self.assertEqual(small["audit"]["encodingSha256"], base["audit"]["encodingSha256"])
        self.assertEqual(small["audit"]["manifestSha256"], base["audit"]["manifestSha256"])
        self.assertEqual(small["audit"]["vectors"], 71)
        self.assertEqual(base["audit"]["vectors"], 71)
        self.assertNotEqual(base["audit"]["modelSha256"], small["audit"]["modelSha256"])
        self.assertEqual(totals(r["methods"]["balanced"] for r in small["results"]), (68, 14, 26))
        self.assertEqual(totals(r["methods"]["balanced"] for r in base["results"]), (68, 7, 17))
        self.assertEqual(totals(r["methods"]["trimmed"] for r in base["results"]), (68, 15, 11))


if __name__ == "__main__":
    unittest.main()
