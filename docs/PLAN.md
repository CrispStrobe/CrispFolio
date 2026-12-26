# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

### Reader integration

- Reconcile main, PR heads, active source branches and the new reader.
  Check duplicate commits and retired publishing jobs before accepting changes.
- Connect local language predictions and semantic search to scripture study.
  Check model availability, model attribution and changes of passage.
- Verify reader and catalogue changes with unit tests and local full texts.
  Keep native predictions distinct from edition annotations.
### Historical OCR and release checks

**DREY-01 — Compare UB Tübingen’s Drey scan with the Internet Archive scan (blocked from this host)**

- UB Tübingen OpenDigi has Drey 1819, shelfmark **Gd 37**: `https://opendigi.ub.uni-tuebingen.de/opendigi/drey1819` (DigiTheo/OpenDigi; METS, IIIF manifest, JPEG/PDF links on the page; images/PD, no delivered OCR found in the earlier audit; verify per-item terms).
- The OpenDigi host **timed out** from this environment on direct HTML, PDF, JPEG and IIIF requests; retry from a normal network/another runner before concluding.
- Download the same sample pages from UB (at least printed pp. 111, 121, 131, ideally also 100, 125, 149). Compare pixel dimensions/DPI, crop/skew/contrast, gutter/blemish noise, and page mapping against IA `kurzeeinleitung00dreygoog` files on the SSD. Run the existing two-pass pipeline on the UB JPEGs (same Qwen/DeepSeek settings) and compare diplomatic text/s-folded CER/`ſ` counts/footnote structure against the IA 50-page run and the three old references.
- Acceptance: a short `docs/` or SSD report records both image properties and OCR comparison; recommend one source; if UB is clearly better, migrate the Drey map/images and document rights/provenance. Preserve the IA 50-page outputs as reference.

**DREY-02 — Complete and publish the Drey transcription (1819, PD)**

- Extend the 50-page map to all available canvases (IA item has 265 canvases; Drey 1819 has front matter and printed pp. 1–255). Verify the leaf↔printed-page mapping for front matter and every quire instead of assuming `+9` outside pp. 100–149.
- Use full-resolution page images (not `norm/`), one reusable manifest with `id`, `image`, `printed_page`, `leaf`; keep the 50 existing pages and the old 3-page directory intact. Bulk images/output stay on `/Volumes/PortableSSD/CrispFolio/`; do not commit them to Git.
- Add an automatic Fraktur long-s guard to the Dart pipeline (e.g. require/expect long-s for German Fraktur pages or flag `long_s == 0` and retry/repair) and a CLI concurrency/worker option so 265 pages finish in bounded time. Save raw pass metadata per page for audit; keep validation for complete/valid review JSON and page numbers.
- Run all remaining pages, inspect statistical outliers (chars/lines/`ſ` density/review confidence/diff size), manually sample pages across quires, and regenerate TEI/ALTO/`.folio` + manifest. The existing 50-page run costs about minutes with 6 Python workers; budget/runtime for 265 pages should be measured before starting.
- After quality review, package Drey as a PD CrispFolio corpus pack/collection entry (with source, licence and provenance metadata) and add it to the catalogue/publication workflow only if the rights audit permits. Keep the LLM output documented as machine transcription with no human review; do not claim perfection.

**OCR-LLM-02 — Harden CLI and GUI integration**

- Run a live GUI smoke test on desktop (and web if configured) with an OpenRouter key: attach a scan in Proofread → run **OCR: Qwen + DeepSeek** → verify inserted diplomatic body text, error notices, progress, persistence of model fields, and store/full build behaviour. Core/unit tests cover the HTTP shape and proofread menu (`6` proofread tests), but no live GUI OCR run was performed.
- Improve the Dart prompt/validation parity with the improved Python tool: `tool/historical_ocr.py` now has the stronger long-s instruction, compact change list, brace-safe JSON extraction, and review-missing validation; mirror any remaining differences in `historical_ocr.dart` and add a test for truncated/nested JSON and missing review (Dart already has review validation and a repair pass; verify with a real 50-page sample).
- Measure throughput and failure recovery for a 265-page batch: current CLI `transcribe` processes folios serially; Python batch uses `--workers`; decide whether to add worker concurrency to the Dart CLI or keep Python as the batch tool. Ensure retries/re-runs are cheap because model variance can change long-s handling (p104 needed one retry).

**CI-QUEUE-02 — Keep the shared runner queue clear and deployment current**

- Check `med-priority-20261226` publication run (`52001800637`) and `med-priority-20261226` branch state; complete/cancel if stale.
- After `main` settles, rebuild/deploy `gh-pages` from the latest `main` and verify `version.json` (`version`, `gitHash`, `commit`) and About page. Current live deployment is behind (`9ff70506` vs main `28497c26`).

**Older open work still relevant to OCR (not blocking Drey 50-page result)**

- Lector-4B-v2 full-page inference had no completed quality verdict on the 16 GB M1 (Q8 timed out; try Q4_K or another host/less load); SHA-256 readback of local 4B Q8 was not completed (size matched `cstr`).
- Medusa-0.4B was not evaluated (no weights downloaded; designed for handwritten lines, not printed pages).
- Earlier broader pending plan items remain in the sections below: Cusanus/Baumgarten/Drey open transcriptions (item 15), Lector aliases packaged verification (item 27), further German Aristotle translations, paragraph-level Bekker projections, Schleiermacher Republic OCR, Morpheus/greCy/Persian/Syriac/Coptic analyzers, ghazali/rights-blocked sources, and BKV permission-limited sources.

### AR-VOC — Classical Arabic vocalized sources

Follow the [eight acquisition tasks and rights checks](ARABIC_VOCALIZED.md).
Publish the pinned ClArTTS text and seven Arabic Hadith API witnesses in one
leased HF commit on one runner. Register verified immutable paths in the app
and consumers. Use independently cleared editions and transcriptions for
historical prose. Exclude machine-generated vowel labels.

### Scripture study on a physical tablet

Before release, download the test editions, disconnect the network and enlarge the type.

- Scroll, jump and go back with Compare selected. Pin a verse, scroll away and
  resume following. Check that the passage updates and the selected task stays visible.
- Open a shared Hebrew range with a differently numbered translation and a requested
  commentary. Check the displayed bounds and the copied link.
- Open Genesis 1 in the Latin edition. Compare the chapter note with the note for
  the same verse. Add a personal note and check that its source remains clear.
- Import a local tafsir on a tablet. Filter chapter notes by an ayah within a
  longer note, star the source and verify its order after restarting offline.
  Open the exported study and check that personal marks are absent.
- Import the original morphology file from a word on a phone or tablet.
  Check responsiveness, inspect a word with multiple segments and confirm
  that the paired edition returns to the same ayah after a restart.
- Compare Quran 2:255 in Arabic and English. Search the translation, return to
  the reading position and inspect the words of John 3:16 in the Bible pack.

### GRC-OCR — Greek of the Patrologia Graeca from the pictures

See [GREEK_OCR.md](GREEK_OCR.md): how to run, how to put together, what to check. No paid computing.

- **GRC-OCR-1**. Run `--check` on Kaggle, Colab and the Mac (M1, 16 GB) and write down speed and wrong letters. Nobody has run the ways for
  graphics cards yet.
- **GRC-OCR-2**. Read the 40 volumes in `tool/greek/volumes.json`: 1.28 million lines, longest first. The cloud session of
  `claude/sweet-newton-v8q165` reads the shortest ones meanwhile, as long as its machine lives.
- **GRC-OCR-3**. Make the packs `migne-graeca.<volume>.grc` and check each.
- **GRC-OCR-4**. After the owner's yes: upload, catalogue, notes and SOURCES.md, deploy.

### Next verification

- **DID-05A–C**. Review the [nine lost Latin ties](HEXAMETER.md#competing-readings-and-quotation-checks)
  for independent quantity evidence. Test real quotations with source
  boundaries before considering any passage filter in the reader.
  Keep both experimental rankings off by default.

- **Hebrew readings**. Compare Kaufmann and default rules on a separate
  pointed edition, reporting disagreement on quotations and abbreviations
  separately. Keep the profile opt-in for other rabbinic works.

- **Corpus browser**. Review authors with shared short names against their catalogue
  identifiers before adding further aliases. Verify offline retry and switching editions
  on a physical tablet.
- **CI**. Compare the times on the shared runners with those before `tool/side_by_side.sh`,
  `tool/browser_tests.py` and `tool/ci_checked.py`. Keep the required checks on one runner.
- **DID-05**. Check [saved pause positions](HEXAMETER.md#reading-a-saved-pause)
  and alternate scans on a tablet with enlarged text. Review the
  [12 remaining prose matches with *eum*](HEXAMETER.md#reading-the-latin-benchmarks)
  and compare any changes on a separate Latin verse author. Keep both
  readings of *Troia* available for review at Aeneid 1.249. Seek more
  independently marked Greek pauses beyond the seven printed examples.

### Taken on next

26 December 2026. Others please choose something else.

Branch `claude/youthful-cerf-0louc6`, the one corpus of author, work, language, source and edition:

- Extend the `speaker` layer to quotations in Athenaeus. Check the remaining
  Plato and GLAUx dialogues for speaker names embedded in the text.

Branch `claude/amazing-darwin-j4gmep`, points for Hebrew and Arabic (item 22):

- **FD-30**. Decide whether to retain both Hebrew models for the Bible using
  the five-book comparison in [history](HISTORY.md).
- **FD-32**. Train on the pointed works of Project Ben-Yehuda (DIA-06 in
  CrispEmbed). Hold out the seven sample texts and compare first-choice accuracy
  against the 81% rules baseline. Focus on choosing between known forms.
- **More Hebrew from Sefaria**: the commentaries on the Talmud that number their comments and not the lines (Rashba, Ritva,
  Ramban, Rabbeinu Chananel, Maharsha, Tosafot Rid, Rosh), as texts to read by themselves; or find the line by the words that each
  comment begins with. Check the licence of each file. `sefaria-vocalized` has eight single books of commentaries that are now in
  `bible-commentaries` as a whole; its owner may want to drop them.
- **Medieval Hebrew poets**: the dump of Project Ben-Yehuda has 10,687 more works by authors who died by 1925, among them
  Shmuel ha-Nagid, Ibn Gabirol, Judah Halevi and the Ibn Ezras. Most are single poems after modern scholarly editions. Join
  them to one text for each author, after checking the rights of the editions.

Branch `claude/inspiring-keller-2jkkp9`:

- Item 11: further Latin from Wikisource after Migne. Next: compare the *Glossa ordinaria* there (volumes 113 and 114, under the name of Anselm of Laon,
  5.7 MB) with the notes of our Vulgate, which are the same work, and take it as a text of its own if it has more. Then the letters of the popes from Zacharias to Clement III (volumes 89 to 204; Nicholas I,
  John VIII, Gregory VII, Urban II, Paschal II, Eugene III, Adrian IV), Innocent III (*De contemptu mundi*, *De missarum mysteriis*, *De quadripartita
  specie nuptiarum*, on the penitential psalms, the register on the empire), Eckbert of Schönau against the Cathars, Bernard of Cluny and Simon Aurea Capra. Most
  are later than the collection of Carolingian writers says, so they need one of their own. Then the councils of Spain and the *Missale mixtum*.
  Up to volume 80 or so, Open Greek and Latin (`opp-lat1`) has Migne already. Most writers of the 11th and 12th centuries
  (Peter Damian, Rupert of Deutz, Honorius, Hildegard, John of Salisbury, William of Saint-Thierry) are not on Wikisource and need another source, whose terms must be looked at first.

### Backlog

1. **TUSTEP**. Verify Greek, Hebrew, Arabic, Coptic and Syriac imports and
   footnotes against real files.
2. **App releases**. Obtain signing certificates, test on iOS, Android, macOS
   and Windows devices, prepare store metadata and submit builds. Decide whether
   Apple builds may offer optional downloads of share-alike and noncommercial
   texts from `cstr/crispfolio-sources` through Settings.
3. **Big downloads on phones**. Measure download time and peak memory for the
   17 MB `wlc` pack. Compare with the desktop browser baseline of 3 s and 220 MB.
6. **Translations**: run `packages/folio_tools/tool/compare_translations.dart` to compare live
   services and models on texts with a printed translation, with the checks for doubts and chrF as
   measure.
7. **Search by meaning**. Generate and publish semantic search indexes for more Bible editions
   using `tool/publish_assets.py` and `cstr/crispfolio-sources`.
8. **Native engines in the app**: build for iOS on a Mac (`native/build.sh ios`) and try it; Windows and
   macOS too. Faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
11. **Collections**: upload the 30 packs of `patrologia-graeca` with the columns of Migne, which `tool/corrected.dart` makes, and
   offer them (`claude/sweet-newton-v8q165`; waits for the owner's yes).
   - **LAT-3**. Check the divisions and Latin of each additional Wikisource work
     in `tool/migne_carolingian.json` before importing it with `importMigne`.
     Publish cleared packs to `cstr/crispfolio-sources`.
15. **More authors and editions**
    - Reprocess the Seville images of volume 2, part 2 of Cusanus’s 1514 *Opera*
      (Archive.org `ARes38417`). Find a scan of the *Excitationes*. Locate open
      transcriptions for further Cusanus editions, Baumgarten and Drey.
    - Review the *Summa Halensis* CC BY-NC-ND notice and other held-back works
      before inclusion. Extract the large BKV *Summa* editions and clean the OCR
      before producing packs.
    - Review the recent editions behind Vetera Novis texts against the life-plus-70
      criterion in `tool/hf_clearance.json`. Check Dodds’ Proclus, Gauthier’s Aquinas,
      the Grottaferrata Lombard, Staats’ *Great Letter* and d’Alverny’s sermon.
    - Assess replacing fixed app addresses with `catalog/variants.jsonl`. Check
      Greek and Hebrew font issues against `CrispStrobe/crisp-diacritics/PLAN.md`.
    - Find openly licensed alternatives for restricted Ghazali texts, vocalized
      hadith and OpenITI material. Review additional Hebrew sources individually.
17. **Word analysis and morphology**
    - Convert `la_core_web_trf` via `tool/grecy_transformer.py` and
      `chcaa/grc_odycy_joint_trf` (474 MB) for store-safe parsing. Compare
      accuracy and memory use with the smaller Latin and Greek models.
    - **Arabic**. Use the [classical ranking pilot](../tool/arabic_camelbert/README.md)
      to evaluate
      [CAMeLBERT-CA](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca)
      (Apache-2.0) as the encoder of a candidate ranker that can score clitics,
      lemma and inflection separately. Compare against the current context model
      on manually checked prose before changing the reader’s ranking. Use
      [CA-POS-MSA](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca-pos-msa)
      as a soft part-of-speech signal. Feed the encoder unvocalized context and
      retain vowel signs and clitic boundaries in candidate features. Check source
      terms separately before using Quranic morphology in training.
    - Find permissively licensed neural analysers for Persian, Syriac and Coptic.
18. **Greek model licensing**. Obtain explicit permission for LOGION pre-training
    weights or retrain before distributing a permissive transformer.
19. **Greek corpora**. Clear each layer of the Open Greek Corpus (81.9M tokens)
    before import.
20. **Models for Greek and Latin** (each needs converting to our engine and
    checking against test texts): Logion BERT (subject to item 18), SPhilBERTa, GreTa, SHLM-GRC-EN
    and Stanford Stanza GRC (Apache-2.0), the Dilemma lemmatizer (MIT, 4.2M
    parameters, ONNX) and Morpheus/ikelos (MPL-2.0).
    - **Names in Arabic, Hebrew and Latin without capitals**: `NameTagger` reads any RoBERTa
      or XLM-RoBERTa model that names classes. Look for one with an open licence.
    - **Greek with Portuguese**: `UGARIT/grc-por-alignment-v3` is trained for this pair,
      but states no licence. Ask its authors.
    - **Modern languages**. Benchmark awesome-align on short German and English texts.
    - **Hebrew**. Test gap filling on unpointed text. Compare a model trained on
      `Clear-Bible/Alignments` against the 8–9% error baseline on unseen books.
21. **Greek morphology engines**. Evaluate a Dart port of `cruncher` and ikelos
    from `perseids-tools/morpheus` and `jmyerston/ikelos` (MPL-2.0). Test selecting
    analyses from predicted grammatical features. Assess the MIT accentuation,
    inflection and syllabification libraries and the remaining greCy 3.8.2
    lemmatizer, `_lg` models and `grc_perseus_sm` for the non-store edition.
22. **Diacritics**. Test FD-3 and FD-6 with models on a real phone. Check that
    Hebrew, Arabic and Greek base letters survive and added marks retain their
    provenance. Follow [DIA-01 to DIA-10](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/diacritics.md)
    one branch at a time.
23. **Scholarly reading and comparison**
    - **Word alignment for `ar ↔ de` / `he ↔ de` / modern pairs**: convert & benchmark multilingual
      neural aligners (`awesome-align` Apache-2.0 / `multilingual-e5` SimAlign MIT) per language
      pair (`grc-en`, `grc-de`, `la-de`, `ar-de`, `ar-en`, `hbo-de`) against gold alignments.
    - Generate complete paradigms using the engines in items 17 and 21 and
      distinguish hypothetical forms from those attested in the text.
    - Reduce conflicting root guesses on weak roots and attached particles.
      Reserve whole suras for validation, report abstentions and compare with
      the [baseline](READING_BENCHMARKS.md#quran-root-estimates) on identical inputs.
    - Verify redistribution terms and verse boundaries for each candidate
      Quran morphology dataset and tafsir edition before publishing it.
24. **Aristotle**. Add German translations from public-domain editions and archive
    scans. Align English and German paragraphs within Bekker columns and add
    citations for the remaining minor works.
25. **DID-02**. Measure word usage lookup time and verify the
    [word detail layouts](READING_BENCHMARKS.md#reader-checks) on a physical tablet.
    Review the [classical tools directory](https://didaskalia.app/tools/) for
    local reading workflows. Check code, data and model licences independently.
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
    - **MED-05/06**. Collate the Leuven transition between Francis of Marchia I,
      qq. 53–54 against the published list. Identify the Ghent leaves against
      Bonaventure before attaching them to a book. Compare Berthold 8D with the
      Regensburg discussion and the evidence for Cusa’s knowledge of the work.
      Keep the two transmission paths distinct.
    - Collate the anonymous incipit and explicit in Clm 13501 (scan 28) and
      Ansbach Ms. lat. 62 (scan 7). Identify the questions and check edition
      coverage. Compare Cod. Cus. 96 f. 105rb with Albert’s Dionysian tradition.
    - **MED-13/14**. Run `python tool/mirror_medieval_latin.py --output <dataset>`
      before rebuilding the HF catalogue.
    - **MED-15/16**. Check the remaining [Albert volumes](MED_ALBERT.md) against
      scans and resolve attribution before promoting sections to works.
    - **MED-05/06**. Expand bulk rights-cleared witness acquisition outside Git from the
      [acquisition inventory](MEDIEVAL_ACQUISITION.md), recording licence and stable address for
      each scan, and confirm outstanding terms with GW, ISTC and CHeST.
    - **MED-11**. Run the existing CER/WER harness against held-out real manuscript/early-print
      transcriptions and publish script-specific scores with model and rights provenance.

27. **OCR and contributions, phase 2b**
    - Qualify the [six Lector aliases](LECTOR.md) with fresh caches and offline
      reuse using the [downloader fix](https://github.com/CrispStrobe/CrispEmbed/commit/3ab2ee0e7564c458fb1b38dcf171792e8b579608).
      Check model access gates and native builds on each packaged target.
    - Deploy `server/` to `crispstro.be` with OAuth callback routes.
    - Add downloadable GGUF OCR entries and an optional `tesseract.js` web
      worker loaded on demand.
    - Add a 1:1 active-line magnifier to `FolioScanView` and report character
      error rates on fixed historical scans for `latin`, `grc`, `fraktur`,
      `hbo` and `ar`.
