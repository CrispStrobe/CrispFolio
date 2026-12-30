import unittest
from convert_dataset_wikitext import clean_wikitext

class WikisourceReadingTest(unittest.TestCase):
    def test_exact_navigation_text_and_labels(self):
        content='العقل والعلم والحكمة '*100
        src='{{ترويسة\n|مؤلف=فلان\n}}\n{{بسملة}}\n==مقدمة==\n'+content+" '''كلام''' [[علي|علي بن الجهم]] [https://example.org كتاب] [[تصنيف:فلسفة]]"
        text,templates=clean_wikitext(src)
        self.assertIn(content.strip(),text)
        self.assertIn('علي بن الجهم كتاب',text)
        self.assertIn('بسم الله الرحمن الرحيم',text)
        self.assertNotIn('تصنيف',text)
        self.assertEqual(templates,['ترويسة','بسملة'])
    def test_unknown_template_holds(self):
        with self.assertRaises(ValueError):clean_wikitext('{{unknown|body}}'+'علم '*200)

if __name__=='__main__':unittest.main()
