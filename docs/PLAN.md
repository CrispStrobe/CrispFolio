# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

### Next verification

- **Hebrew readings**. Compare Kaufmann and default rules on a separate
  pointed edition, reporting disagreement on quotations and abbreviations
  separately. Keep the profile opt-in for other rabbinic works.

- **Corpus browser**. Review authors with shared short names against their catalogue
  identifiers before adding further aliases. Verify offline retry and switching editions
  on a physical tablet.
- **CI**. Compare the times on the shared runners with those before `tool/side_by_side.sh`,
  `tool/browser_tests.py` and `tool/ci_checked.py`. Keep the required checks on one runner.
- **DID-05**. Reuse readings while the same passage is open. Verify
  ordinary and stricter readings independently, including unresolved lines.
  On tablets, check repeated filter changes and switching editions at
  enlarged text sizes alongside the DID-02 layout checks.

### Taken on next

26 December 2026. Others please choose something else.

Branch `claude/youthful-cerf-0louc6`, the one corpus of author, work, language, source and edition:

- **Migne beside the critical editions**: "Homiliae in Exodum" and "Selecta in Exodum" of Origen, the
  volumes of Augustine and Jerome that the Patrologia names differently in two of our sources. Each
  title needs a look into both texts, so `work_titles.dart` has only the certain ones.
- **Books of one work as separate texts**: 142 Periochae of Livy, the Church History of Eusebius in
  Syriac and in Migne, Pliny's Natural History. They should stand below their work.

Branch `claude/amazing-darwin-j4gmep`, points for Hebrew and Arabic (item 22):

- **FD-25**: let the model for rabbinic Hebrew overrule texts that are sure only because they
  follow the spelling of another tradition, as the Mishnah of Kaufmann does.
- **FD-23**: offer a pointed text of rabbinic prose to learn from.

Branch `claude/inspiring-keller-2jkkp9`:

- Item 11: further Latin authors from Wikisource after Migne: Gregory of Tours and others, and the
  homilies of Haymo, whose pages overlap. (Rufinus, Remigius, Haymo and Odo of Cluny are done; of
  Smaragdus there are only two prefaces.)
- Item 7: finished directions for the search by meaning in more Bibles.
- Searches that find nothing without saying why: look up references, headings and values of the
  analysis in texts of every collection, as was done for 33 texts.

### Backlog

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. The same for footnotes, which
   are read as the manual describes them.
2. **App releases**: `.github/workflows/release.yml` builds the web app, the CLI and the apps on
   `v*` tags. The rule for licences: normal builds and deployments offer texts and models under
   CC BY-SA and CC BY-NC-SA too. Only the builds for Apple's App Store (iOS and macOS,
   `--dart-define=FOLIO_STORE_BUILD=true`) leave them out (`Shelf.canHold` and the filters of
   catalogue and collections). An option, not decided: let readers of the App Store edition
   download these, too, from `cstr/crispfolio-sources`, if they ask for it in the settings.
   Still open: code-signing certificates, real-device testing on iOS/Android/macOS/Windows, and
   store metadata/submissions.
3. **Big downloads on phones**: try `wlc` on real phones. It comes as a finished pack of 17 MB now;
   a browser on a computer needs 3 seconds and 220 MB of memory for it.
6. **Translations**: run `packages/folio_tools/tool/compare_translations.dart` to compare live
   services and models on texts with a printed translation, with the checks for doubts and chrF as
   measure.
7. **Search by meaning**: finished directions for more Bibles than the nine there are. They have
   room now: `tool/publish_assets.py` puts them into `cstr/crispfolio-sources`.
8. **Native engines in the app**: build for iOS on a Mac (`native/build.sh ios`) and try it; Windows and
   macOS too. Faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
11. **Collections**: the columns of Migne for `patrologia-graeca`, which is cited by page and line of
   the scans. `patrologia-graeca-works` has them, for other volumes and for some of the same. The
   volumes of the Internet Archive in the rest of `patrologia-graeca-migne` have them only in the heads
   of their pages, where many are misread; `importColumns` reads them for the Patrologia Latina.
   Taken next, in this order:
   - **LAT-1 · New packs of the Patrologia Latina**: `importColumns` reads the scans column by column and
     finds “PL 199, 823” (docs/DESIGN.md, Latin scans). The packs that readers download are still those
     read across the columns. Upload the new ones once the owner agrees, then point `_correctedPacks` for this
     collection to them, drop the note on page headers and columns, and write the sizes into the catalogue.
   - **LAT-2 · New pack of Cusanus 1514** with the abbreviations written out (`writeOutAbbreviations`): once the
     owner agrees, change its note on abbreviations (`tool/hf_clearance.json`), make it with
     `corrected.dart`, upload it and write its size into the catalogue. Then join words that a line
     cut without a hyphen (`reperíun tur`), and offer the step in the app beside “Correct misread words”.
   - **LAT-3 · Further Latin authors**, as below.
   Further authors from Latin Wikisource by `importMigne`, as the fathers and the Carolingian writers are
   now (docs/SOURCES.md): by size Gregory of Tours and others. Each work needs a look at its division and at whether its Latin is sound
   (`tool/migne_carolingian.json`). Its pack goes to `cstr/crispfolio-sources`.
15. **More authors**: Cusanus, Baumgarten and Drey. Cusanus’s Paris 1514 *Opera* is now
   in `public-domain` and `cstr/crispfolio-sources` (OCR of the complete
   McGill copy, misread words corrected by a program, abbreviations not written out); further Cusanus editions and Baumgarten and Drey need open transcriptions,
   and for Baumgarten and Drey we have found only scans. The `scta` collection now
   offers the 210 works with text that the LombardPress Reader marks download:true (Summa
   Halensis held back pending its CC BY-NC-ND 3.0 notice). The `bonaventure`
   and `public-domain` collections use the audited files in
   `cstr/crispfolio-sources`; clearance is in `tool/hf_clearance.json`.
   Full Migne coverage is now in the catalogue: `patrologia-latina-migne`
   (all 221 volumes, public-domain Internet Archive OCR with misread words corrected) and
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
   a separate openly licensed source. Next: add vocalized hadith or OpenITI alternatives if an
   open licence is found, and more Sefaria texts as needed.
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
    - **Arabic (`ar`)**: the Dart fallback provides provisional segmentation and roots.
      `packages/folio_tools/tool/arabic_camel.dart` also prepares sentence-ranked
      CAMeL Morph candidates offline with CrispOffice’s database and context model.
      For classical prose, evaluate
      [CAMeLBERT-CA](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca)
      (Apache-2.0) as the encoder of a candidate ranker that can score clitics,
      lemma and inflection separately. Compare against the current context model
      on manually checked prose before changing the reader’s ranking. Use
      [CA-POS-MSA](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca-pos-msa)
      as a part-of-speech baseline. On the opening of *al-Munqidh*, it tagged
      `النبوة` as a noun, which all six stored analyses already agreed on.
      Its `prep` tag for `من` was absent from the stored candidate tags, so any
      POS score should be soft evidence. In a tokenizer probe, the three marked
      case forms of `النبوة` all became unknown tokens, while the unmarked form
      had one vocabulary entry. Feed the encoder unvocalized context and retain
      the vowel signs and clitic boundaries in the candidate features.
      The [classical ranking pilot](../tool/arabic_camelbert/README.md) includes
      a blind-annotated Ibn Ṭufayl transfer set. On the tested passages, retaining
      the full candidate lists helped coverage more than adding the encoder
      helped first-choice accuracy. The pilot runs offline.
      Qurʾanic morphology remains a separate import under compatible source terms.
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
    - **FD-23, medieval prose to learn from** (next): the pointed editions of Sefaria are in the
      collections now. With six of them, Rashi on Genesis and Leviticus would gain 85.3 → 86.3 %. Offer
      one of them for rabbinic prose, as Shabbat is offered for the Talmud. Nobody says who pointed
      them, so they are no test.
    - **FD-25, sure texts against rules and model**: before Shabbat is installed, 4 % of the words of the
      Jerusalem Talmud are called sure by the texts where the model is sure of another reading, and nearly
      all of those are wrong. In the Mishnah the texts are right there. Find a sign that tells
      which of the two a text is, such as the share of such words.
23. **Scholarly parity (Tufts Perseus, The Plato Reader, SWORD, Quran & Bible Workshops)**:
    - **Done**: canonical `Author → Work → Language → Source → Variant` hierarchy (`work_identity.dart`,
      one model for library, catalogue, collections and facsimiles, `Corpus.of`), same-work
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
        store-safe) and `la_core_web_trf` (MIT, store-safe), plus Morpheus/greCy 3.8.2 lemmatisation.
        Paradigms show the forms that a text has; tables with all forms that a word could have
        would need such an engine.
      - **Quran Workshop**: word-by-word Quranic root/lemma
        concordance, and permissive tafsir editions.
24. **Aristotle in Greek, English and German**: the `aristotle` collection mirrors 47 Greek works from The Aristotle Reader (CC0), English facing translations for all 47 works (public domain, Perseus CC BY-SA 4.0, or the Reader's column-aligned public-domain secondaries Owen and Wallace), and three German Project Gutenberg translations (Rolfes, Gudemann), aligned per Bekker column with line-milestone annotations. Still open: more German translations (IA OCR and further PD editions), paragraph-level English/German projections inside columns, and citations for the remaining minor works.
25. **Classical reading tools** from the [Didaskalia directory](https://didaskalia.app/tools/).
    Use these as design references. Keep processing local and check code, data and model
    licences independently before importing anything.
    - **DID-01 · Parallel search**. Implemented and [benchmarked](READING_BENCHMARKS.md).
      Repeated Latin introductions now leave room for other matches.
      Synonyms without a lexical anchor remain outside this search.
    - **DID-02 · Word details**. Usage runs on demand. [Reader checks](READING_BENCHMARKS.md#reader-checks)
      cover large text and tablet layouts. Physical tablet timing and layout
      verification remain open.
    - **DID-03 · Cited passages** and **DID-04 · EpiDoc**. Implemented with
      reader and round-trip tests. See [history](HISTORY.md).
    - **DID-05 · Metre**. The reader marks suggested pauses and offers
      alternatives. [Plato and printed pause checks](HEXAMETER.md#plato-and-printed-pauses)
      supplement the Homeric and Latin benchmarks. Greek remains experimental.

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
      - **MED-05/06 acquisition** — [witness and publication log](MEDIEVAL_TEXTS.md).
        [Munich manuscript audit](MED_MUNICH.md) records the inspected openings, scan
        landmarks and gaps in identification. Check the post-merge Clm 8717 publication
        against the 217 expected paths. The reader opens Clm 13501 at scan 28 and Ansbach
        Ms. lat. 62 at scan 7. Collate the anonymous incipit and explicit, identify the
        questions and check modern edition coverage before claiming an unedited work.
        Compare Cod. Cus. 96 f. 105rb against Albert's Dionysian tradition.
      - **MED-13/14**: Author browsing and library search keep languages above sources.
        The source shortcut remains available. The historical prints collection uses 59 OCR
        files at HF revision `4c501792dc9a6e490cbaadece3b3f7f933774e95`. Three reviewed Latin
        Dionysius TEI variants share the Greek works. Run `python tool/mirror_medieval_latin.py
        --output <dataset>` before rebuilding the HF catalogue. The publication workflow
        verifies provenance and hashes and adds the Latin files after merge.
      - **MED-15/16** in progress. [Albert XIII and XIV](MED_ALBERT.md) have separate readings with
        63 outline entries and 17 reversible heading corrections. Book I of the Sentences
        has 46 checked openings and two entries after gaps. Verify the other
        volumes against scans and resolve attribution before promoting sections to works.
      - **Still open:**
        - **MED-05/06**: expand bulk rights-cleared witness acquisition outside Git from the
          [acquisition inventory](MEDIEVAL_ACQUISITION.md), recording licence and stable address for
          each scan, and confirm outstanding terms with GW, ISTC and CHeST.
        - **MED-11**: run the existing CER/WER harness against held-out real manuscript/early-print
          transcriptions and publish script-specific scores with model and rights provenance.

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
    - **Still open (Phase 2b)**. Qualify the [six Lector aliases](LECTOR.md) on packaged targets
      with fresh caches and offline reuse using the [CrispEmbed downloader fix](https://github.com/CrispStrobe/CrispEmbed/commit/3ab2ee0e7564c458fb1b38dcf171792e8b579608).
      Keep the gates and check native builds for each target. Deploy `server/` to `crispstro.be` with
      OAuth callback routes, add downloadable GGUF OCR model catalog entries (like CrispSorter's
      `modelGate`), optional lazy `tesseract.js` WebWorker fallback on Web, 1:1 cropped active-line
      loupe strip in `FolioScanView`, and a frozen historical-scan CER qualification panel (`latin`,
      `grc`, `fraktur`, `hbo`, `ar`).
