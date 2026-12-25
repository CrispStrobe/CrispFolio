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
   Further authors from Latin Wikisource by `importMigne`, as the fathers and the Carolingian writers are
   now (docs/SOURCES.md): by size Haymo, Smaragdus, Remigius, Rufinus, Odo of Cluny, Gregory of Tours
   and others. Each work needs a look at its division and at whether its Latin is sound
   (`tool/migne_carolingian.json`). Its pack goes to `cstr/crispfolio-sources`.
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
18. **LOGION / greCy model licence**: resolved in December 2026 for our use: greCy code is MIT but the
    treebank-trained models are CC BY-NC-SA 4.0 (NER CC BY-SA 4.0), so we label and filter them as
    non-store downloads. The LOGION pre-training weights still have no separate licence statement;
    only relevant if we later want a permissively licensed Greek transformer (retrain or ask).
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
21. **Greek morphology engines** (licences checked December 2026). MPL-2.0 is allowed, so
    we can port Morpheus later without writing Ancient Greek analysis from scratch:
    - perseids-tools/morpheus (C) and jmyerston/ikelos (pure Python, with the Greek stem
      library) are MPL-2.0: the preferred routes for a Dart port of `cruncher` and ikelos.
    - PerseusDL/morpheus is CC BY-SA 3.0 US (non-store); defense-humanites/libmorpheus
      mixes MPL-2.0 with AGPL-3.0-or-later parts and is avoided; Diogenes is GPLv3;
      Eulexis is CC BY-NC 4.0.
    - greek-accentuation, greek-inflection and greek-inflexion-eee (MIT): accent,
      syllable and paradigm work, useful beside a parser.
    The greCy way is worth copying: predict the grammatical features, then choose
    the Morpheus analysis that fits them. CrispFolio already runs greCy's converted
    taggers, morphologizers, parsers and lookup lemmatizers (CC BY-NC-SA 4.0, non-store);
    greCy 3.8.2's Morpheus lemmatizer, large `_lg` models and `grc_perseus_sm` are not ported.
22. **Diacritics** for Hebrew, Arabic and Greek texts written without them. The marks are added to
    letters that stay as they are, and each says where it comes from. Models and measurements are in
    [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/diacritics.md) (lanes
    `DIA-01` to `DIA-10` there). One lane at a time, each a branch of its own:
    - **FD-3 and FD-6, with models**: done, but not tried on a real phone yet.
23. **The Plato Reader parity**: the `plato` collection mirrors the 36-work Greek (Burnet,
    CC0), Loeb English and Jowett variants with Stephanus section refs and speaker labels; added
    the six-shelf grouped collection view with blurbs and disputed-work labels, a recurrent
    phrase page with per-text and all-installed-texts corpus scope (`PhraseStatistics`), a corpus-wide lemma lexicon page (`LexiconPage`), a Greek keyboard/Beta Code
    sheet, simultaneous multi-column translation comparison for all parallel works (including
    Plato Burnet + Loeb + Jowett via the Compare dropdown and `/read/a,b,c/REF` deep links), and
    public-domain philosophy translations (Schleiermacher's German Plato OCR plus Project
    Gutenberg translations of Aristotle through Nietzsche). Existing features cover parallel
    side-by-side reading, clickable dictionary forms, lemma/morph search with GLAUx or greCy
    aids, exact Stephanus citation lookup, resume, offline packs and themes. Still open: Morpheus/greCy 3.8.2 lemmatisation in Dart
    (MPL-2.0 routes above; currently GLAUx + LSJ + greCy 3.7.5 models), one row per
    speaker turn (currently grouped by Stephanus section), and Schleiermacher's Republic: made with
    `tool/platos_staat.py` from the edition of 1870 (scan of the first can hardly be read), not yet uploaded
    to `cstr/crispfolio-sources` beside his other thirty works. In volume 2-1 two pages were scanned twice
    (Meno 97e–99e): leave one out.
24. **Aristotle in Greek, English and German**: the `aristotle` collection mirrors 47 Greek works from The Aristotle Reader (CC0), English facing translations for all 47 works (public domain, Perseus CC BY-SA 4.0, or the Reader's column-aligned public-domain secondaries Owen and Wallace), and three German Project Gutenberg translations (Rolfes, Gudemann), aligned per Bekker column with line-milestone annotations. Still open: more German translations (IA OCR and further PD editions), paragraph-level English/German projections inside columns, and citations for the remaining minor works.
25. **Classical reading tools** from the [Didaskalia directory](https://didaskalia.app/tools/).
    Use these as design references. Keep processing local and check code, data and model
    licences independently before importing anything.
    - **DID-01 · Tesserae / Diogenes**. Run the [benchmark](../packages/folio_tools/tool/parallel_cases.tsv)
      against installed editions. Review unlabelled results, expand beyond Matthew with
      independent Latin prose and harder controls, and report coverage by mode. Keep
      possible echoes distinct from verified citations.
    - **DID-02 · Logeion / Alpheios**. Add a named collection filter to installed-text
      counts, score collocations against background frequency and distinguish parser
      suggestions (item 21) from analyses already recorded in the edition. Check the
      dictionary columns on real tablets and profile large Hebrew and Greek libraries.
    - **DID-03 · Sefaria / Scaife / Perseus**. Open a cited range alongside commentary and
      translations. Round-trip edition, start and end through a shareable link. Exercise
      Hebrew RTL, mismatched verse numbering and missing editions without silent substitution.
    - **DID-04 · Papyri.info**. Round-trip an openly licensed EpiDoc fixture through TEI
      import and export. Preserve line numbers, gaps, uncertain letters and supplied text.
      Let readers switch diplomatic and normalised views without losing the source.
    - **DID-05 · Hypotactic / Pede Certo / Hexameter.co**. Start with a manually annotated
      Latin hexameter. Show quantities, elision, feet and unresolved scans as a separate
      layer. Evaluate Greek separately before adding automatic suggestions.

26. **Medieval primary-source digitisation, incunabula and unedited theology** — see
    [MEDIEVAL_SOURCES.md](MEDIEVAL_SOURCES.md) for the dated licence/data audit,
    GW/ISTC/VD16 discovery versus actual scan rights, witness inventory, and scoped MED-01–12
    tasks. Prioritise manuscripts and early prints of Sentences commentaries, quaestiones,
    summae, tractatus, mystical theology and sermons; build an independently verified
    Eckhart/Cusanus source-network including Aldobrandinus de Tuscanella and Cusa's annotated
    library. Begin with per-layer rights validation and MDZ rights-cleared IIIF pilots,
    then the Sentences and Aldobrandinus witness pilots. Distinguish modern-edition gaps
    from inaccessible editions, and bibliographic record counts from digitised/transcribed
    witness counts. No bulk import of restricted or unverified catalogues or scans; preserve
    existing separately controlled optional-collection and store-build policies.
