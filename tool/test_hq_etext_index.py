import json
from pathlib import Path
import unittest

import hq_etext_index as index


class HQReaderIndexTests(unittest.TestCase):
    def test_exact_pins_and_counts(self):
        ar=json.loads((index.ROOT/"tool/hq_etext_works.json").read_text())
        he=json.loads((index.ROOT/"tool/hq_hebrew_works.json").read_text())
        for name, sources, expected in (
            ("hq-arabic",ar["books"]+[x for x in ar["tei"] if x["format"]=="txt"],123),
            ("hq-hebrew",he["works"],14),
        ):
            rows=list(index.rows(name))
            self.assertEqual(len(rows),expected)
            self.assertEqual(len({r[0] for r in rows}),expected)
            self.assertEqual({r[6] for r in rows},{x["path"]+"|"+x["sha256"] for x in sources})
            self.assertTrue(all(r[7] in ("CC-BY-4.0","LicenseRef-Public-Domain") and r[8] for r in rows))
            self.assertEqual(sum(r[1]=="arc" for r in rows),2 if name=="hq-hebrew" else 0)

    def test_generated_dart_rows_match(self):
        for name in ("hq-arabic","hq-hebrew"):
            path=index.ROOT/"packages/folio_import/lib/src/works"/(name.replace("-","_")+".g.dart")
            content=path.read_text().split("r'''\n",1)[1].rsplit("\n''';",1)[0]
            self.assertEqual(content.splitlines(),["\t".join(r) for r in index.rows(name)])


if __name__=="__main__":unittest.main()
