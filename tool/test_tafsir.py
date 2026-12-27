import unittest
from mirror_tafsir import KEYS, center_rows, openiti_rows, measure


def sample(body):
    return ('######OpenITI#\n#META#Header#End#\n'+body).encode()


class TafsirTests(unittest.TestCase):
    def test_group_and_gap(self):
        rows, audit = openiti_rows(sample('### | [1 - سورة الفاتحة]\n### || [1.2-3] ms0004\n# بسم\n~~الله\n### || [1.5]\n# نعم'), True)
        self.assertEqual(rows, [('1.2-3', 'بسم الله'), ('1.5', 'نعم')])
        self.assertFalse(audit['omitted_headings'])
        result = measure(rows, True, set())
        self.assertEqual(result['verses'], 3)
        self.assertIn('1.4', result['missing'])

    def test_bad_heading_does_not_bleed(self):
        rows, audit = openiti_rows(sample('### || [2.1]\n# قراءة\n### || [1.9]\n# حذف'), True)
        self.assertEqual(rows, [('2.1', 'قراءة')])
        self.assertEqual(audit['omitted_headings'], ['[1.9]'])

    def test_duplicate_and_quote(self):
        known = set()
        rows = [('2.1','{كَلِمَةٌ} قَالَ ¬شرح¥'),('2.2','قال')]
        result = measure(rows, True, known)
        self.assertEqual(result['unique_prose_words'], 1)
        self.assertEqual(result['marked_prose_words'], 1)
        self.assertEqual(result['repeat_blocks'], 1)
        self.assertEqual(measure(rows, True, known)['shared_blocks'], 1)

    def test_center(self):
        entries = [(s,a,'قال<br>نعم') for s,a in KEYS]
        self.assertEqual(center_rows(entries)[-1], ('114.6','قال نعم'))
        with self.assertRaises(ValueError):
            center_rows(entries[:-1]+entries[:1])

    def test_unaligned(self):
        self.assertEqual(openiti_rows(sample('# أول\n# ثان'),False)[0], [('1','أول'),('2','ثان')])
        with self.assertRaises(ValueError):
            openiti_rows(b'bad',False)

    def test_supplement(self):
        import sqlite3
        from mirror_tafsir import supplement
        db = sqlite3.connect(':memory:')
        db.executescript("""
        create table ayah_content_tajweed(surahNo,ayahNo,tajweed);
        insert into ayah_content_tajweed values(1,1,'حرف<br>مد'),(1,2,null),(1,3,'-');
        create table word_content_rasm(id,surahNo,ayahNo,word,rasm);
        insert into word_content_rasm values(1,1,1,'بسم','-'),(2,1,1,'الله','رسم');
        create table mokhtasar_fawaed(page,content);
        create table surah_content(surahNo,info);
        """)
        db.executemany("insert into surah_content values(?,'شرح')", [(i,) for i in range(1,115)])
        db.executemany("insert into mokhtasar_fawaed values(?,'قول')", [(i,) for i in range(1,605)])
        db.execute("insert into mokhtasar_fawaed values(1,'آخر')")
        results = {}
        def save(meta,rows,*rest):
            results[meta[2]] = rows
        supplement(db,save)
        db.close()
        self.assertEqual(results['rasm'], [('1.1','2. الله — رسم')])
        self.assertEqual(results['tajwid'], [('1.1','حرف مد')])
        self.assertEqual(results['fawaid'][0], ('1','قول • آخر'))

    def test_snapshot_respects_opt_out(self):
        from licence_tiers import tier_index
        import json
        entry = {'variant':{'licence':'CC-BY-4.0','commercial_training_candidate':False}}
        info = json.loads(tier_index({'a':entry}))
        self.assertTrue(info['store_eligible'])
        self.assertFalse(info['commercial_training_candidate'])
