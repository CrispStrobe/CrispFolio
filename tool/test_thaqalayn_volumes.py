import unittest

from thaqalayn_volumes import INVENTORY, TOTALS, extract

PATH = '/chapter/42/1/1'
LINK = '<a href="/hadith/42/1/1/1"><h2>Hadith #1</h2></a>'
BODY = '<div lang="ar" class="nassim hadith-body-ar"><div>قَالَ <b>زَيْدٌ</b></div></div>'


class VolumeTests(unittest.TestCase):
    def test_inventory(self):
        for book, total in TOTALS.items():
            inventory = INVENTORY[book]
            self.assertEqual(total, sum(n for n, _ in inventory.values()))
            self.assertTrue(all(path.startswith('/chapter/' + book + '/') for path in inventory))

    def test_exclude_cross_references_and_grades(self):
        text = LINK + '<a href="/hadith/9/2/11/3"><bdi>Other source</bdi></a>' + BODY
        text += '<div lang="en">Translation</div><div>صحيح</div>'
        rows = extract(text, PATH, [1, 0])
        self.assertEqual(rows[0]['arabic'], 'قَالَ زَيْدٌ')
        self.assertEqual(rows[0]['reference'], '/hadith/42/1/1/1')

    def test_exclude_commentary(self):
        text = LINK + BODY + LINK.replace('hadith', 'commentary') + BODY
        self.assertEqual(len(extract(text, PATH, [1, 1])), 1)

    def test_reject_incomplete_or_ambiguous_reports(self):
        for text in [LINK, LINK + BODY + BODY, LINK + BODY + LINK, LINK + BODY[:-6],
                     LINK.replace('/42/', '/43/') + BODY, BODY]:
            with self.subTest(text=text), self.assertRaises(ValueError):
                extract(text, PATH, [1, 0])

    def test_explicit_breaks_do_not_join_words(self):
        for br in ['<br/>', '<span data-markdown-break=""></span>']:
            text = LINK + BODY.replace(' <b>', br + '<b>')
            self.assertEqual(extract(text, PATH, [1, 0])[0]['arabic'], 'قَالَ\nزَيْدٌ')

    def test_early_inventory(self):
        import json
        from pathlib import Path
        from thaqalayn_volumes import EARLY

        registry = json.loads(Path(__file__).with_name('thaqalayn_early.json').read_text())
        self.assertEqual(list(registry['inventory']), list(EARLY))
        self.assertEqual(set(registry['sha256']), set(EARLY))
        for book, (start, size) in zip(EARLY, [(0, 1), (1, 22), (1, 35), (1, 31), (1, 39)]):
            chapters = registry['inventory'][book]
            prefix = book.replace('.', '/')
            if book == '11':
                expected = ['/chapter/11/1/1'] + [f'/chapter/11/2/{n}' for n in range(1, 31)]
            else:
                if book == '12':
                    prefix += '/1'
                expected = [f'/chapter/{prefix}/{n}' for n in range(start, start + size)]
            self.assertEqual(list(chapters), expected)
            self.assertEqual(sum(n for n, _ in chapters.values()), EARLY[book][0])
            self.assertRegex(registry['sha256'][book], r'^[0-9a-f]{64}$')

    def test_early_reader_metadata(self):
        from thaqalayn_volumes import build

        rows = [dict(reference=f'/hadith/1/1/0/{i}', arabic='قَالَ') for i in range(1, 37)]
        with self.assertRaises(ValueError):
            build('1.1', rows[:-1])
        record, payload, extra = build('1.1', rows)
        v = record['variants']
        self.assertEqual(v['source_url'], 'https://thaqalayn.com/book/1')
        self.assertEqual(v['licence'], 'CC-BY-4.0')
        self.assertIn('Muhammad Sarwar', v['credit'])
        self.assertIn(b'"1.1.0.36"', payload[v['path']])
        self.assertEqual(len(extra), 2)

    def test_devotional_inventory(self):
        import json
        from pathlib import Path
        from thaqalayn_volumes import DEVOTIONAL

        registry = json.loads(Path(__file__).with_name('thaqalayn_devotional.json').read_text())
        self.assertEqual(set(registry['sha256']), set(DEVOTIONAL))
        self.assertEqual(set(registry['inventory']), set(DEVOTIONAL))
        for key, size in {'24': 108, '2.2': 60, '2.3': 14, '2.4': 30}.items():
            prefix = '24/2' if key == '24' else key.replace('.', '/')
            chapters = registry['inventory'][key]
            expected = ['/chapter/24/1/1'] if key == '24' else []
            expected.extend(f'/chapter/{prefix}/{n}' for n in range(1, size + 1))
            self.assertEqual(list(chapters), expected)
            self.assertEqual(sum(n for n, _ in chapters.values()), DEVOTIONAL[key][0])
            self.assertRegex(registry['sha256'][key], r'^[0-9a-f]{64}$')

    def test_law_inventory(self):
        import json
        from pathlib import Path
        from thaqalayn_volumes import LAW

        registry = json.loads(Path(__file__).with_name('thaqalayn_law.json').read_text())
        self.assertEqual(set(registry['sha256']), set(LAW))
        self.assertEqual(set(registry['inventory']), set(LAW))
        for part, size in {1: 39, 2: 66, 5: 23, 6: 19, 7: 18}.items():
            key = f'7.{part}'
            chapters = registry['inventory'][key]
            self.assertEqual(list(chapters), [f'/chapter/7/{part}/{i}' for i in range(1, size + 1)])
            self.assertEqual(sum(n for n, _ in chapters.values()), LAW[key][0])
            self.assertRegex(registry['sha256'][key], r'^[0-9a-f]{64}$')

    def test_only_documented_empty_arabic_is_archived(self):
        path = '/chapter/7/2/20'
        body = '<div lang="ar" class="hadith-body-ar"></div>'
        links = [f'<a href="/hadith/7/2/20/{i}"><h2>Report</h2></a>' for i in range(1, 11)]
        html = ''.join(link + BODY for link in links[:-1]) + links[-1] + body
        self.assertEqual(extract(html, path, [10, 0])[-1]['arabic'], '')
        with self.assertRaises(ValueError):
            extract(html.replace(BODY, body, 1), path, [10, 0])
        with self.assertRaises(ValueError):
            extract(html[:-len(body)], path, [10, 0])
