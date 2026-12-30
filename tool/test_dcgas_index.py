"""Offline reader registry and coverage checks (no HF token required)."""
import json
from pathlib import Path
import tempfile
import unittest

from dcgas_index import records, rows, ROOT, AUDIT, AUDIT_SHA256, REVISION, update_coverage
from mirror_dcgas_arabic import sha


class DCGASIndexTests(unittest.TestCase):
    def test_exact_pins_tier_and_reader_rows(self):
        items = list(records())
        reader = list(rows())
        raw = (ROOT / 'tool/dcgas_arabic_works.json').read_bytes()
        self.assertEqual(sha(raw), AUDIT_SHA256)
        self.assertEqual(len(items), 15)
        # The verified supplementary seven witnesses are appended by rows().
        # Keep the original release's exact 15-item audit checks separate,
        # while also checking the complete generated reader collection.
        from alcorpus_supplement_index import rows as supplement_rows
        supplementary = list(supplement_rows())
        self.assertEqual(len(supplementary), 7)
        self.assertEqual(reader[len(items):], supplementary)
        self.assertEqual(len(reader), 22)
        self.assertEqual(len({r[0] for r in reader}), 22)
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
