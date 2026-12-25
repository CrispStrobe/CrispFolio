# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. The same for footnotes, which
   are read as the manual describes them.
2. **App releases**: build and try on real iOS, Android, macOS and Windows
   devices; then store entries and signing.
3. **Big downloads on phones**: try `wlc` on real phones. It comes as a finished pack of 17 MB now;
   a browser on a computer needs 3 seconds and 220 MB of memory for it.
6. **Translations**: run `packages/folio_tools/tool/compare_translations.dart` to compare live
   services and models on texts with a printed translation, with the checks for doubts and chrF as
   measure.
7. **Search by meaning**: finished directions for more Bibles than the nine there are would take
   the site (some 800 MB) close to the 1 GB that GitHub Pages allows, so they need another place.
8. **Native engines in the app**: build for iOS on a Mac (`native/build.sh ios`) and try it; Windows and
   macOS too. Faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
11. **Collections**: the columns of Migne for the Patrologia Graeca, which is cited by page and
   line of the scans.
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
    - **FD-3 and FD-6, with models**: done but for two files, which have to be uploaded:
      `older-hebrew-points-q8_0.gguf` to
      [cstr/older-hebrew-points-GGUF](https://huggingface.co/cstr/older-hebrew-points-GGUF) and
      `ancient-greek-accents-q8_0.gguf` to
      [cstr/ancient-greek-accents-GGUF](https://huggingface.co/cstr/ancient-greek-accents-GGUF).
      After that, their addresses in `markModels` name a commit instead of `main`. Not tried on a
      real phone yet.
    - **FD-7, fewer doubts without case endings** (claimed): readings that differ only there are
      still listed apart, and the share of each is for the word with its ending. Together they
      would be surer.
23. **Manuscript transcription (HTR)** for medieval codices such as `manuscripta.at` (Latin,
    Middle High and Early New High German, plus Ancient Greek, Hebrew, Arabic, Syriac and Persian).
    Default output is strictly diplomatic so the transcribed source is never normalised; abbreviation
    expansion and post-correction live in an optional separate layer with provenance. Models and C++
    ports belong in CrispEmbed (`HTR-01` `kraken-ppocrv6-{tiny,small,medium}` Apache-2.0, `HTR-02`
    `LaMOP/TrOCR_Manicule_2026_Latin_Medieval` and `tridis_v2_HTR_historical_manuscripts` MIT,
    `HTR-03` `kraken-blla-base` Apache-2.0 baseline/region segmenter, `HTR-04`
    `ENC-PSL/Medusa0.2Line-4B` CC-BY-4.0 on Qwen3.5-4B; avoid `stanford-oval/churro-3B`, whose
    Qwen Research License is non-commercial). One lane at a time, each a branch of its own:
    - **FH-3a, Deterministic diplomatic → edition expansion and orthography QA screens**: rule-based
      abbreviation expansion (`abbreviations.tsv`), reviewed house spelling maps with `KEEP` rows
      and change logs (`spelling-map.tsv`), mechanical orthography/transcription screens (`folio screen`:
      unexpanded abbreviation marks, long-s, ligatures, stray scripts, hyphen seams), and intra-text
      spelling-variant candidate discovery, writing a provenance-tagged edition layer without an LLM.
    - **FH-3, High-accuracy local models and optional expansion layer** (after CrispEmbed
      `HTR-02` + `HTR-04`): support `Medusa0.2Line-4B`, medieval TrOCR, and optional
      `--redo=doubtful` / `folio expand` (BYOK LLM/VLM or semi-diplomatic TrOCR) as a separate
      provenance-tagged layer linked to the diplomatic text.
24. **Editorial QA, citations and collation** (inspired by Vetera Novis / Exscriptor; one lane at a
    time, each a branch of its own):
    - **CIT-1, Inline citation parser and "Who cites whom" backlinks** (claimed): parse explicit
      biblical and canonical classical/scholastic citations (`Rom. 5, 12`, `I q. 14 a. 13`,
      `Arist. Metaph. IV 2`, etc.) into verified cross-pack links (only resolving targets present in
      the library and respecting attribution context), with outgoing citations and incoming backlinks
      ("cited by") exposed via `folio citations` (CLI + MCP).
    - **CIT-2, Citation links and explorer in the app** (after `CIT-1`): clickable inline citations
      and "cited by" panel in the Flutter reader.
    - **COL-1, General two-witness word collation**: anchor-based word collation (`folio collate`,
      CLI + MCP) comparing any two transcriptions or editions of a work to flag omissions,
      insertions, substitutions, and quotation-mark/bracket mismatches in an auditable JSON report.
