"""Offline reader registry and coverage checks (no HF token required)."""
import json
from pathlib import Path
import tempfile
import unittest

from dcgas_index import records, rows, ROOT, AUDIT, AUDIT_SHA256, REVISION, update_coverage
from mirror_dcgas_arabic import sha
from alcorpus_supplement_index import rows as supplement_rows
from dcgas_full_reader import rows as full_rows


class DCGASIndexTests(unittest.TestCase):
    def test_exact_pins_tier_and_reader_rows(self):
        items = list(records())
        reader = list(rows())
        raw = (ROOT / 'tool/dcgas_arabic_works.json').read_bytes()
        self.assertEqual(sha(raw), AUDIT_SHA256)
        self.assertEqual(len(items), 15)
        supplement = list(supplement_rows())
        self.assertEqual(len(supplement), 7)
        self.assertEqual(len(reader), 330)
        self.assertEqual(len({r[0] for r in reader}), 330)
        self.assertEqual(reader[len(items):22], supplement)
        self.assertEqual(reader[22:], list(full_rows()))
        self.assertEqual(len(reader[22:]), 308)
        self.assertEqual(sum(r[1] == "ar" for r in reader), 110)
        self.assertEqual(sum(r[7] == "CC-BY-4.0" for r in reader), 1)
        self.assertTrue(all(r[6].endswith("|c6459f543b665bd194b032e5097f57e5444a57a6") for r in reader[22:]))
        self.assertEqual({r[0] for r in reader if r[7] == "CC-BY-4.0"}, {"dcgas.dcgas-2025-gal-inhippaphor-transl-ar1"})
        full = json.loads((ROOT / "tool/dcgas_full_reader.json").read_bytes())
        self.assertEqual(full["receipt_sha256"], "1f279e2ada68cac993d12cb34d7b733a3ff0363958faed3b17cb022356558258")
        pin = json.loads((ROOT / "tool/dcgas_full_pins.json").read_bytes())
        self.assertEqual({(r["variants"]["sha256"], r["variants"]["bytes"]) for r in full["records"]},
                         {(p["sha256"], p["bytes"]) for p in pin["pins"]})
        coverage = list(map(json.loads, (ROOT / "tool/dcgas_full_coverage.jsonl").read_text().splitlines()))
        self.assertEqual(len(coverage), 92)
        expected_ar = {r[0]: r[6].split("|")[:2] for r in reader[22:] if r[1] == "ar"}
        self.assertEqual({r["reader"]: [r["path"], r["sha256"]] for r in coverage}, expected_ar)
        for (ident, a, w, s, v), line in zip(items, reader[:len(items)], strict=True):
            self.assertEqual(line[0], ident)
            self.assertEqual(line[6], '|'.join([v['path'], v['sha256'], REVISION]))
            self.assertEqual(line[7], 'CC-BY-SA-4.0')
            self.assertIn('Original TEI bytes', line[13])
        self.assertEqual(sum(r[4]['bytes'] for r in items), 2803622)
        generated = ROOT/'packages/folio_import/lib/src/works/dcgas.g.dart'
        expected = "\n".join("\t".join(r).rstrip("\t") for r in reader)
        self.assertIn("const rows = r'''\n"+expected+"\n''';", generated.read_text())

    def test_coverage_matches_all_pins(self):
        index = {x['reader']:x for x in map(json.loads,(ROOT/'tool/arabic_coverage.jsonl').read_text().splitlines())}
        known = [index[ident] for ident, *_ in records()]
        self.assertEqual(len(known),15)
        self.assertEqual(sum(x['words'] for x in known),255645)
        self.assertEqual(sum(x['marked_words'] for x in known),16552)
        for x, (_, _, _, _, v) in zip(known, records(), strict=True):
            self.assertEqual(x['sha256'],v['sha256'])
            self.assertEqual(x['path'],v['path'])
            self.assertEqual(x['licence_tier'],'B')
            self.assertEqual(x['quality'],'scholarly-tei')

    def test_bad_registry_and_audit_fail_closed(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); (root/'tool').mkdir()
            (root/'tool/dcgas_arabic_works.json').write_text('{}')
            with self.assertRaisesRegex(ValueError,'registry'):
                list(records(root))
            (root/'tool/arabic_coverage.jsonl').write_text('')
            audit=root/AUDIT; audit.parent.mkdir()
            audit.write_text('{}')
            with self.assertRaisesRegex(ValueError,'audit'):
                update_coverage(root,root)
            self.assertEqual((root/'tool/arabic_coverage.jsonl').read_text(),'')


if __name__ == '__main__':
    unittest.main()
