import json,tempfile,unittest
from pathlib import Path
from hallberg_mixed import GRANTS,HELD,checked
from hallberg_mixed_reader import materialize
from hallberg_bulk import json_bytes

ROOT=Path(__file__).resolve().parent
class MixedHallbergTests(unittest.TestCase):
    def test_strict_four_edition_gate(self):
        self.assertEqual(len(GRANTS),4)
        self.assertEqual(sum(v[1]=='A' for v in GRANTS.values()),1)
        self.assertIn('same licence',HELD['30475042'])
        for key in list(GRANTS)+list(HELD):
            with self.assertRaises(ValueError):checked(key,b'<div class="copyright">not the reviewed source</div>')
    def test_reader_rows_match_exact_catalogue_and_tier(self):
        data=json.loads((ROOT/'hallberg_mixed_review.json').read_bytes())
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);(p/'tool').mkdir();r=p/'receipt.json';c=p/'catalogue.jsonl';r.write_bytes(json_bytes(data));c.write_text(''.join(json.dumps(x['variants'])+'\n' for x in data['records']))
            self.assertEqual(materialize(r,'a'*40,c,p),4)
            coverage=[json.loads(line) for line in (p/'tool/hallberg_mixed_coverage.jsonl').read_text().splitlines()]
            self.assertEqual(sum(x['licence_tier']=='B' for x in coverage),3)
            c.write_text('{}\n')
            with self.assertRaises((ValueError,KeyError)):materialize(r,'a'*40,c,p)
if __name__=='__main__':unittest.main()
