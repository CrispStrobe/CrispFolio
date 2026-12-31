import gzip
import hashlib
from eiw_evidence_links import derive
import json
import unittest
from pathlib import Path
from mirror_eiw import coverage, snapshot, COUNTED
from eiw_openiti_candidates import audit

class CoverageTest(unittest.TestCase):
    def test_overlap_date_precision(self):
        cov={'mss':[
            {'id':'a','p':'exact','early':600,'late':650,'script':['Hijazi'],'material':'Parchment','region':'UK','r':[[0,2],[1,3]]},
            {'id':'b','p':'bounds','early':600,'late':650,'script':['Hijazi'],'material':'Parchment','region':'UK','r':[[0,6235]]},
            {'id':'c','p':'partial','early':620,'late':750,'script':[],'material':'Paper','region':'FR','r':[[3,4]]},
            {'id':'d','p':'exact','early':610,'late':650,'script':[],'material':'Paper','region':'FR','r':[[0,0]],'pen':True},
        ]}
        c,m=coverage(cov,650)
        self.assertEqual(c[:5],[1,1,1,1,0])
        self.assertEqual([x['id'] for x in m],['a'])
        self.assertEqual(coverage(cov,650,earliest=True)[0][:5],[1,1,1,2,1])
        self.assertEqual(coverage(cov,script='Hijazi')[0][:5],[1,1,1,1,0])
        self.assertEqual(coverage(cov,region='FR')[0][:5],[0,0,0,1,1])

    def test_catalogue_receipt_and_evidence(self):
        folder = Path(__file__).resolve().parent / "eiw_catalogue_snapshot"
        assets = folder.parents[1] / "app/assets"
        receipt = json.loads((folder / "receipt.json").read_text(encoding="utf-8"))
        for name, metadata in receipt["files"].items():
            with self.subTest(name=name):
                data = (folder / name).read_bytes()
                self.assertEqual(len(data), metadata["bytes"])
                self.assertEqual(hashlib.sha256(data).hexdigest(), metadata["sha256"])
        for kind, count in receipt["counts"].items():
            with gzip.open(folder / f"{kind}.jsonl.gz", "rt", encoding="utf-8") as source:
                ids = [json.loads(line)["id"] for line in source]
                self.assertEqual(len(ids), count)
                self.assertEqual(len(set(ids)), count)
        self.assertEqual((assets / "eiw_quran_coverage.json.gz").read_bytes(),
                         (folder / "quran-coverage.json.gz").read_bytes())
        links = json.loads((assets / "eiw_evidence_links.json").read_text(encoding="utf-8"))
        self.assertEqual(links, derive(folder))
        self.assertTrue(all(link["source_url"].startswith("https://islamicworks.vercel.app/evidence/")
                            for link in links))

    def test_offline_reader_snapshot(self):
        path = Path(__file__).resolve().parents[1] / "app/assets/eiw_quran_coverage.json.gz"
        with gzip.open(path, "rt", encoding="utf-8") as source:
            data = json.load(source)
        self.assertEqual((data["credit"], data["licence"]), ("Early Islamic Works", "CC-BY-4.0"))
        self.assertEqual((len(data["v"]), sum(data["v"])), (114, 6236))
        self.assertEqual(len(data["mss"]), len({m["id"] for m in data["mss"]}))
        for witness in data["mss"]:
            self.assertRegex(witness["id"], r"^[a-z0-9][a-z0-9-]*$")
            self.assertLessEqual(witness["early"], witness["late"])
            for first, last in witness["r"]:
                self.assertTrue(0 <= first <= last < 6236)
        counts, selected = coverage(data)
        self.assertEqual(sum(n > 0 for n in counts), 6236)
        self.assertEqual(counts[2], sum(any(a <= 2 <= b for a, b in m["r"]) for m in selected))
        self.assertTrue(all(not m.get("pen") and m["p"] in COUNTED for m in selected))

    def test_link_is_not_edition(self):
        rows=[{"id":i,"title":i,"links":[{"label":"Fihrist","url":"https://raw.githubusercontent.com/OpenITI/0400AH/master/data/0385IbnNadim/0385IbnNadim.Fihrist/0385IbnNadim.Fihrist.JK000001-ara1"}]} for i in ("lost-a","lost-b")]
        r=audit(rows)
        self.assertEqual(r["counts"]["shared_uris"],1)
        for lead in r["leads"]:
            self.assertEqual(lead["state"],"candidate-only")
            self.assertIn("bibliographic-or-quotation-witness",lead["review_flags"])

    def test_supplement_text_only_and_alignment(self):
        from publish_eiw_supplement import prepare
        folder = Path(__file__).resolve().parent / 'eiw_translations'
        records, payloads = prepare(folder)
        self.assertEqual(len(records), 4)
        self.assertTrue(all(not path.endswith('.pdf') for path in payloads))
        self.assertEqual({r['variants']['licence_tier'] for r in records}, {'A', 'B'})
        # Preserve the independently identified unmatched lines.
        ar = {line.split('\t')[0] for line in (folder/'banat-suad/ar/readings.tsv').read_text().splitlines()}
        en = {line.split('\t')[0] for line in (folder/'banat-suad/en/readings.tsv').read_text().splitlines()}
        self.assertEqual((len(ar & en), ar-en, en-ar), (57, {'extra-3'}, {'43'}))

    def test_reviewed_editions_fail_closed(self):
        from eiw_reviewed_editions import prepare_reviewed
        import tempfile
        receipt = Path(__file__).resolve().parent / 'eiw_reviewed_editions.json'
        review = json.loads(receipt.read_text())
        self.assertEqual(len(review['editions']), 66)
        self.assertEqual(len({x['file'] for x in review['editions']}), 66)
        self.assertTrue(all(x['work'] not in review['withheld'] for x in review['editions']))
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaisesRegex(ValueError, 'changed'):
                prepare_reviewed(receipt, tmp, fetcher=lambda _: b'not the verified text')
            review['editions'][0]['licence'] = 'CC-BY-ND-4.0'
            bad = Path(tmp)/'bad.json'
            bad.write_text(json.dumps(review))
            with self.assertRaisesRegex(ValueError, 'not cleared'):
                prepare_reviewed(bad, tmp, fetcher=lambda _: self.fail('unexpected download'))

    def test_generated_catalogue(self):
        from generate_eiw_catalogue import generate, RECEIPT, PINS, DEST
        review = json.loads(RECEIPT.read_text())
        pins = json.loads(PINS.read_text())
        self.assertEqual(DEST.read_text(), generate(review, pins))
        pins["revision"] = "main"
        with self.assertRaisesRegex(ValueError, "immutable"):
            generate(review, pins)

    def test_actual_snapshot_if_present(self):
        folder=Path('eiw')
        if not (folder/'coverage.html').exists(): self.skipTest('live snapshot not cached')
        rows,cov,counts=snapshot(folder)
        self.assertEqual(sum(counts.values()),len(rows))
        c,m=coverage(cov)
        self.assertEqual(sum(x>0 for x in c),6236)
        self.assertTrue(all(x['p'] in COUNTED for x in m))

if __name__=='__main__': unittest.main()
