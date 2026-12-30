import os
from pathlib import Path
import unittest
from hallberg_bulk import checked_rights, source_stats
from scta_research_expansion import records, SPECS
from publish_hallberg_scta import git_blob, expected

PD='جميع حقوق النشر الخاصة بتصميم هذا الكتاب وتصميم الغلاف مرخصة بموجب رخصة المشاع الإبداعي: نسب المصنف، الإصدار ٤٫٠. جميع حقوق النشر الخاصة بنص العمل الأصلي خاضعة للملكية العامة.'
TRANS='جميع حقوق النشر الخاصة بتصميم هذا الكتاب، وتصميم الغلاف، والترجمة العربية لنص هذا الكتاب مرخصة بموجب رخصة المشاع الإبداعي: نسب المصنف، الإصدار ٤٫٠. جميع حقوق النشر الخاصة بنص العمل الأصلي خاضعة للملكية العامة.'
def html(rights,role=''):
    return ('<section class="title fp">'+role+'</section><div class="copyright"><p>'+rights+'</p></div>'+'أَ'*25000).encode()
class AuditTest(unittest.TestCase):
    def test_rights_and_utf8_boundary(self):
        self.assertIn('للملكية العامة',checked_rights(html(PD),False)[0])
        with self.assertRaises(ValueError):checked_rights(html(PD),True)
        with self.assertRaises(ValueError):checked_rights(html(TRANS),True)
        g,contributors=checked_rights(html(TRANS,'<p>ترجمة<br/>مُحَمَّد</p>'),True)
        self.assertEqual(contributors,[{'role':'ترجمة','name':'مُحَمَّد'}])
        with self.assertRaises(ValueError):checked_rights(html(PD)+b'<div class="copyright"></div>',False)
    def test_marks(self):
        s=source_stats('عَرَبِيّ عَرَبِيٌّ عربي')
        self.assertEqual((s['arabic_words'],s['marked_words'],s['vowel_or_sukun_words']), (3,2,2))
    def test_git_hash(self):
        self.assertEqual(git_blob(b''),'e69de29bb2d1d6434b8b29ae775ad8c2e48c5391')
        self.assertEqual(expected(b'x')['bytes'],1)
    def test_scta_pins(self):
        self.assertEqual(len(SPECS),7)
        with self.assertRaises(ValueError):list(records('P8h6b5',b'<TEI/>'))
        if os.getenv('SCTA_EXPANSION_CACHE'):
            result=[]
            for key in SPECS:
                result.extend(records(key,(Path(os.environ['SCTA_EXPANSION_CACHE'])/(key+'.xml')).read_bytes()))
            self.assertEqual(len(result),9)
            self.assertEqual({r['variants']['language'] for r,_,_ in result},{'la','de','en'})
            self.assertEqual(sum(r['variants']['components'] for r,_,_ in result),141)
            self.assertTrue(all(r['variants']['tier']=='B' for r,_,_ in result))
if __name__=='__main__':unittest.main()
