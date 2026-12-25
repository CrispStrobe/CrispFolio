# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. The same for footnotes, which
   are read as the manual describes them.
2. **App releases**: build and try on real iOS, Android, macOS and Windows
   devices; then store entries and signing. Keep an App Store build
   (`--dart-define=FOLIO_STORE_BUILD=true`) that omits NC/share-alike
   downloadable packs, and a full build that offers all of them. No CC
   BY-NC/BY-SA text may ship in either app binary.
3. **Big downloads on phones**: try `wlc` on real phones. It comes as a finished pack of 17 MB now;
   a browser on a computer needs 3 seconds and 220 MB of memory for it.
6. **Translations**: run `packages/folio_tools/tool/compare_translations.dart` to compare live
   services and models on texts with a printed translation, with the checks for doubts and chrF as
   measure.
7. **Search by meaning**: finished directions for more Bibles than the nine there are would take
   the site (some 800 MB) close to the 1 GB that GitHub Pages allows, so they need another place
   (`tool/mirror_assets_to_hf.py --upload` stages and mirrors `packs/`, `models/`, `meaning/`, and
   `sources/` from `gh-pages` to Hugging Face `cstr/crispfolio-assets`).
8. **Native engines in the app**: build for iOS on a Mac (`native/build.sh ios`) and try it; Windows and
   macOS too. Faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
11. **Collections**: the columns of Migne for `patrologia-graeca`, which is cited by page and line of
   the scans. `patrologia-graeca-works` has them, for other volumes and for some of the same. The
   volumes of the Internet Archive (`patrologia-latina-migne` and the rest of
   `patrologia-graeca-migne`) have them only in the heads of their pages, where many are misread.
   Further fathers from Latin Wikisource by `importMigne`, as nine authors from Ambrose to Bede are
   now (docs/SOURCES.md): by size Rabanus Maurus, Haymo, Hincmar, Alcuin, Paschasius Radbertus,
   Cassiodorus and others. Each work needs a look at its division and at whether its Latin is sound
   (`tool/migne_fathers.json`), and its pack goes to `cstr/crispfolio-sources`.
15. **More authors**: Cusanus, Baumgarten and Drey. Cusanus’s Paris 1514 *Opera* is now
   in `public-domain` and `cstr/crispfolio-sources` (noisy Archive.org OCR of the complete
   McGill copy); further Cusanus editions and Baumgarten and Drey need open transcriptions,
   and for Baumgarten and Drey we have found only scans. The `scta` collection now
   offers the 210 works with text that the LombardPress Reader marks download:true (Summa
   Halensis held back pending its CC BY-NC-ND 3.0 notice). The `bonaventure`
   and `public-domain` collections use the audited files in
   `cstr/crispfolio-sources`; clearance is in `tool/hf_clearance.json`.
   Full Migne coverage is now in the catalogue: `patrologia-latina-migne`
   (all 221 volumes, public-domain Internet Archive OCR) and
   `patrologia-graeca-migne` (all 161 volumes, clement315 CC BY 4.0 Greek
   where available and public-domain OCR for the rest). Vetera Novis adds
   `vetera-novis` (238 complete PD/CC0/CC-BY works, mirrored to HF) and
   `vetera-novis-sa` (80 CC BY-SA works, non-store); permission-only and
   incomplete works remain on the site only. Next: add held-back items once
   their rights are settled, extract BKV’s large Summa versions, and clean OCR
   texts before prebuilt packs. To be decided: whether Vetera Novis texts that follow recent
   critical editions (Dodds’ Proclus, Gauthier’s Aquinas, the Grottaferrata Lombard, Staats’ Great
   Letter, d’Alverny’s sermon) may stay. The site calls them CC0 or CC BY, but by our own rule in
   `tool/hf_clearance.json` (life + 70 years) they would not be cleared.
   `tool/aggregate_hf.py` and `tool/mirror_vetera_novis.py` now follow the catalog paths and
   leave root catalog files to `tool/build_hf_catalog.py`; the app still uses fixed commits in
   its addresses, and could later read `catalog/variants.jsonl` instead. Added unvocalized
   collections `byzantine-nt` (27), `greek-nt-editions` (135), `ben-yehuda` (715), `tosefta`
   (33), `sefaria-classics` (10), `midrash` (21), `minor-tractates` (13) and the download-only
   `hadith` collection (9 unvocalized Arabic books, ODbL 1.0; non-store). Font problems on the
   Greek/Hebrew corpora are recorded in `CrispStrobe/crisp-diacritics/PLAN.md`. No ghazali.org
   text is mirrored: the site asserts copyright and forbids redistribution; its works would need
   a separate openly licensed source. Next: add vocalized hadith or OpenITI alternatives if a
   store-safe licence is found, and more Sefaria texts as needed.
17. **Word analysis**: Persian, Syriac and Coptic. For Arabic, a model with a free licence.
18. **LOGION**: ask for the licence of the weights behind greCy's transformers.
19. **Greek corpora** (sizes checked December 2026):
    - Open Greek Corpus (81.9M tokens): the licences of the layers are not cleared, so it waits.
20. **Models for Greek and Latin** (each needs converting to our engine and
    checking against test texts): Logion BERT (MIT), SPhilBERTa, GreTa, SHLM-GRC-EN
    and Stanford Stanza GRC (Apache-2.0), the Dilemma lemmatizer (MIT, 4.2M
    parameters, ONNX) and Morpheus/ikelos (MPL-2.0).
    - **Names in Arabic, Hebrew and Latin without capitals**: `NameTagger` reads any RoBERTa
      or XLM-RoBERTa model that names classes. Look for one with an open licence.
    - **Greek with Portuguese**: `UGARIT/grc-por-alignment-v3` is trained for this pair,
      but states no licence. Ask its authors.
    - **Links for modern languages**: awesome-align (mBERT) was about as good as our own
      method for German and English. It could help short texts, which teach little.
    - **Links for Hebrew**: Ugarit's model, given the text without points, could fill gaps
      (Ruth: 8.8 to 7.3 %). A model trained on the links of github.com/Clear-Bible/Alignments
      would have to beat 8 to 9 %, for whole books that it has not seen.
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
22. **Diacritics** for Hebrew, Arabic and Greek texts written without them. The marks are added to
    letters that stay as they are, and each says where it comes from. Models and measurements are in
    [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/diacritics.md) (lanes
    `DIA-01` to `DIA-10` there). One lane at a time, each a branch of its own:
    - **FD-3 and FD-6, with models**: done, but not tried on a real phone yet.
23. **The Plato Reader parity**: the `plato` collection now mirrors the 36-work Greek (Burnet,
    CC0), Loeb English and Jowett variants with Stephanus section refs and speaker labels; the
    app has recurrent phrase pages (`PhraseStatistics`) and a Greek keyboard/Beta Code sheet.
    Existing features already cover parallel side-by-side reading, clickable dictionary forms,
    lemma/morph search when a GLAUx analysis aid is added, exact Stephanus citation lookup,
    resume reading, offline packs and themes. Still unmatched: the reader's bundled
    Morpheus/LSJ popup data (licence/data not copied; use GLAUx + the `lsj` dictionary), a
    corpus-wide lemma/lexicon page across all installed works (currently per-text statistics and
    `lemma:` search), corpus-wide phrase counts (now per text or one chosen comparison text),
    the six-shelf/disputed-work work landing pages. Simultaneous multi-column translation
    comparison now works for all parallel works (including Plato Burnet + Loeb + Jowett) via the
    Compare dropdown and `/read/a,b,c/REF` deep links. The Jowett alignment is approximate and omits
    some sections where the source alignment has no turn; speaker rows are grouped by Stephanus
    section rather than one row per speaker turn.
