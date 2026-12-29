from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))

import spiritual_texts as s
from verify_spiritual_texts import verify_release
from mirror_dcgas_arabic import merge, jsonl


class TestSpiritualTexts(unittest.TestCase):
    def test_release(self):
        raw, works = s.registry()
        self.assertEqual(len(works),10)
        self.assertEqual(len(set(w['sha256'] for w in works)),10)
        self.assertEqual({w['language'] for w in works},{'la','en','fr'})
        for r in works:
            self.assertTrue(s.record(r)['variants']['path'].endswith('.txt'))
            with self.assertRaises(ValueError):
                s.verify(r,b'changed')

    def test_missing_and_corrupt(self):
        raw, works = s.registry()
        tables = {k:{} for k in ['authors','works','sources','variants']}
        manifest = {}
        merge(tables,manifest,list(map(s.record,works)))
        files = {'catalog/'+k+'.jsonl':jsonl(t) for k,t in tables.items()}
        files['manifest.jsonl'] = jsonl(manifest)
        files[f'audit/{s.PREFIX}-{s.sha(raw)}.json'] = raw
        for r in works:
            files[s.record(r)['variants']['path']] = b'changed'
        with self.assertRaisesRegex(ValueError,'Changed edition'):
            verify_release(files.__getitem__)
        with patch('verify_spiritual_texts.verify') as check:
            self.assertEqual(verify_release(files.__getitem__),s.sha(raw))
            self.assertEqual(check.call_count,len(works))
            files['manifest.jsonl'] = b''
            with self.assertRaises(KeyError):
                verify_release(files.__getitem__)

    def test_johnston_requires_a_separate_matching_pin(self):
        import json
        import tempfile
        raw, (r,) = s.registry(s.YOGA)
        self.assertEqual((r['pg'], r['language'], r['bytes']), ('2526', 'en', 200113))
        with tempfile.TemporaryDirectory() as d:
            pin = Path(d)/'pin.json'
            pin.write_text(json.dumps(dict(revision='a'*40, registry_sha256=s.sha(s.REG.read_bytes()))))
            with self.assertRaises(ValueError):
                list(s.batch_rows(s.YOGA, pin))
            pin.write_text(json.dumps(dict(revision='a'*40, registry_sha256=s.sha(raw))))
            row, = s.batch_rows(s.YOGA, pin)
            self.assertEqual(row[0], 'spiritual-texts.pg2526')
            self.assertEqual(row[6], '|'.join((s.record(r)['variants']['path'], 'a'*40, r['sha256'])))
