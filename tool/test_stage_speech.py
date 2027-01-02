"""Small, offline release checks for the native speech helper."""
import io
import json
from pathlib import Path
import tarfile
import tempfile
import unittest
from unittest.mock import patch

import stage_speech as speech


class SpeechPackagingTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.work = Path(temporary.name)
        self.bundle = self.work / 'direct app'
        self.bundle.mkdir()

    @staticmethod
    def archive(url, destination, digest):
        if url.startswith('https://raw.githubusercontent.com/CrispStrobe/CrispASR/'):
            destination.write_text(destination.name)
            return
        if url == speech.C2PA_LICENSE:
            destination.write_text('MIT', encoding='utf-8')
            return
        prefix = destination.name.split('.tar.gz')[0]
        with tarfile.open(destination, 'w:gz') as archive:
            for name in ('crispasr', 'libc2pa_c.dylib', 'libc2pa_c.so', 'libopenblas.so.0',
                         'libgomp.so.1', 'crispasr-quantize', *speech.NOTICES):
                data = name.encode()
                member = tarfile.TarInfo(f'{prefix}/{name}')
                member.size = len(data)
                archive.addfile(member, io.BytesIO(data))

    def test_digest_failure_precedes_extraction(self):
        with patch.object(speech.subprocess, 'run') as download:
            download.side_effect = lambda argv, check: argv[-2].write_bytes(b'wrong')
            with self.assertRaisesRegex(ValueError, 'SHA-256'):
                speech.stage_linux(self.bundle, self.work)
        self.assertEqual(list(self.bundle.iterdir()), [])

    def test_reject_links_in_archive(self):
        def download(url, destination, digest):
            with tarfile.open(destination, 'w:gz') as archive:
                item = tarfile.TarInfo('crispasr-linux-x86_64/crispasr')
                item.type = tarfile.SYMTYPE
                item.linkname = '../other'
                archive.addfile(item)
        with patch.object(speech, 'fetch', download):
            with self.assertRaisesRegex(ValueError, 'Invalid release member'):
                speech.stage_linux(self.bundle, self.work)

    @patch.object(speech.subprocess, 'run')
    def test_linux_closure_and_response_file(self, compile):
        def compiler(argv,check):
            self.assertIn('-std=c++17',argv)
            self.assertEqual(argv[-1].name,'crispasr-grc')
            argv[-1].write_bytes(b'executable')
        compile.side_effect = compiler
        def probe(argv, timeout):
            self.assertEqual(argv[0].name, 'crispasr')
            self.assertEqual(argv[1], f'@{self.work}/speech.rsp')
            self.assertEqual((self.work / 'speech.rsp').read_text(), '--list-backends-json\n')
            return json.dumps({'backends': [{'name': name} for name in
                                             ('qwen3-tts', 'moss-tts', 'chatterbox')]})
        with patch.object(speech, 'fetch', self.archive), \
                patch.object(speech.subprocess, 'check_output', probe):
            speech.stage_linux(self.bundle, self.work)
        folder = self.bundle / 'crispasr-tools'
        self.assertEqual({p.name for p in folder.iterdir()}, {
            'crispasr', 'libopenblas.so.0', 'libc2pa_c.so', 'c2pa.LICENSE', 'crispasr-grc', 'mms-grc.LICENSE', *speech.NOTICES})
        self.assertTrue((folder / 'crispasr').stat().st_mode & 0o111)

    def test_no_partial_install_without_all_backends(self):
        with patch.object(speech, 'fetch', self.archive), \
                patch.object(speech.subprocess, 'check_output', return_value=b'{"backends":[]}'):
            with self.assertRaisesRegex(ValueError, 'Missing speech backends'):
                speech.stage_linux(self.bundle, self.work)
        self.assertEqual(list(self.bundle.iterdir()), [])

    def test_universal_helper_and_sandbox(self):
        (self.bundle / 'Contents/Resources').mkdir(parents=True)
        commands = []

        def run(argv, check):
            commands.append(argv)
            if argv[0] == 'c++':
                self.assertIn('arm64',argv)
                self.assertIn('x86_64',argv)
                argv[-1].write_bytes(b'universal')
            if argv[:2] == ['lipo', '-create']:
                self.assertEqual({p.parent.name for p in argv[2:4]},
                                 {'macos-arm64', 'macos-x86_64'})
                argv[-1].write_bytes(b'universal')

        with patch.object(speech, 'fetch', self.archive), \
                patch.object(speech.subprocess, 'run', run), \
                patch.object(speech, 'check_helper') as smoke:
            speech.stage_mac(self.bundle, self.work)
        helper = self.bundle / 'Contents/Helpers/crispasr'
        smoke.assert_called_once_with(helper, self.work)
        for binary in (helper, helper.parent / 'libc2pa_c.dylib'):
            self.assertIn(['lipo', binary, '-verify_arch', 'arm64', 'x86_64'], commands)
        signed = [(argv[-1], argv[-2].name) for argv in commands if '--entitlements' in argv]
        self.assertEqual(signed, [(helper, 'CrispNLP.entitlements'),
                                  (helper.parent / 'crispasr-grc', 'CrispNLP.entitlements'),
                                  (self.bundle, 'Release.entitlements')])
        self.assertEqual({p.name for p in (self.bundle / 'Contents/Resources/CrispASR').iterdir()},
                         {*speech.NOTICES, 'c2pa.LICENSE', 'mms-grc.LICENSE'})


if __name__ == '__main__':
    unittest.main()
