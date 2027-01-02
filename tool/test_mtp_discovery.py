"""Small synthetic fixtures. No network or upstream page required."""
import json
from pathlib import Path
import unittest

from mtp_discovery import Lead, Record, evaluate, parse, report

LINK = 'https://github.com/PerseusDL/canonical-greekLit/blob/master/data/tlg1234/tlg001/'
KEY = 'tlg1234.tlg001.perseus-eng1'


def item(kind='translator', person='J. Smith', link=LINK, year='1880'):
    return Lead('Writer', 'The Work', 'writer/work/'+kind, person, year, (link,))


def record(key=KEY, edition='J. Smith, 1880', language='en'):
    return Record('reader',key,language,'Writer','Work',edition)


class AuditTest(unittest.TestCase):
    def state(self, lead, *records):
        return next(evaluate([lead],records))[1]

    def test_incomplete_or_duplicate_is_fatal(self):
        row = ('<li><b><a href="../writer/work/">Work</a></b>'
               '<a href="../writer/work/smith/">Smith</a> (1880)<br><span></span></li>')
        page = ('Where each of the 1 texts<details class="fold src-au"><summary>'
                'Writer <span class="n">(1)</span></summary><ul>'+row+'</ul></details>')
        self.assertEqual(len(parse(page)),1)
        with self.assertRaises(ValueError):
            parse(page.replace('1 texts','2 texts'))
        with self.assertRaises(ValueError):
            parse(page.replace('1 texts','2 texts').replace('(1)','(2)').replace(row,row*2))

    def test_held_before_citation(self):
        self.assertEqual(self.state(item('modern',link=LINK+KEY+'.xml'),record()),'held')
        self.assertEqual(self.state(item(person='The Modern Translation Project'),record()),'held')

    def test_do_not_collapse_versions(self):
        lead = item(link=LINK+KEY+'.xml')
        self.assertEqual(self.state(lead,record()),'identifier')
        self.assertEqual(self.state(lead,record(key=KEY[:-1]+'2')),'identifier_review')
        self.assertEqual(self.state(lead,record(language='grc')),'identifier_review')

    def test_language_year_and_reviser(self):
        self.assertEqual(self.state(item('greek'),record()),'unresolved')
        self.assertEqual(self.state(item(),record()),'credit_year_candidate')
        self.assertEqual(self.state(item(year='1870'),record()),'credit_candidate')
        self.assertEqual(self.state(item(person='Smith, revised by Robinson'),record()),'other_witness')

    def test_one_outcome_per_edition(self):
        r = report([item()], [record(),record()], {}, set())
        self.assertEqual(r['outcomes'], {'credit_year_candidate':1})
        self.assertEqual(r['distinct_matched_id_language_pairs'],1)

    def test_saved_accounting(self):
        saved = json.loads(Path(__file__).with_name('mtp_discovery.json').read_text())
        self.assertEqual(sum(saved['outcomes'].values()), saved['editions'])
        self.assertEqual(sum(sum(row.values()) for row in saved['aggregate_by_section'].values()), saved['editions'])
        self.assertEqual(len(set(saved['protected_links_only'])),saved['outcomes']['held'])
        self.assertTrue(all(x.endswith('/modern/') for x in saved['protected_links_only']))
        self.assertEqual(len(saved['identifier_review']),saved['outcomes']['identifier_review'])


if __name__ == '__main__':
    unittest.main()
