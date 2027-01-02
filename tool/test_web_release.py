import json
from pathlib import Path
import tempfile
import unittest

from web_release import REQUIRED, SPEECH_RUNTIME, check, check_bundle_sizes, make


class WebReleaseTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.site = Path(folder.name)
        for name in REQUIRED | SPEECH_RUNTIME | {'main.dart.js_1.part.js'}:
            (self.site / name).parent.mkdir(parents=True, exist_ok=True)
            (self.site / name).write_bytes(b'asset')
        (self.site / 'version.json').write_text('{"commit":"abcd","datasetRevision":"dataset"}')
        (self.site / 'dataset-index/summary.json').write_text('{"revision":"dataset","readerCommit":"abcd"}')
        self.rows = [
            dict(id=name, tasks=['wordAlignment'], source='source', licence='MIT')
            for name in ('statistical', 'links', 'links-awesome', 'links-ugarit')
        ]
        self.inventory = self.site / 'model-inventory.json'
        self.inventory.write_text(json.dumps(dict(models=self.rows)))
        make(self.site)

    def verify(self, revision='abcd'):
        check(lambda name: (self.site / name).read_bytes(), revision)

    def test_asset_and_revision_mismatch(self):
        self.verify()
        with self.assertRaisesRegex(ValueError, 'revision'):
            self.verify('stale')
        for name in (*SPEECH_RUNTIME, 'readings/update/recover.mjs', 'assets/ui-de.json', 'assets/ui-fr.json', 'crisp_nlp_worker.mjs', 'crispnlp/crispnlp.wasm', 'worker.wasm', 'main.dart.js_1.part.js', 'model-inventory.json', 'assets/reader-index.tsv.gz', 'dataset-index/catalog.json'):
            path = self.site / name
            saved = path.read_bytes()
            path.write_bytes(b'other')
            with self.assertRaisesRegex(ValueError, 'asset'):
                self.verify()
            path.write_bytes(saved)

    def test_duplicate_or_missing_aligner(self):
        for rows in (self.rows[:-1], self.rows + self.rows):
            self.inventory.write_text(json.dumps(dict(models=rows)))
            with self.assertRaises(ValueError):
                make(self.site)

    def test_bundle_size_budget(self):
        info = check_bundle_sizes(self.site, max_js_bytes=1024, max_wasm_bytes=1024)
        self.assertEqual(info['main.dart.js'], 5)
        self.assertEqual(info['main.dart.wasm'], 5)
        self.assertEqual(info['js_parts'], 1)
        with self.assertRaisesRegex(ValueError, 'main.dart.js'):
            check_bundle_sizes(self.site, max_js_bytes=4, max_wasm_bytes=1024)
        with self.assertRaisesRegex(ValueError, 'main.dart.wasm'):
            check_bundle_sizes(self.site, max_js_bytes=1024, max_wasm_bytes=4)
