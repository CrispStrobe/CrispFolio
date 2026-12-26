import copy
import json
import unittest

import mirror_hq_hebrew as m


class HighQualityHebrewEtextTests(unittest.TestCase):
    def setUp(self):
        self.rows=json.loads(m.REGISTRY.read_text())["works"]

    def test_pins_and_languages(self):
        self.assertEqual(len(self.rows),14)
        self.assertEqual(len({r["path"] for r in self.rows}),14)
        self.assertEqual(sum(r["language"]=="arc" for r in self.rows),2)
        for row in self.rows:
            self.assertRegex(row["sha256"],r"^[0-9a-f]{64}$")
            self.assertIn(row["source"]["license"],m.LICENSES)
            self.assertTrue(row["source"]["rights"]["pass"])
            m.records(row)

    def test_complex_sections_and_points(self):
        self.assertEqual(m.stats({"text":{"Introduction":["מִלָּה","דבר"],"Book":[["שֵׁם"]]}}),
                         {"hebrew_script_words":3,"marked_words":2})

    def test_wrong_live_licence_rejected(self):
        row=copy.deepcopy(self.rows[0])
        raw=json.dumps({"title":row["title"],"versionTitle":row["source"]["versionTitle"],
                        "language":"he","license":row["source"]["license"],"text":["מִלָּה"]}).encode()
        row.update(sha256=m.sha(raw),bytes=len(raw),pointing={"hebrew_script_words":1,"marked_words":1})
        good=[{"versionTitle":row["source"]["versionTitle"],"language":"he","license":row["source"]["license"]}]
        m.checked(row,raw,good)
        with self.assertRaises(ValueError):
            m.checked(row,raw,[{**good[0],"license":"CC-BY-NC-4.0"}])

    def test_append_and_conflicts(self):
        tables={t:{} for t in m.TABLES}
        manifest={"existing":{"id":"existing"}}
        m.merge(tables,manifest,self.rows)
        self.assertEqual(len(manifest),15)
        before=copy.deepcopy((tables,manifest))
        m.merge(tables,manifest,self.rows)
        self.assertEqual((tables,manifest),before)
        row=copy.deepcopy(self.rows[0]);row["sha256"]="0"*64
        with self.assertRaises(ValueError):
            m.merge(tables,manifest,[row])


if __name__=="__main__":unittest.main()
