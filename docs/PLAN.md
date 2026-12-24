# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. The same for footnotes, which
   are read as the manual describes them.
2. **App releases**: build and try on real iOS, Android, macOS and Windows
   devices; then store entries and signing.
3. **Big downloads on phones**: measure memory and time for `wlc` (84 MB
   source; a browser on a computer takes 20 seconds). If it is too much, publish finished
   packs for download.
4. **App languages**: a third language needs files like those in `app/lib/words`.
6. **Translations**: compare services and models on texts with a printed translation, with the
   checks for doubts as measure.
7. **Search by meaning**: finished directions for the public domain Bibles as a download,
   since a Bible takes 15 to 40 minutes on a computer. Better results for topics of one or
   two words.
8. **Native engines in the app**: `native/build.sh` for iOS and Windows, the libraries in the
   Xcode project for macOS, and faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
11. **Collections**: the columns of Migne for the Patrologia Graeca, which is cited by page and
   line of the scans.
12. **Variants**: the transcriptions of single manuscripts from Münster beside the text. Their
    readings are shown already (`folio manuscripts`), for the books that Münster has them for.
15. **More authors**: Cusanus, Baumgarten and Drey. Needs open transcriptions;
   for Baumgarten and Drey we have found only scans.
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
    - **FD-3, with models** (after `DIA-02` and `DIA-03`): Ichkil for Arabic and Nakdimon for modern
      Hebrew, through CrispEmbed on computers and Android. The same GGUF files in Dart for browsers,
      with the same results. Words that FD-1 knows for certain stay as they are.
    - **FD-5a, Arabic case endings (core, CLI)** (claimed): a switch that hides the endings of cases
      and moods (`withoutArabicCaseEndings`, `caseEndings` parameter, `--case-endings=no`), also in
      Latin letters. Export with marks and their transliteration are done, in the app as well: see
      HISTORY.md. The parameter `marks` of `shownWord`, `transliteration` and `exportText` is there.
    - **FD-5b, the same in the app** (after FD-5a): the switch in the reader and on the export page.
    - **FD-6, our own models** (after `DIA-04` to `DIA-06`): Biblical and rabbinic Hebrew and Greek.
      The models that exist fail on the Bible: 58 % of the words right, where the texts we
      have give 66 %.
23. **Manuscript transcription (HTR)** for medieval codices such as `manuscripta.at` (Latin,
    Middle High and Early New High German, plus Ancient Greek, Hebrew, Arabic, Syriac and Persian).
    Default output is strictly diplomatic so the transcribed source is never normalised; abbreviation
    expansion and post-correction live in an optional separate layer with provenance. Models and C++
    ports belong in CrispEmbed (`HTR-01` `kraken-ppocrv6-{tiny,small,medium}` Apache-2.0, `HTR-02`
    `LaMOP/TrOCR_Manicule_2026_Latin_Medieval` and `tridis_v2_HTR_historical_manuscripts` MIT,
    `HTR-03` `kraken-blla-base` Apache-2.0 baseline/region segmenter, `HTR-04`
    `ENC-PSL/Medusa0.2Line-4B` CC-BY-4.0 on Qwen3.5-4B; avoid `stanford-oval/churro-3B`, whose
    Qwen Research License is non-commercial). One lane at a time, each a branch of its own:
    - **FH-0, Benchmark harness** (claimed): reproducible Python harness (`tool/htr_benchmark.py`)
      evaluating `kraken-blla-base` with `kraken-ppocrv6`, medieval TrOCR, `Medusa0.2Line-4B` and
      optional BYOK LLM expansion on Split A (ÖNB Cod. 4135 & 4680, Zenodo `14524944`, CC-BY-4.0,
      in-domain sanity check) and Split B (held-out `manuscripta.at` IIIF codices, zero leakage).
    - **FH-1, ALTO/PAGE XML and IIIF importers**: parse ALTO v4 and PAGE XML transcriptions
      (folio/column/line references such as `12ra.1`, marginalia as notes, line coordinates and
      provenance) and IIIF Presentation v2/v3 manifests (`manuscripta.at/diglit/iiif/...`, ÖNB,
      e-codices, Gallica, BSB, VatLib) in `folio_import` and `CorpusImport`.
    - **FH-2, Native CrispEmbed HTR bridge and `folio transcribe`** (after `FH-1` and CrispEmbed
      `HTR-01` + `HTR-03`): export BLLA and OCR/PP-OCRv6 symbols in `native/crispembed.cmake`, bind
      them in a cancellable native worker isolate, and add resumable `folio transcribe` writing
      diplomatic packs with per-line confidence/doubt annotations and provenance.
    - **FH-3, High-accuracy local models and optional expansion layer** (after `FH-2` and CrispEmbed
      `HTR-02` + `HTR-04`): support `Medusa0.2Line-4B` and optional `--redo=doubtful` / `folio expand`
      (BYOK LLM/VLM or semi-diplomatic TrOCR) as a separate provenance-tagged layer linked to the
      diplomatic text.
    - **FH-4, Folio image viewer in the app** (after `FH-1` and `FH-2`): side-by-side folio scan
      and diplomatic/expanded text view in the Flutter reader with line-polygon highlighting and
      doubt inspection.
