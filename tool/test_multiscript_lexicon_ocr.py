import unittest

from PIL import Image, ImageDraw

from tool.multiscript_lexicon_ocr import (
    DEFAULT_PILOT_TARGETS,
    count_scripts,
    find_column_boxes,
    iiif_page_url,
    trim_dark_borders,
)


class MultiscriptLexiconOcrTest(unittest.TestCase):
    def test_count_scripts_distinguishes_five_scripts(self) -> None:
        counts = count_scripts("creavit كتاب ܐܘܽܪܚܳܐ בָּרָא ἐποίησεν")
        self.assertEqual(counts["latin"], 7)
        self.assertEqual(counts["arabic"], 4)
        self.assertGreaterEqual(counts["syriac"], 5)
        self.assertGreaterEqual(counts["hebrew"], 3)
        self.assertEqual(counts["greek"], 8)

    def test_trim_dark_borders_strips_scanner_margins_only(self) -> None:
        bordered = Image.new("L", (1000, 1200), color=240)
        draw = ImageDraw.Draw(bordered)
        draw.rectangle((0, 0, 89, 1200), fill=30)
        draw.rectangle((920, 0, 1000, 1200), fill=30)
        trimmed = trim_dark_borders(bordered)
        self.assertLess(trimmed.size[0], 850)
        self.assertGreater(trimmed.size[0], 750)

        clean = Image.new("L", (1000, 1200), color=240)
        self.assertEqual(trim_dark_borders(clean).size, (1000, 1200))

    def test_find_column_boxes_locates_two_and_three_column_gutters(self) -> None:
        # Synthetic 2-column page with clear white gutter around x=305 (off-center from 300).
        img2 = Image.new("L", (600, 800), color=255)
        draw2 = ImageDraw.Draw(img2)
        draw2.rectangle((30, 80, 290, 720), fill=40)
        draw2.rectangle((320, 80, 570, 720), fill=40)
        boxes2 = find_column_boxes(img2, columns=2)
        self.assertEqual(len(boxes2), 2)
        gutter = boxes2[0][2]
        self.assertGreaterEqual(gutter, 291)
        self.assertLessEqual(gutter, 319)
        self.assertEqual(boxes2[1][0], gutter)
        self.assertEqual(boxes2[1][2], 600)

        # Synthetic 3-column page (like Castell's Heptaglotton).
        img3 = Image.new("L", (900, 800), color=255)
        draw3 = ImageDraw.Draw(img3)
        draw3.rectangle((20, 80, 285, 720), fill=40)
        draw3.rectangle((315, 80, 585, 720), fill=40)
        draw3.rectangle((615, 80, 880, 720), fill=40)
        boxes3 = find_column_boxes(img3, columns=3)
        self.assertEqual(len(boxes3), 3)
        self.assertTrue(286 <= boxes3[0][2] <= 314)
        self.assertTrue(586 <= boxes3[1][2] <= 614)

    def test_default_pilot_targets_enforce_tier_a_and_tier_b_rules(self) -> None:
        self.assertEqual(len(DEFAULT_PILOT_TARGETS), 17)
        for target in DEFAULT_PILOT_TARGETS:
            self.assertNotIn("ND", target.licence.upper())
            if target.tier == "A":
                self.assertNotIn("NOC-NC", target.licence.upper())
            else:
                self.assertEqual(target.tier, "B")
                self.assertIn("NOC-NC", target.licence.upper())
                self.assertIn("digitized by Google", target.attribution_note)
            self.assertTrue(
                iiif_page_url(target.item_id, target.leaf).startswith("https://iiif.archive.org/iiif/")
            )


if __name__ == "__main__":
    unittest.main()
