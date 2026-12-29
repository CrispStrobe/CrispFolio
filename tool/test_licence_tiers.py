import json
import unittest
from licence_tiers import tier, tier_index
from mirror_arabic_vocalized import edition, merge, TABLES
from mirror_tashkeela import lines, automatic_notice

class TierTests(unittest.TestCase):
    def test_allowed_and_blocked(self):
        for licence in ("CC0-1.0", "CC-BY-4.0", "MIT", "MPL-2.0"):
            self.assertEqual(tier(licence), "A")
        for licence in ("GPL-2.0-only", "CC-BY-SA-4.0", "CC-BY-NC-SA-4.0", "LicenseRef-CC-BY-NC-SA-3.0-US"):
            self.assertEqual(tier(licence), "B")
        for licence in ("CC-BY-ND-4.0", "CC-BY-NC-ND-4.0", "research-only", "unknown", "CC-BY-NC-SA-3.0-US", None):
            self.assertEqual(tier(licence), "excluded")

    def test_b_requires_optin_and_is_not_store_eligible(self):
        meta = dict(author_id="author", author="Author", work_id="work", title="Work")
        args = (meta, "tashkeela", "ar", [("1", "قَالَ")], "url", "credit", "GPL-2.0-only", "note")
        with self.assertRaises(ValueError):
            edition(*args)
        _, record = edition(*args, tier_b=True)
        tables = {t: {} for t in TABLES}
        manifest = {}
        merge(tables, manifest, [record])
        row = json.loads(tier_index(manifest))
        self.assertEqual(row["licence_tier"], "B")
        self.assertFalse(row["store_eligible"])
        self.assertFalse(row["commercial_training_candidate"])

    def test_automatic_vocalization_notice(self):
        self.assertTrue(automatic_notice("الكِتَاب مَشْكُول ومُرَقَّم آلياً".encode()))
        self.assertTrue(automatic_notice("تم تشكيل الكتاب حاسوبيا".encode()))
        self.assertFalse(automatic_notice("تم إعداد هذا الملف آليا بواسطة المكتبة الشاملة. الكتاب مشكول وترقيمه موافق للمطبوع".encode()))

    def test_segments_preserve_marks(self):
        self.assertEqual(list(lines("قَالَ  فِي\n\nالْبَيْتِ".encode())),
                         [("1.1", "قَالَ فِي"), ("3.1", "الْبَيْتِ")])
