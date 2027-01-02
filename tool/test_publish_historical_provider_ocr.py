import json
from pathlib import Path
import tempfile
import unittest

from publish_historical_provider_ocr import REGISTRY, REVIEWED, stage_variant, PD
from compact_alto_readings import file_sha


class HistoricalProviderPublicationTest(unittest.TestCase):
    def test_exact_origin_and_quality_gate(self):
        report = json.loads(REVIEWED.read_text())[0]
        d = next(r for r in json.loads(REGISTRY.read_text())
                 if r["item"] == report["item"] and r["format"] == "txt")
        key = f'{d["author"]}/{d["work"]}/internet-archive-{d["item"]}'
        old = dict(path=f'authors/{d["author"]}/works/{d["work"]}/internet-archive-{d["item"]}/{d["language"]}-raw-ocr.txt',
                   sha256=d["sha256"],bytes=d["bytes"],licence=PD,credit="source",
                   store_eligible=False,commercial_training_candidate=False,licence_tier="B")
        source = dict(id=key,url=d["meta_url"],edition=d["edition"],licence=PD,
                      rights={"basis":d["rights_evidence"]})
        with tempfile.TemporaryDirectory() as tmp:
            out=Path(tmp)
            local=out/(d["item"]+"-page-ocr.txt")
            local.write_text("Test")
            (out/(d["item"]+"-pages.json")).write_text("[]")
            report=dict(report,reading_sha256=file_sha(local),reading_bytes=4)
            new,_,_=stage_variant(d,report,old,source,out)
            self.assertEqual(new["derived_from"],old["path"])
            self.assertFalse(new["store_eligible"])
            self.assertEqual(new["conversion_type"],"ia-djvu-page-v1")
            with self.assertRaises(ValueError):
                stage_variant(d,report,dict(old,sha256="0"*64),source,out)
            with self.assertRaises(ValueError):
                stage_variant(d,dict(report,status="needs-review"),old,source,out)
            with self.assertRaises(ValueError):
                stage_variant(d,report,old,dict(source,rights={}),out)


if __name__ == "__main__":
    unittest.main()
