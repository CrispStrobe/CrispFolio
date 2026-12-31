import json
import unittest

import wikisource_manuscripts as wm
import wikisource_tei as wt

MANIFEST = wm.MANIFEST


class ManuscriptPipeline(unittest.TestCase):
    def test_manuscript_templates_and_chapter_markers(self):
        wt.LOCAL = wm.manuscript_template
        try:
            self.assertEqual(wt.plain("po{{e|r}} amo{{e|r}} {{corr|e|é}}"), "pour amour é")
            blocks = wt.blocks("{{T2|{{rouge|Comment l'ame ... xvije. chappitre.}}|139|align=left}}\n\nText.")
            self.assertEqual(blocks[0][0], "h4")
            self.assertTrue(blocks[0][1].startswith("@@CHAPTER|139|Comment l'ame"))
        finally:
            wt.LOCAL = None

    def test_unproofread_content_fails_but_blank_pages_are_allowed(self):
        pages = {
            1: '<noinclude><pagequality level="0" /></noinclude>',
            2: '<noinclude><pagequality level="4" /></noinclude><poem>Text</poem>',
        }
        result = wm.check_pages(pages, 3)
        self.assertEqual(result["blank"], [1])
        with self.assertRaises(RuntimeError):
            wm.check_pages({2: '<noinclude><pagequality level="2" /></noinclude>Text'}, 3)

    def test_manifest_has_the_three_manuscripts(self):
        manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
        ids = {w["id"] for w in manifest["works"]}
        expected = {
            "wikisource-fr.porete-mirouer-des-simples-ames": "chapters",
            "wikisource-fr.la-coche-manuscrit-1542": "verses",
            "wikisource-fr.livre-des-esperitz": "pages",
            "wikisource-fr.chanson-de-roland-oxford": "verses",
            "wikisource-fr.grivoise-du-temps-charoloise": "pages",
            "wikisource-fr.villard-de-honnecourt-planches": "list",
            "wikisource-fr.vitae-sanctorum-ms149": "pages",
            "wikisource-fr.langaige-du-bresil": "pages",
            "wikisource-de.alter-heidelberger-liederhandschrift": "pages",
            "wikisource-de.codex-manesse-auswahl": "wikipages",
            "wikisource-de.codex-manesse-aufgeloeste-lettern": "wikipages",
        }
        self.assertEqual(ids, set(expected))
        by_id = {w["id"]: w for w in manifest["works"]}
        self.assertEqual(by_id["wikisource-fr.porete-mirouer-des-simples-ames"]["sha256"],
                         "8ce862f042b387cc2477924efbcef5aa89241c1ec2d1f385023aabd7b29be0cf")
        for wid, kind in expected.items():
            self.assertEqual(by_id[wid]["structure"]["kind"], kind, wid)


if __name__ == "__main__":
    unittest.main()
