import unittest
from reconcile_dieterici_edition import (reconcile, OLD_WORK, OLD_SOURCE, OLD_ID, OLD_PATH, NEW_WORK,
                                         NEW_SOURCE, NEW_ID, NEW_PATH, SCAN_PATH, EXPECTED, PD)

class ReconcileDietericiTest(unittest.TestCase):
    def tables(self):
        new_work=dict(id=NEW_WORK,title="Philosophical treatises")
        old_work=dict(id=OLD_WORK,title="Philosophische Abhandlungen")
        new_source=dict(id=NEW_SOURCE,licence=PD,year="1892",url="https://archive.org/details/b24856630")
        old_source=dict(id=OLD_SOURCE,licence=PD,year="1892",url="https://wellcomecollection.org/works/byqgenay",rights={"basis":"PDM"})
        scan=dict(id=NEW_SOURCE+"/de-facsimile",path=SCAN_PATH,language="de",licence=PD)
        text=dict(id=OLD_ID,path=OLD_PATH,language="de",licence=PD,sha256=EXPECTED)
        return {"works":[new_work,old_work], "sources":[new_source,old_source], "variants":[scan,text],
                "translations":[{"id":OLD_ID}],"manifest":[{"id":scan["id"],"author":{"id":"al-farabi"},
                    "work":new_work,"source":new_source,"variant":scan},
                    {"id":OLD_ID,"author":{"id":"al-farabi"},"work":old_work,"source":old_source,"variant":text}]}
    def test_exact_canonical_path_and_no_scan_replacement(self):
        tables=self.tables()
        tables["translations"].extend([{"id":"other","value":1},{"id":"other","value":2}])
        self.assertTrue(reconcile(tables))
        self.assertEqual(len([r for r in tables["translations"] if r["id"]=="other"]),2)
        self.assertEqual(len(tables["works"]),1)
        self.assertEqual({r["path"] for r in tables["variants"]},{SCAN_PATH,NEW_PATH})
        self.assertEqual(next(r for r in tables["variants"] if r["id"]==NEW_ID)["sha256"],EXPECTED)
        self.assertFalse(reconcile(tables))
    def test_refuse_different_bytes(self):
        tables=self.tables()
        tables["variants"][1]["sha256"]="different"
        with self.assertRaises(ValueError):
            reconcile(tables)

if __name__=="__main__":
    unittest.main()
