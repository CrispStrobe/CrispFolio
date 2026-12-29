# Field checklists

Use the [root plan](../PLAN.md) for priorities. Move completed work to [history](HISTORY.md).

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
- **GRC-OCR-4**. The Hexapla (volumes 15, 16 and 16.2) has legible scans, `migne-patrologiae-cursus-completus-series-graeca-t.-15-1857`,
  `…-16.1-1862` and `…-16.2-1863`: about 82 to 84 % of the long Greek words are known, but the tables come out of order. Write a reader
  for the tables: verse, Hebrew, Aquila, Symmachus, Septuagint, Theodotion.
- **GRC-OCR-6**. Check the [opening lines below tables of contents](GREEK_OCR.md#what-becomes-of-it) against the scans in both languages.
  The Latin packs need no new edition for the newer column detection: volumes 65 and 149 gained 0.07 % known words (2026-12-28).

### Local transcription of old print

- **Eynollah and corrected lines**. After CrispEmbed's pull request 391 is merged, raise the pinned
  revision in `native/build.sh` to it and check the size of the libraries. Until then both work
  only with a library of one's own.

### Next verification

- **DID-05A–C**. Measure [compact dictionary loading](HEXAMETER.md#latin-dictionary-and-frequency-audit)
  on a tablet before enabling learned votes. Seek independently marked
  pauses outside Vergil. Extend the [quotation checks](HEXAMETER.md#homeric-lines-embedded-in-plato)
  to fragments and adaptations. Retain the
  standard tie order given the losses with frequency ranking.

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

- Match new Arabic, Hebrew and early modern works to existing editions.

- Prepare reviewed expansion layers for early prints, keeping the diplomatic text and linking each expansion to its source.

### Hebrew and Arabic pointing

- **FD-32** Measure errors in choosing between known vocalizations. Medieval verse is the weakest kind of Hebrew, with
  [73 % of the words right](DESIGN.md#points-and-accents), and more context alone does not help it. Look for pointed verse with a clear licence to teach the model.
- **Sefaria** Find a free text of chapters 1–186 of *Mishnah Berurah*, and
  the sections of *Darkhei Moshe* on *Choshen Mishpat*, where most comments
  have no mark.
- ***Maggid Mishneh*, Ra'avad and *Lechem Mishneh*** Find editions with a clear licence that are complete. Hebrew Wikisource has only
  some chapters of the first, which the library offers, and 12 of the last. Its Ra'avad is from Sefaria, so after Torat Emet.
- **More about the texts from Arabic Wikisource** (`tool/arabic_wikisource.py`). Find editions free for all uses for books 29 to 40 of the *Iḥyāʾ* (the whole work is here from OpenITI, not for commercial use), books 2, 4 and 5 of the *Canon*, and *Kitāb al-zahra* with its poems. Add the 900 words of Ibn Kathīr that only the single pages have.
  Name the printed editions behind the texts, where the page numbers or the wording show them.
- **Persian histories** that Wikisource has only in part: Narshakhi's *History of Bukhara*, *Jahangosha-ye Naderi*, *Nezam al-Tavarikh* and the Persian *Taqvim al-Tavarikh*. Find whole texts of old
  editions with a clear licence.
- **More from Greek Wikisource** (`tool/greek_wikisource.py`). Find when Pavlos Gratsiatos died, who translated Aristotle's *Parva naturalia*; whole and clean texts of Pallis' *Iliad*, Gryparis' *Seven against Thebes*,
  the *Erotokritos* from an old edition, and the first chapters of Psycharis' *Το ταξίδι μου*. Name the printed editions behind the texts.
- **More from Latin Wikisource** (`tool/latin_wikisource.py`). Find free editions of Aquinas *De unitate intellectus* and *De regno*, Boccaccio's *De mulieribus claris*, the second part of the
  *Epistolae obscurorum virorum*, Descartes' *Principia* in better form than in `scta`, and the decrees of Trent.
- **Songs from Hebrew Wikisource.** About 60 pointed songs for the Sabbath, feasts and weddings name no author or give no date. Find who wrote
  them, and add those that are free. `POEMS` in `tool/hebrew_wikisource.py` has the poems so far.
- **More from Hebrew Wikisource** (`tool/hebrew_wikisource.py`). Compare the Rashba on the Talmud, 180 chapters, with an old print; its edition
  is not known, and Meiri on Eruvin, Berakhot, Shevuot and Makkot likewise. Look for the edition of *Netzach Yisrael*.
  Find a better text of *Parashat Derakhim*, *Tur Bareket* and *Sefer Karnayim*: in the dump the first has errors from a scan, and the others lack words.
- **Byzantine authors that the library lacks**: Psellos' *Chronographia*, Skylitzes, Choniates' *History*, Eustathios on the capture of Thessaloniki, the
  *Chronicle of the Morea*, Machairas, and the lexicon of Hesychius. Greek Wikisource has them, but names no edition, and Hesychius there cites a papyrus published
  in 1927, so it is a modern edition. Read old ones anew instead: Sathas for Psellos (1874), the Bonn corpus for Skylitzes, Choniates and Eustathios, Schmidt for
  Hesychius (1858–1868), Schmitt for the *Chronicle* (1904).
- `tool/sefaria_library_works.json` has 508 of the 512 KB that a file may have. Give the next texts
  from Sefaria a list of their own.
- Check Rashba’s edition rights. Show the second series of Chatam Sofer on
  Chullin and Ketubot beside the tractate. Find better lines for *Haflaah*
  and *Chiddushei HaRim*, whose comments run over several paragraphs. Check for duplicate editions in
  the vocalized and biblical commentary collections.
- **Medieval Hebrew poets** Locate editions before 1931 of Shmuel ha-Nagid,
  Ibn Gabirol, Judah Halevi and Moses ibn Ezra. Check editions by Brody,
  Harkavy, Geiger and Luzzatto and evaluate Hebrew OCR on the scans.

### Translations of the Church Fathers

- **More English translations.** Check [Wikisource](SOURCES.md#ancient-and-medieval-works-in-english-wikisource)
  for Dewing's Procopius from 2027. Theophrastus' *On the Senses* is not there; the
  rest of Arrian's *Indica*, chapters 18 to 43, is only begun, in Vincent's translation.
  Look for proofread replacements for raw OCR such as Terry's *Sibylline Oracles*.
  Establish the translators' death dates for Mozley's Statius, which would add
  *Thebaid* 6 to 12, and for Averroes.
- **[Prints before 1701](SOURCES.md#english-translations-printed-before-1701).** Give North's Plutarch,
  Hobbes's Thucydides, Grimeston's Polybius and Norton's Calvin the chapters and sections of the originals, as was done
  for Suetonius. Then see which other books of the Text Creation Partnership are worth adding: Sylvester's Du Bartas,
  Rabelais, Agrippa's *Vanity of Sciences*, Bullinger, Luther on Galatians, Paracelsus, Comenius.
- **Philosophy and theology before 1901, next.** English originals (Hooker, Cudworth, Berkeley, Butler) from Early English Books and Project Gutenberg; Latin ones (Leibniz, Wolff).
  For the [French volumes](SOURCES.md#french-philosophy-and-theology-wikisource): Bayle's *Dictionnaire*, 7 of 16 volumes of which are proofread, needs its remarks and columns kept apart; look again in a later dump
  for the volumes that the volunteers have not finished. For the German volumes, find the 158 formulas that
  [the archive left empty](SOURCES.md#german-philosophy-and-theology-deutsches-textarchiv) in the scans.
- **German.** Bring in [more volumes of the *Bibliothek der Kirchenväter*](SOURCES.md#worth-adding) from their scans; seventy-four are in. Next come three books in roman type: the Syriac *Didascalia* (Johannes Flemming, 1904), the *Didache* with the two letters of Clement (Rudolf Knopf, 1920) and three works of Hippolytus from the Georgian (G. Nathanael Bonwetsch, 1904). Of the newer series, only volumes whose translator is known to have died before 1956.
  Label machine readings, review common errors such as `mebr` for `mehr`,
  separate notes and running heads, and export chapters to TEI. Check
  translator dates and pair church histories and councils with their Greek texts (ECC-02).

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
    - Independent panes with scroll-end synchronization, bounded sentence
      refinement, linked-word concordance and comparative TEI are implemented;
      extend the [Aristotle checks](ARISTOTLE_EDITIONS.md#independent-panes-sentence-proposals-and-lexical-evidence)
      to more independent reviewed pairs. Use the existing word confidence,
      correction, collation and citation features rather than duplicating them.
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

### HAFEZ-PD-01 · Independent print witnesses

- Preserve the existing Perseus Clarke/Hammer TEI and credits as CC BY-SA 3.0 US (Tier B), including the work-level origin links. The collection has mixed rights.
- Done: both Toronto Clarke OCR files have been verified and registered at HF revision `ae8627801277c4f4b55cc5edad6aaea3f4c880cc` as separate Tier A raw OCR variants with unique passage IDs, not HQ, proofread or verse-aligned. See the source audit and History.
- Find an independently rights-cleared complete Hammer-Purgstall 1812–13 scan, improve Fraktur OCR independently, and audit sample page/poem boundaries before adding a full Tier A reading. The current [source audit](../tool/hafez_independent_ocr.json) lists restricted, incomplete or low-quality candidates.
  - New possible source: Harvard v1 [hvd.hxkeqk](https://hdl.handle.net/2027/hvd.hxkeqk) and v2 [hvd.hxjhs9](https://hdl.handle.net/2027/hvd.hxjhs9), identified in the [Wikisource bibliography](https://de.wikisource.org/wiki/Joseph_von_Hammer-Purgstall). HathiTrust’s [updated download policy](https://hathitrust.atlassian.net/wiki/spaces/GS/pages/2387247137) says Harvard/Google public-domain material contributed through 2025-03-24 is cleared for open access and distribution. The [Harvard/IDI public metadata](https://huggingface.co/datasets/institutional/institutional-books-hl-metadata), queried by exact uppercase barcodes HXKEQK and HXJHS9 on 2026-12-28, independently identifies both handles, title and dates, 522 and 786 pages, both HathiTrust rights code `pd` with reason `bib` checked 2025-05-13, and source OCR scores 89 and 21 (not independently measured character accuracy). This corroborates public-domain metadata as of that check. The live item records and guest download terms could not be inspected (HTTP 403 and security verification); the contribution date and current item notices remain unverified. Confirm those before acquiring; do not use the [separately restricted Harvard/IDI OCR dataset](https://huggingface.co/datasets/institutional/institutional-books-hl), whose early-access terms prohibit redistribution. If both are cleared, compare at least eight varied pages against independent diplomatic transcriptions with the Fraktur pipeline before bulk OCR. Keep the German Tier A reading on hold until qualified.

### AR-LEX-17/19 · Offline compact Arabic lexical service

- Done: independently licensed ChainBank 1.3 and Arabic WordNet 4.1 CRLEX2 packs, pinned HF publication, verified desktop installation/lookup and native/Dart interoperability. [Source and usage audit](ARABIC-LEXICAL-SOURCES.md); [detailed lanes and receipts](../PLAN.md). Keep historical definitions and AI-assisted material distinct.
- Next: use the existing dictionary and word-detail reader UI with source-scoped paginated results, native and browser storage adapters, explicit install/remove controls, ABI-4 principal forms and evidenced maṣdar candidates, cited examples and independent Classical/MSA panels. Full Flutter/device tests before claiming GUI parity.
