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
