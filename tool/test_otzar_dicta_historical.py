import io,unittest,zipfile
from otzar_dicta_historical import build_pair
from otzar_acquire import dicta_payload, selected_dicta_pages, safe_pages

BOOK="chidusheiharimbavabatra"
def record():
    return dict(fileName=BOOK,authorEnglish="Rabbi Yitzchak Meir Alter (Rotenberg) of Gur",
                printYear=1880,printLocationEnglish="Warsaw",displayName="חידושי הרי״ם",displayNameEnglish="Chiddushei HaRim",
                categoryEnglish="Talmud and Commentaries",subcategoryEnglish="Acharonim",
                textFileURL=f"https://files.dicta.org.il/library-1-0/{BOOK}/{BOOK}__text_files.zip",
                nikudMetegFileURL=f"https://files.dicta.org.il/library-1-0/{BOOK}/{BOOK}__nikud_meteg_files.zip")
def archive(pointed=False,change=None,omit=None,extra=False):
    raw=io.BytesIO()
    with zipfile.ZipFile(raw,"w") as z:
        for i in [3,4,5,7,8]+([9] if extra else []):
            if i==omit:continue
            base="שָׁלוֹם " if pointed else "שלום "
            text=base*250
            if i==3 and change:text+=change
            z.writestr(f"{BOOK}-{i:03d}"+("__nikud_meteg" if pointed else "")+".txt",text)
    return raw.getvalue()

class HistoricalDictaTest(unittest.TestCase):
    def test_pair_retains_original_sparse_pages_and_marks(self):
        rows=build_pair(record(),[archive(),archive(True)])
        for r,p in rows:
            self.assertEqual(r["missing_page_numbers"],[1,2,6])
            self.assertEqual(r["source_pages"],5)
            self.assertEqual(r["licence"],"CC-BY-SA-4.0")
            self.assertEqual(r["quality"],"ocr")
        self.assertEqual(rows[1][0]["pointing"]["marked_vowel_words"],1250)
        self.assertEqual(rows[0][0]["pointing"]["marked_vowel_words"],0)
    def test_reject_changed_letter_or_page(self):
        with self.assertRaisesRegex(ValueError,"letters differ"):build_pair(record(),[archive(),archive(True,"א")])
        with self.assertRaisesRegex(ValueError,"page identities"):build_pair(record(),[archive(),archive(True,omit=5)])
    def test_reject_manifest_identity_change(self):
        r=record();r["printYear"]=1881
        with self.assertRaisesRegex(ValueError,"manifest identity"):build_pair(r,[archive(),archive(True)])
    def test_reject_corrupt_text(self):
        with self.assertRaisesRegex(ValueError,"invalid replacement/control"):build_pair(record(),[archive(change="\ufffd"),archive(True)])

    def test_explicit_partial_requires_exact_excluded_pages(self):
        full=[3,4,5,7,8,9]
        partial=([full,full],[[3],[3]])
        rows=build_pair(record(),[archive(extra=True),archive(True,"א",extra=True)],partial=partial)
        for r,p in rows:
            self.assertEqual(r["dicta_page_selection"]["retained_page_ids"],[4,5,7,8,9])
            self.assertEqual(r["dicta_page_selection"]["excluded_page_ids"],[3])
            self.assertIn("Partial matched witness",r["scope"])
            import json
            self.assertEqual(json.loads(p)["sourcePageNumbers"],[4,5,7,8,9])
        with self.assertRaisesRegex(ValueError,"exclusions changed"):
            build_pair(record(),[archive(extra=True),archive(True,extra=True)],partial=partial)
        with self.assertRaisesRegex(ValueError,"inventory changed"):
            build_pair(record(),[archive(extra=True),archive(True,omit=5,extra=True)],partial=partial)
        r=rows[0][0]
        with self.assertRaisesRegex(ValueError,"inventory changed"):
            dicta_payload(r,archive(omit=5))
