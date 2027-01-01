"""Offline regression checks for the reader and speech asset catalogue."""
import json
from pathlib import Path
import tempfile
import unittest

from build_crispasr_catalog import (
    DICTIONARIES, DICTS, HF, MODEL, VOICES, PIPER_REVIEWED, combine, pinned, registry, resolve,
)


class SpeechManifestTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = Path(__file__).resolve().parents[1] / 'app/assets/crispasr.json'
        cls.rows = json.loads(path.read_bytes())

    def test_published_snapshot(self):
        # These counts cover the complete pinned registry and catalogue union.
        rows = self.rows
        urls = [url for r in rows for url in (r['url'], *r.get('mirrors', []))]
        self.assertEqual(len(urls), 704)
        self.assertEqual(len(set(urls)), len(urls))
        self.assertEqual(len(rows), 686)
        self.assertEqual(len({r['sha256'] for r in rows}), len(rows))
        for url in urls:
            self.assertRegex(url, r'^https://(?:huggingface.co/.+/resolve|raw.githubusercontent.com/CrispStrobe/CrispASR)/[a-f0-9]{40}/')
        for row in rows:
            self.assertRegex(row['sha256'], r'^[0-9a-f]{64}$')
            self.assertGreater(row['bytes'], 0)
            for key in ('title', 'backend', 'kind'):
                self.assertTrue(row[key])
            self.assertIsInstance(row['license'], str)
            self.assertFalse(set(row['languages']) & {'jp', 'sp', 'kr'})
        self.assertTrue(any({'zh', 'yue'} <= set(r['languages']) for r in rows))

    def test_synthesis_languages(self):
        rows = [r for r in self.rows if r['kind'] == 'tts']
        tiny = [r for r in rows if r['backend'] == 'tiny-voca']
        self.assertEqual(len(tiny), 3)
        self.assertTrue(all(r['languages'] == ['ar', 'en'] for r in tiny))
        moss = next(r for r in rows if r['backend'] == 'moss-tts')
        self.assertTrue({'ar', 'fa', 'he'} <= set(moss['languages']))
        self.assertEqual(resolve(dict(moss, languages=[]), {})['languages'], moss['languages'])
        for row in rows:
            if '/qwen3-tts-1.7b-customvoice-GGUF/' in row['url']:
                self.assertIn('ru', row['languages'])
                self.assertNotIn('ar', row['languages'])

    def test_piper_exact_reviewed_payloads(self):
        rows = {r['url'].rsplit('/', 1)[-1]: r for r in self.rows if r['backend'] == 'piper'}
        self.assertEqual(set(rows), set(PIPER_REVIEWED))
        for filename, reviewed in PIPER_REVIEWED.items():
            for key, value in reviewed.items():
                self.assertEqual(rows[filename][key], value)
            self.assertEqual(len(rows[filename]['languages']), 1)

    def test_playback_bundle(self):
        def asset(base, path):
            row, = [r for r in self.rows if r['url'].endswith('/' + path)]
            self.assertEqual(row['url'], HF + base + path)
            self.assertEqual(row['backend'], 'kokoro')
            return row

        model = asset(MODEL, 'kokoro-82m-q8_0.gguf')
        self.assertEqual(model['sha256'], '3c8b60064b287a10abd35396a59c9981675c618db8bc91bd290db63f55eb492d')
        self.assertEqual(model['languages'], ['de', 'en', 'es', 'fr'])
        for name, (digest, _) in DICTIONARIES.items():
            row = asset(DICTS, name)
            self.assertEqual(row['sha256'], digest)
            self.assertEqual(row['languages'], model['languages'] if name == 'cmudict.dict'
                             else [name.split('_')[1][:2]])
        for language, voices in {'de': ['df_eva', 'df_victoria', 'dm_bernd', 'dm_martin'],
                                 'en': ['af_heart'], 'es': ['ef_dora'], 'fr': ['ff_siwis']}.items():
            for voice in voices:
                row = asset(VOICES, f'kokoro-voice-{voice}.gguf')
                self.assertEqual(row['kind'], 'voice')
                self.assertEqual(row['languages'], [language])

    def test_registry_companions(self):
        sample = '''
        constexpr Entry k_registry[] = {
          // {"ignored", "file", "https://example.test/no", "1"},
          {"a", "m", "https://example.test/" "model", "1", "aux", "https://example.test/aux",
           nullptr, "LIC-" "1"},
          {"b", "m", "https://example.test/model", "1"},
        };
        constexpr ExtraCompanion data[] = {
          {"voice", "https://example.test/voice"}, {nullptr, nullptr},
        };
        constexpr ExtraList k_extras[] = {{"a", data}, {"b", data}, {nullptr, nullptr}};
        '''
        self.assertEqual(list(registry(sample)), [
            ('a', 'm', 'https://example.test/model', 'LIC-1', False),
            ('a', 'aux', 'https://example.test/aux', '', True),
            ('b', 'm', 'https://example.test/model', '', False),
            ('a', 'voice', 'https://example.test/voice', '', True),
            ('b', 'voice', 'https://example.test/voice', '', True),
        ])

    def test_identical_bytes_share_download_and_preserve_backends(self):
        row = dict(url=HF+'a/b/resolve/main/x.gguf', backend='speaker', kind='voice',
                   bytes=24, sha256='a'*64, languages=['en'], license='MIT')
        other = dict(row, url=HF+'a/c/resolve/main/y.gguf', backend='alt', languages=['de'])
        repos = {(None, 'a/b', 'main'): dict(sha='b'*40, siblings=[dict(rfilename='x.gguf')]),
                 (None, 'a/c', 'main'): dict(sha='c'*40, siblings=[dict(rfilename='y.gguf')])}
        with tempfile.TemporaryDirectory() as folder:
            entry, = combine([row, other], repos, Path(folder))
        self.assertEqual(entry['aliases'], ['alt'])
        self.assertEqual(entry['languages'], ['de', 'en'])
        pinned([row, other], [entry])
        self.assertEqual([row['url'], other['url']], [entry['url'], *entry['mirrors']])

    def test_fails_on_changed_checksum(self):
        row = dict(url=HF+'a/b/resolve/main/x.gguf', backend='speaker', kind='voice',
                   bytes=24, sha256='a'*64, languages=['en'], license='')
        with self.assertRaises(ValueError):
            resolve(row, {(None, 'a/b', 'main'): dict(sha='b'*40, siblings=[
                dict(rfilename='x.gguf', lfs=dict(sha256='c'*64))])})
        self.assertEqual(resolve(dict(row, sha256=''), {})['sha256'], '')


if __name__ == '__main__':
    unittest.main()
