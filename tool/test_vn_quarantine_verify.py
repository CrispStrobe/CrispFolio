import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import verify_vn_quarantine as v


class QuarantineVerificationTests(unittest.TestCase):
    def setUp(self):
        self.prior, self.held = v.INVENTORIES
        exposure = json.loads(v.EXPOSURE.read_bytes())
        self.targets = {r['id']: r for r in exposure['records']}
        self.audit = exposure['quarantine']['audit']

    def test_receipt_is_bound_to_parent_and_both_paths(self):
        path, data = v.receipt(self.prior)
        self.assertEqual(self.audit, path)
        self.assertEqual(set(json.loads(data)['removed_paths']), {v.path_for(i) for i in self.targets})
        self.assertNotEqual(path, v.receipt(self.held)[0])
        with self.assertRaisesRegex(ValueError, 'history'):
            v.verify(lambda rev, path: b'[]')

    @patch('verify_vn_quarantine.urllib.request.urlopen')
    def test_offline_never_falls_back_and_held_content_is_never_requested(self, network):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            with self.assertRaises(FileNotFoundError):
                v.verify(v.reader(root, False))
            for path in [v.path_for(i) for i in self.targets] + ['../secret', 'README.md']:
                with self.assertRaises(ValueError):
                    v.reader(root, True)(self.prior, path)
            with self.assertRaises(ValueError):
                v.reader(root, True)('main', 'manifest.jsonl')
        network.assert_not_called()

    def test_incomplete_listing_or_wrong_revision_is_rejected(self):
        data = json.dumps({'sha': self.prior, 'id': v.REPO, 'siblings': []})
        for rev in v.INVENTORIES:
            with self.assertRaises(ValueError):
                v.inventory(data, rev)

    def test_git_and_lfs_checks(self):
        data = b'abc'
        for info in [(hashlib.sha1(b'blob 3\0abc').hexdigest(), 3, None),
                     ('oid', 3, hashlib.sha256(data).hexdigest())]:
            v.check_blob(data, info)
            for changed in [b'abd', b'ab']:
                with self.assertRaises(ValueError):
                    v.check_blob(changed, info)

    def test_repository_diff_excludes_other_editions(self):
        held = {r['path']: (r['git_oid'], r['bytes'], None) for r in self.targets.values()}
        old = {**held, 'other': 'ok', **dict.fromkeys(v.TABLES.values(), 'before')}
        new = {self.audit: 'audit', 'other': 'ok', **dict.fromkeys(v.TABLES.values(), 'after')}
        v.check_files(old, new, self.targets, self.audit)
        for bad in [{**new, 'other': 'different'}, {**new, 'extra': 'new'}, {**new, **held},
                    {k: value for k, value in new.items() if k != 'other'}]:
            with self.assertRaises(ValueError):
                v.check_files(old, bad, self.targets, self.audit)

    def test_only_exact_ids_removed_and_survivors_byte_identical(self):
        other = b'{"id":"other/work/source/tei"}\n'
        for table in v.TABLES:
            rows = []
            for ident, sha in v.HOLDS.values():
                variant = dict(id=ident, sha256=sha, path=v.path_for(ident),
                               bytes=self.targets[ident]['bytes'])
                rows.append({'sources': dict(id=ident.rsplit('/', 1)[0]), 'variants': variant,
                             'manifest': dict(id=ident, variant=variant)}[table])
            original = b''.join(json.dumps(r).encode()+b'\n' for r in rows) + other
            self.assertEqual(v.check_rows(table, original, other, self.targets), [3, 1])
            for before, after in [(original, other+b' '), (original, original),
                                  (original+other, other), (other, other)]:
                with self.assertRaises(ValueError):
                    v.check_rows(table, before, after, self.targets)
            if table != 'sources':
                bad = original.replace(sha.encode(), b'0'*64)
                with self.assertRaisesRegex(ValueError, 'variant mismatch'):
                    v.check_rows(table, bad, other, self.targets)
                extra = json.dumps({'id': ident.rsplit('/', 1)[0]+'/sibling'}).encode()+b'\n'
                with self.assertRaisesRegex(ValueError, 'surviving variant'):
                    v.check_rows(table, original + extra, other + extra, self.targets)


if __name__ == '__main__':
    unittest.main()
