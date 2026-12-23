# Plan

Open tasks only.

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. Read footnote files
   (`%1` at the start of a line) as notes.
2. **App releases**: build and try on real iOS, Android, macOS and Windows
   devices; then store entries and signing.
3. **Big downloads on phones**: measure memory and time for `wlc` (84 MB
   source; a browser on a computer takes 20 seconds). If it is too much, publish finished
   packs for download.
4. **App languages**: German first; all wording is English so far.
5. **App reading aids**: bookmarks and own notes, and handing a passage to
   other apps.
6. **Translations**: compare services and models on texts with a printed translation, with the
   checks for doubts as measure; try the word links against the Ugarit samples for Greek and Latin;
   link words from phrases, not only from single words.
   Word documents: keep their layout when a translation is written back.
7. **Search by meaning**: finished directions for the public domain Bibles as a download,
   since a Bible takes 15 to 40 minutes on a computer. Better results for topics of one or
   two words.
8. **Native engines in the app**: `native/build.sh` for iOS and Windows, the libraries in the
   Xcode project for macOS, and faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
9. **UBS data**: the parallel passages, the textual report on the Hebrew Bible (HOTTP) and the
   dictionaries in French, Spanish and Portuguese are open now as well.
10. **Septuagint**: Swete's 2 Esdras should appear as Ezra and Nehemiah.
11. **Perseus catalogue**: list texts by CTS address and import on request;
   treebanks as extra layers.
12. **Variants**: SBLGNT apparatus, then live readings from the Münster NTVMR.
13. **Bible Aquifer**: other languages, and ACAI people and places.
14. **Dictionaries**: exchange as TEI Lex-0; import StarDict. Word forms from the inflection
   tables of Wiktionary, if they improve dictionary forms on the test texts.
15. **More authors**: Cusanus, Baumgarten and Drey. Needs open transcriptions;
   for Baumgarten and Drey we have found only scans.
16. **SWORD modules**: import from the user's own modules.
17. **Word analysis**: Persian, Syriac and Coptic. For Arabic, a model with a free licence.
   Show the syntax of a sentence as a tree.
18. **LOGION**: ask for the licence of the weights behind greCy's transformers.
19. **Greek corpora** (sizes checked December 2026):
    - Eulogikon, 44M words of Greek, Public Domain Mark, metadata CC0. The bulk
      archive on Zenodo is 799 MB, so it needs a finished pack for download.
    - Open Greek Corpus (81.9M tokens) and GLAUx (20M tokens): the licences of the
      layers are not cleared, so they wait.
    - First1KGreek and Perseus canonical Greek: CC BY-SA 4.0, usable only as
      downloaded packs (see SOURCES.md).
20. **Models for Greek and Latin** (each needs converting to our engine and
    checking against test texts): Logion BERT (MIT), SPhilBERTa, GreTa, PhilBERTa
    WordAlignment, SHLM-GRC-EN and Stanford Stanza GRC (Apache-2.0), the Dilemma
    lemmatizer (MIT, 4.2M parameters, ONNX) and Morpheus/ikelos (MPL-2.0).
21. **Greek morphology engines** (checked December 2026). MPL-2.0 is allowed, so
    we need not write Ancient Greek analysis from scratch:
    - perseids-tools/morpheus (C) and ikelos, used by greCy (Python), both
      MPL-2.0 with a bundled stem library: the preferred routes, after checking
      where the stem library came from in the exact version.
    - alpheios-project/morpheus: an updated Greek stem library, file-level grant
      to check.
    - greek-accentuation, greek-inflection and greek-inflexion-eee (MIT): accent,
      syllable and paradigm work, useful beside a parser.
    - Avoid: PerseusDL/morpheus (CC BY-SA 3.0 US), defense-humanites/libmorpheus
      (AGPL parts), Diogenes (GPLv3), Eulexis (CC BY-NC 4.0).
    The greCy way is worth copying: predict the grammatical features, then choose
    the Morpheus analysis that fits them.
