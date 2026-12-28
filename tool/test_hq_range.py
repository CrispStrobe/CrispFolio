import io
import json
import unittest
import zipfile
from pathlib import Path
import mirror_hq_etext as hq
import mirror_hq_range as m


class RangeTests(unittest.TestCase):
    def setUp(self):
        b=io.BytesIO()
        with zipfile.ZipFile(b,"w",compression=zipfile.ZIP_DEFLATED) as z:
            z.writestr("a.txt",b"one")
            z.writestr("b.txt",b"two")
        self.raw=b.getvalue()
        self.pin={"bytes":len(self.raw)}
        self.ranges=[]

    def fetch(self,pin,start,end):
        self.assertEqual(pin,self.pin)
        self.ranges.append((start,end))
        return self.raw[start:end+1]

    def test_exact_members(self):
        self.assertEqual(m.zip_members(self.pin,["b.txt"],self.fetch),{"b.txt":b"two"})
        self.assertGreaterEqual(len(self.ranges),3)

    def test_missing_and_corrupt(self):
        with self.assertRaises(ValueError):
            m.zip_members(self.pin,["missing"],self.fetch)
        bad=self.raw[:-22]+b"x"*22
        with self.assertRaises(ValueError):
            m.zip_members(self.pin,["b.txt"],lambda p,a,b:bad[a:b+1])

    def test_registry(self):
        r=json.loads(Path(__file__).with_name("hq_arabic_classical_supplement.json").read_text())
        self.assertEqual(len(r["books"]),3)
        self.assertFalse(r["tei"])
        self.assertEqual(sum(x["pointing"]["arabic_words"] for x in r["books"]),92376)
        for row in r["books"]:
            self.assertIn(hq.PD_PHRASE,row["rights_evidence"])
            hq.records(row)


if __name__=="__main__":
    unittest.main()
