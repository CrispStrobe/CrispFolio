import copy, json, unittest
from pathlib import Path
from otzar_publish import apply_quality_corrections,merge,TABLES
from otzar_index import rows

class QualityReviewTest(unittest.TestCase):
    def test_existing_relabel_does_not_change_payload_identity(self):
        p=Path(__file__).with_name("otzar_editions.json")
        old=next(r for r in json.loads(p.read_bytes())["works"] if "OCR" in r.get("version_notes",""))
        tables={x:{} for x in TABLES};manifest={};merge(tables,manifest,[old])
        key="/".join(old[x] for x in ("author","work","source_id","variant"))
        c=dict(id=key,sha256=old["sha256"],source_url=old["source_url"],quality="ocr",evidence=old["version_notes"])
        before=copy.deepcopy(tables["variants"][key])
        apply_quality_corrections(tables,manifest,[c])
        after=tables["variants"][key]
        self.assertEqual(after["quality"],"ocr")
        self.assertEqual(after["sha256"],before["sha256"])
        self.assertEqual(after["path"],before["path"])
        self.assertEqual(after["licence"],before["licence"])
        self.assertEqual(manifest[key]["variant"]["quality"],"ocr")
        apply_quality_corrections(tables,manifest,[c])
        with self.assertRaises(ValueError):apply_quality_corrections(tables,manifest,[dict(c,sha256="0"*64)])
        self.assertTrue(any(x[0].endswith(old["id"]) and "Quality: ocr" in x[13] for x in rows("otzar-etext-a")))

if __name__=="__main__":unittest.main()
