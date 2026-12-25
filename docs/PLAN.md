# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

**Taken** on 25 December 2026 by `claude/inspiring-keller-2jkkp9` (please pick something else):

- **Reverse interlinear** (item 23): a translation word by word with the Hebrew or Greek below, to export.
- **Quran navigator** (item 23): by surah, by juz and in the order of revelation.

**Taken** on 25 December 2026 by `claude/zen-faraday-sl211x`:

- **Every page on a small phone and with large letters**: open the pages one after the other at 360 × 640,
  at twice the letter size and in the Arabic direction, and repair what is cut off, hidden or needs too many rows.
- **One runner for the checks**: Packages and App in one job (runners often have to be waited for).

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. The same for footnotes, which
   are read as the manual describes them.
2. **App releases & two build flavours**: `.github/workflows/release.yml` now builds all supported
   platforms (Web, CLI for Linux/macOS/Windows, Android APK/AAB, Linux, Windows, macOS, and
   unsigned iOS IPA) on `v*` tags in two explicit flavours:
   - **Full open-licence edition** (Web, Android APK, Windows, Linux, macOS): allows downloading
     all open-licence corpora and models (including CC BY-SA / CC BY-NC-SA downloads such as
     Perseus, GLAUx, greCy, Sefaria, Hadith).
   - **Store-safe permissive edition** (`--dart-define=FOLIO_STORE_BUILD=true`, for Apple App Store
     / iOS / macOS & Google Play): strictly permissive/PD/CC0/CC-BY/MIT/Apache-2.0/BSD only — zero
     copyleft, zero CC BY-SA, zero CC BY-NC, zero `LGPL-LR` texts or models (`Shelf.canHold` and
     catalogue/collection filters enforce `storeSafe`).
   Still open: code-signing certificates, real-device testing on iOS/Android/macOS/Windows, and
   store metadata/submissions.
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
17. **Word analysis & morphology (permissive licences)**:
    - **Latin (`la`)**: `LatinCy` `sm` (19 MB), `md` (70 MB), and `lg` (283 MB) are all MIT and
      store-safe; next: convert `la_core_web_trf` (MIT transformer) via `tool/grecy_transformer.py`
      for full transformer accuracy in the store-safe edition.
    - **Ancient Greek (`grc`)**: `odyCy grc_odycy_joint_sm` (20 MB, MIT, store-safe) is live;
      `chcaa/grc_odycy_joint_trf` (474 MB, MIT) is verified on HF and next to convert for
      store-safe Greek transformer morphology/syntax; `greCy` (`CC-BY-NC-SA-4.0`) stays in the full
      edition.
    - **Hebrew (`hbo` / `he`)**: `MACULA Hebrew` (CC BY 4.0, complete Bible morph+syntax),
      `DictaBERT-tiny-joint` (185 MB, CC BY 4.0), and `DictaBERT-joint` (710 MB, 12-layer BERT,
      CC BY 4.0) are all store-safe.
    - **Arabic (`ar`)**: lightweight pure-Dart MIT morphological & triliteral root analyser
      (`analyzeArabicWord` in `folio_core`) now runs offline in `DetailView`, dictionary stem/root
      fallback, and statistical word alignment (`wordStem`); next: convert Apache-2.0
      `CAMeL-Lab/bert-base-arabic-camelbert-ca-pos-msa` for full Classical Arabic POS/syntax and
      import Quranic Arabic morphology/root tables under a permissive licence.
    - **Still open**: Persian, Syriac, and Coptic neural analysers under permissive licences.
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
    - **FD-13, chosen readings teach** (next): what a reader chose in one text counts when marks are
      added to another; now only editions and the model do.
23. **Scholarly parity (Tufts Perseus, The Plato Reader, SWORD, Quran & Bible Workshops)**:
    - **Done**: canonical `Author → Work → Language → Source/Variant` hierarchy (`work_identity.dart`,
      author-grouped `LibraryPage`, `By author` / `By source` toggle in `CollectionsPage`, same-work
      parallel candidate filtering in `ReaderController`), multi-column comparison & `/read/a,b,c/REF`
      deep links for all parallel works (Bibles, Plato Burnet + Loeb + Jowett + 31 Schleiermacher
      works, Aristotle, Quran, etc.), complete Perseus LSJ (`lsj-full`) and Lewis & Short
      (`lewis-short`) with clickable citations, Perseus/BibleWorks-style `WordStudy` & `WordUsage`
      (`studyWord`, `folio study` / MCP `word_study`, `DetailView`), multi-dictionary lookup +
      independent morphology aid offers (fixing the Wiktionary-hides-morphology bug), live offline
      Arabic morphology & root search, selectable word aligners (`Choose word aligner…`) with
      `tool/benchmark_aligners.dart` (Precision/Recall/F1/AER per language pair), on-device WMT21 &
      M2M-100 translation with backend picker, in-app deterministic diplomatic → edition expander,
      `PhraseStatistics.of`, `LexiconPage`, and CLI/MCP `phrases`/`lexicon`.
    - **Still open**:
      - **Word alignment for `ar ↔ de` / `he ↔ de` / modern pairs**: convert & benchmark multilingual
        neural aligners (`awesome-align` Apache-2.0 / `multilingual-e5` SimAlign MIT) per language
        pair (`grc-en`, `grc-de`, `la-de`, `ar-de`, `ar-en`, `hbo-de`) against gold alignments.
      - **Permissive transformer morphology & paradigms**: convert `grc_odycy_joint_trf` (MIT,
        store-safe) and `la_core_web_trf` (MIT, store-safe), plus Morpheus/greCy 3.8.2 lemmatisation
        and declension/conjugation paradigm tables.
      - **SWORD / Bible Workshop**: reverse-interlinear export.
      - **Quran Workshop**: Surah/Juz/revelation-order navigator, word-by-word Quranic root/lemma
        concordance, and permissive tafsir editions.
24. **Aristotle in Greek, English and German**: the `aristotle` collection mirrors 47 Greek works from The Aristotle Reader (CC0), English facing translations for all 47 works (public domain, Perseus CC BY-SA 4.0, or the Reader's column-aligned public-domain secondaries Owen and Wallace), and three German Project Gutenberg translations (Rolfes, Gudemann), aligned per Bekker column with line-milestone annotations. Still open: more German translations (IA OCR and further PD editions), paragraph-level English/German projections inside columns, and citations for the remaining minor works.
25. **Classical reading tools** from the [Didaskalia directory](https://didaskalia.app/tools/).
    Use these as design references. Keep processing local and check code, data and model
    licences independently before importing anything.
    - **DID-01 · Tesserae / Diogenes**. Run the [benchmark](../packages/folio_tools/tool/parallel_cases.tsv)
      against installed editions. Review unlabelled results, expand beyond Matthew with
      independent Latin prose and harder controls, and report coverage by mode. Keep
      possible echoes distinct from verified citations.
    - **DID-02 · Logeion / Alpheios**. Named collection filter for installed-text counts
      (`collectionsOf`) and background-frequency collocation scoring (`WordUsage.collocationsBefore`
      / `collocationsAfter` with Frequency/Distinctiveness toggle) are done. Still open:
      distinguish parser suggestions (item 21) from analyses already recorded in the edition, check
      the dictionary columns on real tablets and profile large Hebrew and Greek libraries.
    - **DID-03 · Sefaria / Scaife / Perseus** *(done — see [HISTORY.md](HISTORY.md))*. Cited-range
      deep links round-trip `(edition, compared, start, end)` via `ReadRoute` / `readerRouteName` /
      `parseFolioRoute`, highlight cited ranges alongside parallel translations and commentary
      (`Detail.range`, `compare` and `notes` range recounting across mismatched verse numbering,
      milestone ranges in `Pack.resolve`), preserve Hebrew RTL directionality, and report missing
      or incompatible editions and missing references explicitly without silent substitution.
    - **DID-04 · Papyri.info** *(done — see [HISTORY.md](HISTORY.md))*. Round-trips an openly
      licensed EpiDoc fixture (`P.Oxy. I 119`, CC BY 3.0) through TEI import (`importEpidoc` /
      `importTei(..., lines: true)`) and export (`exportText(..., 'tei')`), preserving line numbers
      (including mid-word `break="no"`), gaps, full- and sub-word uncertain letters (`<unclear>`),
      supplied text (`<supplied>` / `<ex>`), and `<choice>` regularisations/corrections/expansions;
      populates `editionLayer` while keeping `text` diplomatic and renders Leiden signs in
      diplomatic view so readers switch diplomatic and normalised views without losing the source.
    - **DID-05 · Hypotactic / Pede Certo / Hexameter.co** *(core Latin scansion layer done — see
      [HISTORY.md](HISTORY.md))*. `folio_core/src/scansion.dart` parses manually annotated Latin
      hexameters (`parseManualHexameter`), provides a deterministic Latin hexameter solver
      (`scanLatinHexameter` handling diphthongs, macrons, intervocalic `i`, *muta cum liquida*,
      elision, and explicit `unresolved` reporting while refusing Greek), and attaches scans as a
      separate non-destructive `scansion` annotation layer (`attachScansionLayer`, `scansionOf`).
      Still open: reader UI toggle for the metrical overlay and separate evaluation for Greek.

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
    - **Implemented so far:** [MEDIEVAL_ACQUISITION.md](MEDIEVAL_ACQUISITION.md).
      - **MED-01–04** core data models & adapters are implemented: fail-closed per-layer rights
        registry (`folio_core/src/rights.dart`, hardened `Licence.storeSafe`), BSB/SBB/UB Frankfurt
        IIIF v2/v3 adapters & conditional HTTP retrieval (`iiif.dart`, `medieval_providers.dart`,
        `iiif_fetch.dart`), incunabula/early-print GW/ISTC/VD16/VD17/VD18/BSB-Ink/USTC link-outs
        and multi-copy crosswalks (`incunabula.dart`), work/authority registry with fail-closed
        snapshot import and ambiguous auto-merge rejection (`authorities.dart`), plus PR #18's
        rights-gated remote facsimile browser (`medieval_sources_page.dart`, 29 curated records,
        12 cleared / 1,620 canvases) and bounded local downloader (`tool/medieval_acquire.py`).
      - **MED-07/08, MED-09, MED-10, MED-11, MED-12** core modules & UI wiring are implemented:
        Eckhart & Cusanus source-network citation graph (`folio_core/src/source_graph.dart`),
        diplomatic manuscript TEI P5 `<facsimile>`/`<pb>`/`<cb>`/`<note>`/`<choice>` import &
        `tei-ms` export (`folio_import/src/tei.dart`, `folio_tools/src/export/tei.dart`),
        edition-gap & digitisation coverage dashboard (`folio_core/src/edition_gap.dart`, wired into
        `MedievalSourcesPage`), early-print/manuscript held-out CER/WER benchmark harness with
        model/rights provenance (`folio_core/src/ocr_quality.dart`), and reproducible permissive
        source-pack release manifest builder (`folio_core/src/source_pack.dart`); pinned `CrispEmbed`
        commit bumped to `c82798a5`.
      - **Still open:** live bulk witness acquisition outside Git (`MED-05/06`), running `MED-11`
        against held-out real manuscript/early-print ground truth pages, and correspondence with
        GW/ISTC/CHeST/holders.

27. **OCR Correction Mode, Contributions & Optional `crispstro.be` Companion Server**:
    - **Done (Phase 1 — client-side, on-device CrispEmbed/CrispASR & BYOK)**:
      - **On-device OCR via CrispEmbed (`NativeHtrEngine`)**: wired `supportsLocalOcr` & `ocrImage`
        through `ModelStore` (`build_io.dart` / `build_web.dart`), `Shelf`, `SettingsPage`
        (`htrSegmenterPath`, `htrRecognizerPath`, `htrKind`: `auto` / `ppocrv6` / `trocr` /
        `qwen35`), and `ProofreadPage` (automatic per-line `recognizeLines` when folio line boxes
        exist, full-page Kraken BLLA `transcribeImage` otherwise).
      - **On-device translation via CrispASR**: already wired via `native/crispasr/translate.cpp`
        (`m2m100` for WMT21 / M2M-100 / OPUS-MT; `madlad` for MADLAD-400-3B-MT) + pure-Dart browser
        fallback.
      - **Multi-provider BYOK Vision OCR (`ocr_service.dart`)**: `ocrWithByokService` supports
        OpenAI / Gemini / Ollama / Mistral / OpenRouter (`/chat/completions` `image_url`) AND
        Anthropic Claude (`/messages` `image` base64 block) with automatic PNG/JPEG/WebP MIME
        detection, plus `ocrWithServer` for custom endpoints.
      - **CrispSorter-inspired proofreading (`proofread.dart` + `ProofreadPage`)**: Wikisource
        4-state status (`unproofread` / `problematic` / `proofread` / `validated`), raw OCR
        snapshot preservation (`ocr` annotations), line/page bbox remapping, word-level
        `proofreadDiff`, 1-click mechanical fixes (`applyQuickOcrFixes`), **bulk Find & Replace
        with preview & protected-term / proofread-passage guards** (`previewBulkCorrection` /
        `applyBulkCorrection`), and **confusion-pair fuzzy suggestions** (`suggestOcrCorrections`).
      - **Licence-checked contributions (`contribution.dart` + `ContributePage`)**: canonical
        `authors/<author>/works/<work>/...` TEI + `.folio` + SHA-256 `manifest.json`
        `.crisp-contrib.zip` archives and direct `POST` upload to configurable `hubEndpoint`.
    - **Done (Phase 2a — hardened `crispstro.be` companion server, PR #18 integration & client wiring)**:
      - Merged PR #18 (`medieval-facsimiles-med-01-06`: rights-gated medieval acquisition & facsimile
        browser) with complete DE/FR i18n and formatting cleanups.
      - Scaffolded hardened CPU-only `server/` companion service for `crispstro.be` (`server/app.py`,
        `Dockerfile`, `docker-compose.yml`, `Caddyfile`, `README.md`, `server/test_server.py`, wired
        into `.github/workflows/ci.yml`): HMAC-SHA256 sessions (GitHub/ORCID OAuth + admin token),
        SSRF-hardened allow-listed `/api/iiif-proxy` (DNS/private-IP blocklist, redirects blocked,
        MIME/size caps, disk cache, IP rate limit), authenticated `POST /api/contributions` (zip-bomb,
        path traversal, DTD/XXE, SHA-256, SPDX open-licence, daily & pending quotas), collaborative
        `GET/PUT /api/books/<id>/pages/<n>` (`ETag`/`If-Match`, 30-min lock TTL, two-scholar
        validation enforcement), and authenticated CPU Tesseract `POST /api/ocr`.
      - Wired `iiifProxyEndpoint` in `Shelf`, `SettingsPage`, and `ProofreadPage` plus live
        confusion-pair OCR spellcheck chips (`suggestOcrCorrections`) directly in `ProofreadPage`.
      - **Curated permissive OCR/HTR model integration (`lector-4b-v2`, `lector-2b-v1`, `Qari-OCR`,
        Tesseract `frk`/`GT4HistOCR` Fraktur)** — see [LECTOR_CRISPEMBED.md](LECTOR_CRISPEMBED.md):
        added `importLector` + `unloopLectorOutput` (`folio_import/lib/src/lector.dart`, wired into
        `importText`/`guessFormat`), extended `HtrRecognizerKind` (`qwen2vl`, `tesseract`,
        `lighton4b`, `lector2b`) + `knownOcrModels` catalog with pinned HF revisions & SHA-256
        metadata (`htr.dart`), exported `qwen2vl_ocr_*` and `tesseract_lstm_*` in
        `native/crispembed.cmake`, added full-page VLM support (zero segmenter required) + verbatim
        Lector prompts in `NativeHtrEngine` / `build_io.dart` / `ProofreadPage` / `SettingsPage`,
        and added `frk` Fraktur to `server/app.py` & `server/Dockerfile`.
    - **Still open (Phase 2b)**: add the pinned `lector-4b-v2` (identical 723-tensor LightOnOCR-3-4B
      geometry) and `lector-2b-v1` (24-layer Qwen3.5-2B) profiles in `CrispStrobe/CrispEmbed` and
      publish Q4_K_M/Q6_K GGUFs to `cstr/crispfolio-assets`, deploy `server/` to `crispstro.be` with
      OAuth callback routes, add downloadable GGUF OCR model catalog entries (like CrispSorter's
      `modelGate`), optional lazy `tesseract.js` WebWorker fallback on Web, 1:1 cropped active-line
      loupe strip in `FolioScanView`, and a frozen historical-scan CER qualification panel (`latin`,
      `grc`, `fraktur`, `hbo`, `ar`).
