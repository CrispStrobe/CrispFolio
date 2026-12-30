import copy
import hashlib
import json
from pathlib import Path
import unittest
from benchmark_pooled_retrieval import frozen,PROFILES,PINS,safe,decode_grid,policies,FIELDS
from alcorpus_explicit_intervals import validate,lookup,MARKERS
from prepare_pooled_retrieval import WORKS,TRANSLATORS,STRATA,BLOCK,WIDTH,WINDOWS

ROOT=Path(__file__).resolve().parents[1]
BENCH=ROOT/"docs"/"benchmarks"


class PooledReceipts(unittest.TestCase):
    def test_explicit_interval_receipt_bidirectional_and_tamper(self):
        r=json.loads((BENCH/"ari06-bos-explicit-intervals.json").read_bytes())
        self.assertIs(validate(r),r)
        self.assertEqual(len(r["links"]),17)
        self.assertEqual(sum(len(x["latin"]["paragraphs"]) for x in r["links"]),25)
        self.assertEqual(r["arabicMarkers"],MARKERS)
        for link in r["links"]:
            self.assertEqual(lookup(r,"ar",link["arabic"]["start"]),link)
            for x in link["latin"]["paragraphs"]:
                self.assertEqual(lookup(r,"la",x),link)
        for i in [1,*range(27,32)]:
            self.assertIsNone(lookup(r,"la",i))
        self.assertIsNone(lookup(r,"ar",6))
        self.assertIsNone(lookup(r,"ar",27))
        for mutate in (lambda x:x["links"][0]["latin"]["paragraphs"].append(99),
                       lambda x:x["witnesses"]["ar"].update(sha256="0"*64),
                       lambda x:x["arabicMarkers"].pop(),lambda x:x.update(readerPromotion=True)):
            bad=copy.deepcopy(r);mutate(bad)
            with self.assertRaises(ValueError):validate(bad)

    def test_fresh_independence_and_metadata(self):
        a=json.loads((BENCH/"pooled-retrieval-fresh-source-audit.json").read_bytes())
        reg=json.loads((ROOT/"tool"/"alcorpus_works.json").read_bytes())
        records={r["id"]:r for r in reg["works"]}
        self.assertEqual(a["licence"],"CC-BY-SA-4.0")
        self.assertEqual(a["revision"],reg["revision"])
        self.assertEqual((a["manifestSha256"],a["unitsSha256"]),PINS)
        self.assertEqual(a["translatorRoster"],list(TRANSLATORS))
        self.assertEqual(tuple(a["witnesses"]),WORKS)
        self.assertEqual(a["uniqueWindows"],334)
        for w,t in zip(WORKS,TRANSLATORS):
            for l,x in a["witnesses"][w].items():
                r=records[w+"."+l]
                for k in ("id","sha256","bytes","credit"):self.assertEqual(x[k],r[k])
                if l=="la":self.assertIn("translated by: "+t+";",x["credit"])
                self.assertEqual(x["coveredWordPositions"],STRATA*BLOCK)
                self.assertEqual(x["encodedWindows"],STRATA*WINDOWS)
        self.assertEqual(len(a["spans"]["closedIntervals"]),17)

    def test_frozen_compact_grid_and_relative_gates(self):
        raw=(BENCH/"pooled-retrieval-development.json").read_bytes()
        d=json.loads(raw);p=frozen(raw)
        q=json.loads((BENCH/"pooled-retrieval-qualification.json").read_bytes())
        self.assertEqual(q["developmentReceiptSha256"],hashlib.sha256(raw).hexdigest())
        self.assertFalse(d["readerPromotion"]);self.assertFalse(q["readerPromotion"])
        self.assertEqual(q["audits"]["fresh"]["uniqueVectors"],334)
        self.assertEqual(q["audits"]["fresh"]["truncatedVectors"],0)
        expected_development={"full":(42,56,63,63),"partial":(56,95,56,56),
            "short":(0,7,7,0),"span":(76,76,9,9)}
        expected_qualification={"full":(21,23,56,57),"partial":(14,19,63,64),
            "short":(7,0,7,2),"span":(30,33,4,8)}
        for name in PROFILES:
            self.assertEqual(len(decode_grid(d["profiles"][name])),len(policies(name)))
            self.assertEqual(q["profiles"][name]["selected"],p[name][0])
            self.assertFalse(q["profiles"][name]["qualificationGate"])
            for x,ex in ((d,expected_development),(q,expected_qualification)):
                s=x["profiles"][name]["summary"]
                self.assertEqual(tuple(s[k] for k in ("baselineCorrect","correct","baselineWrong","wrong")),ex[name])
                summed={k:sum(c[k] for c in x["profiles"][name]["cases"].values()) for k in FIELDS}
                self.assertEqual(s,summed)
            self.assertTrue(safe(d["profiles"][name]["summary"]))
        changed=copy.deepcopy(d);changed["profiles"]["full"]["gridSha256"]="0"*64
        with self.assertRaises(ValueError):frozen(json.dumps(changed))
        changed=copy.deepcopy(d);changed["profiles"]["short"]["selected"]={}
        with self.assertRaises(ValueError):frozen(json.dumps(changed))


if __name__=="__main__":unittest.main()
