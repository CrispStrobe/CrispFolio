# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

GitHub gives this account few runners, and the queue is shared by all its repositories. So open a pull request as a
draft while you still push to it: checks begin when it is marked as ready. `main` is checked once a day.

### Reader checks

- Measure peak browser memory for a whole-book UGARIT alignment on desktop
  and a complete Lisān article translation on a phone.
- Verify any full English or German Lisān edition against a redistributable
  source and its license before offering it as an alternative to machine translation.

### Desktop study verification

- Check the signed desktop package with a missing helper, a missing model,
  a successful offline prediction and removal. Repeat with the optional
  Greek and Hebrew models and verify the displayed model ID.
- Extend the [Arabic check](READING_BENCHMARKS.md#arabic-passage-predictions)
  to non-opening verses and other genres. Review clitic splits separately
  before comparing whole-word predictions with segment-level tags.

### Historical OCR and release checks

**DREY-01 — Compare the two Drey scans**

- Retry [UB Tübingen Gd 37](https://opendigi.ub.uni-tuebingen.de/opendigi/drey1819)
  from a network that can reach the OpenDigi service.
- Compare printed pages 111, 121 and 131 with the Internet Archive scans at
  full resolution. Include 100, 125 and 149 where available. Record dimensions,
  crop, skew, contrast and errors from the same OCR pipeline.
- Document the comparison and migrate the scan manifest if the alternative
  improves the transcription.

**DREY-02 — Complete and publish the Drey transcription (1819, PD)**

- Verify front matter, printed pages 1–255 and every quire against the
  265 available canvases. Run the [pagination preflight](HISTORICAL_OCR_BATCH.md)
  before extending the manifest. Record any gaps explicitly.
- Preserve the existing samples. Keep full-resolution scans, pass captures
  and generated packs outside Git. Record image, leaf and printed page for
  every scan.
- Estimate cost and runtime before completing the batch. Use the Fraktur
  checks, inspect outliers and sample the draft and reviewed text against
  the page images. Regenerate TEI, ALTO, the pack and its manifest.
- If the rights review permits inclusion, add the edition to the catalogue
  with attribution, model provenance and the extent of human review.

**OCR-LLM-02 — Verify the transcription pipeline**

- Check both passes on desktop and web with an authorized service key.
  Verify the diplomatic text, errors, progress, saved model selection and
  distribution restrictions in Proofread.
- Exercise truncated and nested JSON, missing review and long-s handling in
  the Dart and Python tools. Compare their outputs over the same 50 pages.
- Measure resumability and throughput over 265 pages before enabling
  parallel requests. Compare Lector Q4_K with Q8 on a machine with headroom.
  Evaluate Medusa separately on handwritten lines.

**Release checks**

- After the next release, compare the deployed version, Git hash and commit
  in `version.json` with the About page and the intended release revision.

### Classical Arabic vocalized sources

- Follow the [remaining acquisition and rights checks](ARABIC_VOCALIZED.md).
  Verify source editions and transcriptions for historical prose. Exclude
  machine-generated vowel labels and flag overlap with evaluation data.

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
- **GRC-OCR-2**. Read the 39 volumes in `tool/greek/volumes.json`: 1.26 million lines, longest first. The cloud session of
  `claude/sweet-newton-v8q165` reads the shortest ones meanwhile, as long as its machine lives.
- **GRC-OCR-3**. Make the packs `migne-graeca.<volume>.grc` and check each.
- **GRC-OCR-4**. For each batch, after the owner's yes: upload, catalogue, notes and SOURCES.md, deploy. The scan of 15 cannot be read.
- **GRC-OCR-5**. The words of the Greek and Latin columns are linked ([how](DESIGN.md#collections)). Next: learn the words again when
  more volumes are read (`word_pairs.dart`), and try whether lemmas instead of the first six letters link more than a third
  of them. Compare with the figures there.
  With lemmas, a tap on a Greek word could also show how Migne's translators mostly render it (`λόγος`: verbum, sermo, ratio).
- **GRC-OCR-6**. With the next batch, replace the packs of volumes 10, 19, 131 and 143: they lack the first lines of books that begin below a
  page of contents, which are read now. The Latin packs lack them, too, and would have to be made again.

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

### Corpus identity and attribution

- Identify the remaining anonymous quotations in Athenaeus and extend
  speaker attribution to Gellius, Macrobius, Plato and GLAUx.
- Match new Arabic, Hebrew and early modern works to existing editions.
  Check the four charter volumes for remnants of inline note markers.

- Prepare reviewed expansion layers for early prints, keeping the diplomatic text and linking each expansion to its source.

### Hebrew and Arabic pointing

- **FD-32** Compare sentence-level context with the third Hebrew model on
  held-out works. Measure errors in choosing between known vocalizations.
- **Sefaria** Review the *Halachot* of the Rosh and commentaries on the Rif
  as standalone texts. Check the rights for Rashba and test linking quotes
  introduced by ד״ה to Rashi and Tosafot. Check for duplicate editions in
  the vocalized and biblical commentary collections.
- **Medieval Hebrew poets** Locate editions before 1931 of Shmuel ha-Nagid,
  Ibn Gabirol, Judah Halevi and Moses ibn Ezra. Check editions by Brody,
  Harkavy, Geiger and Luzzatto and evaluate Hebrew OCR on the scans.

### Persian texts

- Put translations beside the works of the [Persian Digital Library](SOURCES.md#persian-digital-library): Whinfield for the
  *Masnavi*, Arnold for the *Golestan*, Bell for Hafez. Their numbers of the couplets
  can differ from ours.
- The *Conference of the Birds*, Khayyam, Saadi's divan and the prose of the *Golestan* are not in that library. Look for them elsewhere.

### Translations of the Church Fathers

- **More English translations.** [Schaff's volumes](SOURCES.md#church-fathers-in-english) and [127 older ones](SOURCES.md#early-christian-and-jewish-writings-in-english)
  and [118 ancient and medieval works from Wikisource](SOURCES.md#ancient-and-medieval-works-in-english-wikisource) are in, and [226 in French](SOURCES.md#ancient-and-medieval-works-in-french-wikisource). Next from Wikisource: Arrian's *Periplus* and *Indica*, Theophrastus
  *On the Senses*, Procopius from 2027 on, and texts proofread against the page that could replace ours that only a program has read, such as Terry's *Sibylline Oracles*. Booth's Diodorus
  is there only in part. Statius and Averroes wait until we know when their translators died.
- **German.** The *Bibliothek der Kirchenväter* in Fribourg has over a thousand works, under the numbers of the *Clavis*. We read its text pages as slowly as its
  `robots.txt` asks, ten seconds a page, and make TEI of them. Only translations whose translators died before 1956 ([terms](SOURCES.md#worth-adding)). Afterwards the German Wikisource.
  Greek originals beside translations of church histories and councils are also ECC-02.
- `dividedAlike` only asks for the same numbers and a similar total. It could also ask whether long passages stand beside long ones, so that an edition with
  shifted numbers is divided anew. Verse and texts with even sections need care.
- **Lines beside groups of lines.** The Greek plays are divided by single lines, the translations of Swanwick, Plumptre and Way by tens. Line 37 belongs
  to the passage 30, but `alongside` finds only equal numbers, so the texts are matched by sentences. The numbers would be surer, for Homer and Seneca too.

### States of a text

The model, the import and the reading of each state are there ([DESIGN.md](DESIGN.md#states-of-a-text)). Next, in this order:

1. Let readers say which reading arose from which, in the app and with `folio reading`, so that the family of the witnesses follows from their own judgement.
2. Read the readings of a whole table (collations in spreadsheets, CollateX) into a text.

The importer does not read `lacunaStart`, `witEnd`, `delSpan` and transpositions yet. For the OCP, it does not
record which witnesses agree with the text.

### Latin sources

- Seek editions with usable licences for Peter Damian, Rupert of Deutz, Honorius,
  Hildegard, John of Salisbury and William of Saint-Thierry.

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
11. **Collections**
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
    - Benchmark the selectable awesome-align and SimAlign methods against gold
      alignments for `grc-en`, `grc-de`, `la-de`, `ar-de`, `ar-en` and `hbo-de`.
      Compare the multilingual BERT results with multilingual E5 before
      recommending a default for additional pairs.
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
