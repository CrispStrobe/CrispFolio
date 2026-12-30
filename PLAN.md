# Roadmap

Active, scoped work ahead for CrispFolio.

- **Manual device & field checklists:** [`docs/PLAN.md`](docs/PLAN.md)
- **Completed milestones & archived notes:** [`docs/HISTORY.md`](docs/HISTORY.md)
- **Edition registers & licences:** [`docs/SOURCES.md`](docs/SOURCES.md), [`docs/CORPUS_LICENCE_TIERS.md`](docs/CORPUS_LICENCE_TIERS.md)

> **Shared release & rights rules (apply to all corpus & model lanes below)**
> - **Tier A** (store-safe): PD, CC0, and permissive CC BY only (excludes NC, SA, GPL, ND).
> - **Tier B** (opt-in open builds only): open NC, SA, and GPL resources under their individual terms and notices.
> - **Excluded from both tiers:** ND, research-only, and unclear redistribution grants (keep external links/metadata only).
> - **Publication:** Preserve original bytes, record SHA-256 digests and attribution, publish cleared batches against the current HF parent without overwriting concurrent updates, independently read back and verify receipts before pinning reader URLs, and keep earlier pins intact.
> - **CI:** Prefer local verification and free runners; keep code CI consolidated and skip CI for data-only merges.

---

## 1. Releases, Web & Platform Packaging

- [ ] **REL-02** Release verification: run `python3 tool/web_release.py SITE --check COMMIT` and `node tool/reader_smoke.mjs SITE COMMIT` with full commit IDs per release; test first-use scan decoders and OCR languages offline, then retry interrupted installs on low-storage phones and check that only complete editions appear on the shelf.
- [ ] **REL-04** Repeat the profile upgrade with published Hebrew grammar, Kaufmann and early German editions in browser storage on a physical tablet. Check cold offline reopening and saved review settings.
- [ ] **App signing & store distribution:** Obtain signing certificates, test on physical iOS, Android, macOS, and Windows devices, prepare store metadata, and decide whether Apple builds may offer opt-in Tier B downloads from `cstr/crispfolio-sources` via Settings.
- [ ] **Companion server deployment:** Deploy `server/` to `crispstro.be` with OAuth callback routes.
- [ ] **Native engines & WebAssembly:** Build and verify native engines (`native/build.sh`) on iOS, macOS, and Windows; evaluate faster ARM arithmetic, browser relaxed SIMD on ARM, WebGPU, and models > 200 MB. After CrispEmbed PR 391 merges, bump the pinned revision in `native/build.sh` for Eynollah/corrected lines and check library sizes.
- [ ] **Phone download & memory baselines:** Measure download time and peak memory for the 17 MB `wlc` pack on real phones (desktop browser baseline: 3 s, 220 MB).
- [ ] **CAP-01 / CAP-02 / CAP-03** Model inventory & runtime checks: compare new upstream model releases on reviewed supported/experimental pairs; verify native vs. browser matchers and Arabic clitic-segmentation impact; measure memory, cancel/retry/removal, and exact byte-digest provenance across phone, desktop, and browser; measure vocalizer disagreements on reviewed Arabic/Hebrew passages and test multilingual semantic search & parallel retrieval ([desktop/memory checks](docs/PLAN.md#reader-checks)).
- [ ] **CI timing review:** Compare shared-runner durations before/after `tool/side_by_side.sh`, `tool/browser_tests.py`, and `tool/ci_checked.py`, keeping required checks on one runner.

---

## 2. Reader, Study & Parallel Alignment

### Parallel reading and Latin analysis

- [ ] Review the remaining [sentence gloss gaps](docs/LATIN_WORDS.md#sentence-glosses) for peoples and adjectives such as *Assyrius* and *Ægyptius*. Check *Levi* against *levi motu* in 2 Samuel 20:8 and the adjective examples in the Latin treebanks before adding a name hint.
- [ ] Evaluate richer dependency labels on texts with documented training exclusions. Compare governor choice separately from relation labels and inspect remaining abbreviation splits.
- [ ] Evaluate meanings within a single entry on unseen, independently sense-tagged passages. Check [biblical name hints](docs/LATIN_WORDS.md#biblical-names) on independently annotated passages, especially where common nouns share the same spelling. Check whether noun and adjective choices for *Iudaeus* and the plural cues for *maria* generalize beyond the Vulgate. Include coordinated personal names and punctuation variants in the next sample.
- [ ] Verify the installed native release on a clean device, including offline reuse of a downloaded model.
- [ ] Evaluate contextual quantity suggestions on independent prose outside D’Ooge. Review Greek names and variable final vowels separately. Preserve the shared-mark preview for ambiguous readings.
- [ ] Add and verify reader catalogue pins for the 144 historical author files once they are ready.

### Study Pane, Workspaces & Facsimiles

- [ ] **PANE-02** Check study headings, hidden-section recovery, focus and reorder announcements on physical screen readers. Audit citations, variants, chapter notes and the distinction between manual corrections, editorial readings and predictions on real editions in all five presets.
- [ ] **PAR-01** Verify passage restoration after changing font size and orientation on physical tablets. Evaluate word-level bookmarks inside very long paragraphs and independent positions for more than two panes.
- [ ] **PAR-02** Verify bidirectional word links after edition updates and reinstalls on physical devices. Check stale alignment warnings alongside EVD-01, EVD-02 and EVD-06.
- [ ] **FAC-01 / FAC-02** Facsimile & multi-display sync: verify printed page, folio side, and region offsets against independent facsimiles; keep OCR overlay corrections separate from sources; test linked pan/zoom across two physical displays (rotated scans, missing pages, low memory, fully offline).
- [ ] **MED-32** Verify citation links and highlighted scan regions against real IIIF v2/v3 manuscript manifests on physical displays.
- [ ] **MED-33** Combine lemma concordances with quotation and paraphrase search across editions. Review proposed parallels in scholastic corpora for evidence of dependence.
- [ ] **QA-01–QA-08 (live & physical tablet):** Repeat the eight core scholarly journeys against live published releases and physical tablets ([tablet checklist](docs/PLAN.md#scripture-study-on-a-physical-tablet)); offline fixtures are already automated in `app/test/qa_journeys_test.dart`.

### Scholarly Infrastructure (`SCH-03`–`10`)

- [ ] **SCH-03 (P0)** Verify philosophical term attestations against full installed editions and continue expanding specialized domain glossaries (24 reviewed cross-tradition concepts across Greek, Latin, Arabic, Judaeo-Arabic, and Hebrew in `pilotPhilosophicalTerms`).
- [ ] **SCH-04 (P0)** Assess replacing fixed app URLs with `catalog/variants.jsonl` and expand reviewed authority coverage across additional corpora.
- [ ] **SCH-05 (P1)** Extend held-out quotation evaluation to larger external commentary corpora with negative controls.
- [ ] **SCH-06 (P1)** Run shelfmark reconciliation against full live SCTA, DRCS, PiK, and Steinschneider catalogue dumps and review conflicting identifications (repository/fonds normalization for SCTA/DRCS/PiK/Steinschneider, `parseCatalogueWitnessJson`/`parseCatalogueWitnessTsv`, `reconcileCatalogueExports`, and `folio shelfmarks` JSON/TSV CLI/MCP support are shipped).
- [ ] **SCH-07 (P1)** Verify page-synchronized diplomatic/normalized offsets (`DiplomaticPageSync`, `folio diplomatic`) and reviewed expansion tables against full archival ALTO/early-print editions.
- [ ] **SCH-08 (P1)** Expand reviewed sense and primary-source citation annotations across installed historical dictionaries.
- [ ] **SCH-09 (P2)** Extend evaluation of transposition detection, `overlappingApparatus`, and `filterApparatus` on full external multi-witness medieval apparatus files (folded omission/addition comparison in `compareWitnessPassages`, witness-siglum filtering in `filterApparatus`, `summarizeApparatus`, and multi-witness overlap tests are shipped).
- [ ] **SCH-10 (P2)** Continue expanding reviewed reception registers across additional traditions and editions (24 reviewed citable links anchored to canonical `SCH-04` `work:` IDs in `pilotReceptionLinks`).

### Translation Evidence & Reusable Alignments (`EVD-01`–`06`, `ARI-03`–`07`)

- [ ] **EVD-01** Test multiword highlighting with screen readers, large type, and mixed scripts; verify alternative translations against decoder scores and flag omissions/additions only with independent evidence.
- [ ] **EVD-02** Verify alignment import, export, reinstallation and conflicting edits on physical devices.
- [x] **EVD-03** Shipped separate grammatical case-ending vs. visible final-mark measurement (`measureDiacriticEvidence`), editorial/generated/reviewed mark provenance (`markOriginOf`), and combined century/genre/author/transcription catalogue filters (`CatalogueEvidenceFilter`, `filterCatalogueEvidence`) in `packages/folio_core/lib/src/mark_evidence.dart` (tested in `mark_evidence_test.dart`).
- [ ] **EVD-05** Extend Arabic vocalization review to individual signs within scored letter clusters where supported, keeping original code points immutable and gating training exports on rights/consent.
- [ ] **EVD-06** Synchronize switchable original, vocalized, DIN 31635, historical Latin, modern, and machine translations with morphology, dictionaries, commentary, and variants across RTL/LTR toggles and narrow screens.
- [ ] **ARI-03** Obtain independent human reviews of projected Bekker positions across Aristotle works (exact, ±5/±10 words, omissions, abstentions).
- [ ] **ARI-04** Test continuous pane synchronization on physical devices, reconcile *Isagoge*, and extend independently reviewed pairs ([chapter checks](docs/ARISTOTLE_EDITIONS.md#chapter-anchored-parallel-reading-nicomachean-ethics)).
- [ ] **ARI-05** Benchmark bilingual concordance latency and peak memory in a large installed library.
- [ ] **ARI-06** Expand the [word alignment benchmarks](docs/ALIGNMENT_BENCHMARKS.md) with independently annotated Latin–English and Arabic–English passages and semantic spans. Compare awesome-align and SimAlign with mBERT and multilingual E5 on grc–en, grc–de, la–de, ar–de, ar–en, hbo–de and short de–en passages. Validate thresholds on held-out data before changing defaults or language support. Keep benchmark texts out of store assets.
  - Test longer works using bounded memory and overlapping windows. Measure whether the model rejects missing works and same-topic negatives. Freeze thresholds on separate development data before testing unseen translators.
  - Calibrate [hierarchical retrieval](docs/ARI06_HIERARCHICAL_RETRIEVAL.md) on independent short and partial passages with reviewed overlap annotations.
  - Test [pooled retrieval](docs/ARI06_POOLED_NULL_RETRIEVAL.md) with corroboration across independent readings by previously unseen translators. Extend the citation map and collect fine-grained span and omission annotations.
  - Collect independently annotated clauses with partial and absent matches. Test rejection of unmatched parent passages and tune short passages separately. Compare against the [full-window results](docs/ALIGNMENT_BENCHMARKS.md#ari-06--full-window-directional-coverage-and-complete-split-block-corroboration-dec-30).
  - Evaluate directional support over full windows, unrelated-candidate rejection, splits and merges on independently annotated spans from unseen Greek and English editions.
  - Require [exact individual-edge safety](docs/ALIGNMENT_BENCHMARKS.md#ari-06--exact-edge-safety-and-multi-view-residual-transfer-dec-30) (no newly introduced wrong edge or lost previous correct edge), not just aggregate or per-case counts. Two frozen residual policies failed overall; keep the positive Greek retrieval subset and exact-safe raw length transfer as research evidence only. Next test independent lexical/word-level or encoder corroboration against ambiguous residual parents and same-topic decoys, with untouched natural clause/span qualification.
  - [Lexical and E5-base corroboration](docs/ALIGNMENT_BENCHMARKS.md#ari-06--lexical-and-second-checkpoint-corroboration-dec-30): all four frozen policies failed full third-roster exact safety (checkpoint +20 correct/+1 new wrong); agreement of the separately frozen lexical/checkpoint rules passed a disjoint fourth roster (+1 Arabic–Latin Albumasar correct, 0 new wrong or lost correct). Keep research-only; obtain independently annotated natural clause/span gold and a differently trained multilingual checkpoint before reader promotion.
  - Obtain independent word and span annotations with natural omissions. Separate unknown, partial and absent matches in `tool/semantic_span_gold_eval.py`, freeze the development data and evaluate new works by unseen translators.
  - Test overlap detection on long historical units. Compare window-count calibration, contrasts and independent overlap anchors on Latin and Arabic texts. Measure incorrect links across gaps and wrong matches between unrelated works.
  - Integrate exact two-pass CSLS into an opt-in reader worker. Test memory and latency on physical devices, compare approximate retrieval to the exact baseline and recheck the two-encoder policy on historical sources.
  - Map the six candidate ALCorpus works to edition references. Develop partial 2-to-2 boundary matches, weak or terminal anchor recovery, Arabic diacritic normalization and short-span scoring. Reserve unseen natural splits and translators for confirmation.
  - Paired raw/normalized consensus passed 88 development and 99 new verse-boundary scenarios (+24/+13 correct, zero added wrong/absent edges over reciprocal). Short-clause bridges recovered two development and one fresh crossing but added three fresh false edges; keep disabled. Confirm consensus on independent scholarly translators and long Arabic–Latin units; investigate disjoint and internal-omission vetoes for short crossings, then reserve new actual boundary splits for validation.
  - [Short-window and normalization consensus replay](docs/ARI06_SHORT_BOUNDARY_CONSENSUS.md): 624 real untruncated windows; short bridge abstains on all five known cross edges, 432 strict-addition policies produce no safe recall gain, separate 288-policy weak replacement adds 3 correct/0 new wrong on development but 2 correct/1 new wrong on replay (despite lower net errors). No promotion. Next target missing geometric proposals, recover raw-occupied normalized candidates while preserving all correct links, and obtain genuinely independent natural boundary and omission gold before frozen qualification.
  - [Paired historical block transfer](docs/ARI06_PAIRED_HISTORICAL.md): seven newly tested Arabic–Latin works (60 independently checked structural units; 573 real untruncated windows). First frozen policy +26 correct/0 new wrong on 544 development scenarios but +16/+9 on 76 independent historical scenarios; stricter exact reciprocal-window policy +28/0 on 620 examined scenarios but +4/+3 on 54 entirely new confirmation scenarios. Conservative no-op; both candidates rejected, no reader promotion. Next seek independent lexical/section evidence and genuine non-synthetic split/omission annotations; freeze on examined data before testing additional unseen historical works.
  - Review [lexical alignment candidates](docs/ARI06_LEXICAL_HISTORICAL.md) on longer natural overlaps, omissions, new languages and unseen translators before exposing them in the reader.
  - Confirm the exact translation edition, export format and annotation rights for [Boano’s Latin prose alignments](https://ugarit.ialigner.com/userProfile.php?tgid=14779&userid=143818). Check the [annotation guide](https://ugarit.ialigner.com/guidelines/Latin-English.pdf), [passage 63](https://ugarit.ialigner.com/text.php?id=37892) and [edition licence](https://github.com/Library-of-Digital-Latin-Texts/balex/blob/main/LICENSE.md) separately.
  - Separate works and translators across evaluation splits. Freeze development thresholds, preserve one-to-many and unaligned cases and report precision, recall and coverage on physical devices.
  - Review the English *Bellum Alexandrinum* edition at its pinned revision for publication. Keep the [Scaife segment links](https://atlas.perseus.tufts.edu/text-alignments/) separate from independently reviewed word alignments.
- [ ] **Translation & semantic search benchmarks:** Run `packages/folio_tools/tool/compare_translations.dart` (doubt checks + chrF) on texts with printed translations; generate and publish semantic search indexes for additional Bible editions via `tool/publish_assets.py`.

### Scripture & Comparative Reading (`PARITY-01`–`08`)

- [ ] **PARITY-01 (P0)** Obtain written permission for each edition and verify its terms before enabling remote access.
- [ ] **PARITY-03 (P1)** Have a second reader verify all 15 topic anchors against full editions.
- [ ] **PARITY-05 (P1)** Recorded reading: pilot a cleared audio recording with narrator credit, revision, digest, cue seeking, background playback, and independent offline removal.
- [ ] **PARITY-06 (P1)** Verify pinch zoom, touch gestures and screen-reader inline previews on physical devices using live releases.
- [ ] **PARITY-07 (P2)** Edition review: audit Haydock, Spurgeon, and patristic reception citations against the catalogue with edition-level rights/numbering metadata.
- [ ] **PARITY-08 (P2)** Audit live browser and native network traces in offline-only mode. Check that reminders remain opt-in and device-local.

---

## 3. Lexical Services, Morphology & Diacritics

### Offline Arabic & Multilingual Lexical Services (`AR-LEX`, `LEX`)

Coordinate with [CrispNLP AR-LEX](https://github.com/CrispStrobe/CrispNLP/blob/main/PLAN.md#ar-lex-offline-lexical-services-arabic-first-multilingual); reuse existing dictionary, inspector, and learning surfaces rather than creating parallel engines.

- [ ] **AR-LEX-05** Connect word inspector and lexicon views to the [source-scoped lexical contract](https://github.com/CrispStrobe/CrispNLP/blob/c773c83a58687e10f629efd79ce5722244b1d688/LEXICON.md) and [native generation ABI 4](https://github.com/CrispStrobe/CrispEmbed/blob/fac4dc9461d4b44a95ab821d2715f4c689dde5ea/docs/validation/camel-morph-generation-20261228/README.md) (separate readings by lexeme/POS, principal forms, attested plurals/maṣdars; distinguish generated, predicted, and attested forms; reuse verified CC BY 4.0 Camel Morph packs; gate rollout on mobile, Wasm, and signed SDK qualification).
- [ ] **AR-LEX-06/08/12** Display per-result language, source, sense, and licence; retain Princeton notices with WordNet; label AI-assisted definitions as unreviewed; keep Qabas ND out of redistributed data.
- [ ] **AR-LEX-07/11** Pin attributed Arabic and English–German example exports with author/licence/ID on both sides; show attested passages with edition, reference, genre, century, and tier distinct from dictionary publication date.
- [ ] **AR-LEX-09/10/15** Evaluate a compact native model / [CAMeLBERT-CA](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca) classical ranker (`tool/arabic_camelbert/README.md`, with CA-POS-MSA as soft POS signal) against deterministic candidates on a fresh reviewed panel before promoting a new encoder (Tier A training data only).
- [ ] **AR-LEX-13/14/16** Generalize lexical queries to Greek, Hebrew, Latin, and Persian using shared transliteration, diacritics, and learning UI (practice only explicitly evidenced or reference-validated forms).
- [ ] **AR-LEX-17/19/20** Verify Arabic dictionary UI on Android/iOS hardware and deployed web (cold open, memory, narrow layouts, interrupted installs, IndexedDB/device storage limits, recovery across upgrades, **الكتب → كِتَاب** exact vs. folded, **علم** sense switching); review the 47 lexical maṣdar preferences, weak-verb/plural candidates, and mīm verbal nouns with an independent speaker ([details](docs/ARABIC-LEXICAL-SOURCES.md#learner-display)).
- [ ] **LEX-01** Review ambiguous Arabic roots and clitic segmentation on held-out prose/scripture; verify headword/article boundaries; measure long Lisān translations on a phone and verify redistribution rights before offering any published translation.

### Morphology Models & Paradigm Engines

- [ ] **Store-safe Greek/Latin transformers:** Convert `la_core_web_trf` (`tool/grecy_transformer.py`) and `chcaa/grc_odycy_joint_trf` (474 MB) and benchmark accuracy and memory against smaller models.
- [ ] **Greek & Latin model ecosystem:** Obtain permission for LOGION pre-training weights (or retrain); evaluate conversions of SPhilBERTa, GreTa, SHLM-GRC-EN, Stanford Stanza GRC (Apache-2.0), Dilemma lemmatizer (MIT), and a Dart port of `cruncher`/ikelos (MPL-2.0) + MIT accentuation/inflection/syllabification libraries for complete paradigm generation (distinguishing hypothetical from attested forms); assess remaining `greCy` 3.8.2 `_lg`/lemmatizer/`grc_perseus_sm` for open builds.
- [ ] **Additional languages & NER:** Identify permissively licensed neural analysers for Persian, Syriac, and Coptic; find an open-licence RoBERTa/XLM-R NER model for Arabic, Hebrew, and uncased Latin (`NameTagger`); contact authors of `UGARIT/grc-por-alignment-v3` regarding licence.

### Diacritics & Vocalization (`DIA`, `FD`)

- [ ] **DIA-01** Build held-out Arabic and Hebrew vocalization evaluation sets (hold out authors/editions, flag near-duplicates, score internal/final vowels, šadda, hamza, manual-mark preservation, niqqud, and cantillation separately; exclude OCR, predictions, modern introductions, and Aramaic from Hebrew gold); retain current Arabic font defaults until the manual-mark regression is resolved; check Greek/Hebrew font issues against `CrispStrobe/crisp-diacritics/PLAN.md`.
- [ ] **FD-32** Improve medieval Hebrew verse vocalization (currently 73% word accuracy) by acquiring openly licensed pointed verse and measuring disambiguation errors; test Hebrew unpointed gap-filling (`Clear-Bible/Alignments` vs. 8–9% baseline on unseen books); compare Kaufmann vs. default Hebrew rules on a separate pointed edition (reporting quotations/abbreviations separately).
- [ ] **Quran root disambiguation:** Reduce conflicting root guesses on weak roots and attached particles against [the baseline](docs/READING_BENCHMARKS.md#quran-root-estimates) using held-out suras; verify redistribution terms and verse boundaries before publishing any Quran morphology or tafsir pack.
- [ ] **On-device diacritic tests:** Test FD-3, FD-6, and [`DIA-01`–`DIA-10`](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/diacritics.md) with models on physical phones, confirming base letters survive and added marks retain provenance.

---

## 4. Learning & Speech (`LEARN-01`–`09`)

See [`docs/LEARNING.md`](docs/LEARNING.md). Keep private progress local.

- [ ] **LEARN-01** Review ambiguous entries excluded from the [1,000 numbered Greek derivations](docs/LEARNING.md#numbered-greek-authorities-and-sense-checks) before grouping homonyms.
- [ ] **LEARN-02** Verify desktop GUI Anki exchange and physical sync (leave FSRS and review histories in Anki).
- [ ] **LEARN-03** Measure sustained review latency and retention on low-memory devices.
- [ ] **LEARN-04** Validate selection, word details, and parallel overlays with VoiceOver and TalkBack.
- [ ] **LEARN-05** Review the 411 lemma disagreements and 6,503 incomparable tokens before assigning any senses.
- [ ] **LEARN-06** Evaluate teaching outcomes with independent learners using [paired summaries](docs/LEARNING.md#sustained-reviews-and-local-outcome-measurement).
- [ ] **LEARN-07** Test Apple builds, backgrounding, and audible speech playback on handsets.
- [ ] **LEARN-08** Review the [remaining 50 original cases, 58 additional cases and 831 variants](docs/LEARNING.md#parallel-navigation-in-the-four-greek-teaching-readers) against independent evidence. Keep 69 earlier exact matches without stable context out of navigation. Hold Colson pending edition ID and Nunn/Metzger pending rights. Check the Moss appendix, Souter 1916 and Blass tables.
- [ ] **LEARN-09** Measure end-to-end saves and OS eviction on physical hardware.

---

## 5. OCR, Scansion & Importers

- [ ] **DREY-01 / DREY-02** Compare UB Tübingen Gd 37 against Internet Archive scans for Drey (1819, PD), complete pagination preflight across all 265 canvases, run Fraktur OCR/review, regenerate TEI/ALTO/pack, and publish if rights review clears ([checklist](docs/PLAN.md#historical-ocr-and-release-checks)).
- [ ] **OCR-LLM-02 & Phase 2b** Verify two-pass OCR on desktop/web with an authorized key; compare Dart vs. Python outputs over 50 pages and Lector Q4_K vs. Q8 (plus Medusa on handwritten lines); qualify the [six Lector aliases](docs/LECTOR.md) with fresh caches/offline reuse; add downloadable GGUF OCR entries and an on-demand `tesseract.js` web worker; verify the 1:1 active-line magnifier in `FolioScanView` on real high-DPI scans and report fixed-scan CER for `latin`, `grc`, `fraktur`, `hbo`, and `ar`.
- [ ] **GRC-OCR-1 / 4 / 6** Benchmark Patrologia Graeca `--check` on Kaggle, Colab, and M1 Mac (16 GB); apply the structured Hexapla table reader (`HexaplaTable`, `parseHexaplaTsv`, `parseHexaplaMarkdownTable`, `toPack`) to vols. 15, 16.1, 16.2 OCR outputs; verify opening lines below tables of contents against scans ([`docs/GREEK_OCR.md`](docs/GREEK_OCR.md)).
- [ ] **DID-02** Measure word-usage lookup time and verify [word detail layouts](docs/READING_BENCHMARKS.md#reader-checks) on a physical tablet; audit open-licence tools from the classical tools directory.
- [ ] **DID-05 / DID-05A–C** Measure compact Latin quantity-dictionary loading on a tablet before enabling learned votes; verify saved pause positions and alternate scans under enlarged text; review the 12 remaining prose matches with *eum* on a separate Latin verse author; keep both readings of *Troia* at *Aen.* 1.249; extend [Greek quotation checks](docs/HEXAMETER.md#homeric-lines-embedded-in-plato) to fragments/adaptations and collect more independently marked Greek/non-Vergil pauses.
- [ ] **TUSTEP verification:** Test Greek, Hebrew, Arabic, Coptic, and Syriac TUSTEP imports and footnotes against real archival files.

---

## 6. Corpus Acquisition, Verification & Rights Audits

### Core Inventory & Cross-Tradition (`COR`, `SCH-01`, `STEIN-01`)

- [ ] **COR-02** Acquire edited Judaeo-Arabic originals and medieval Hebrew translations (Maimonides, Baḥya ibn Paqūda, Saadia, Judah Halevi, Ibn Tibbon family, Ibn Falaquera, Gersonides, Narboni, cleared Geniza transcriptions).
- [ ] **COR-03** Acquire structured fiqh across five schools (Ḥanafī, Mālikī, Šāfiʿī, Ḥanbalī, Ǧaʿfarī) and philosophical/kalām/mystical prose (Ibn Sīnā, Ibn Rušd, al-Ġazālī, al-Suhrawardī, Ibn ʿArabī, Mullā Ṣadrā); seek edition grants for Maqraah primers & Perowne Āǧurrūmiyya and verify Sanadset rights/mark provenance.
- [ ] **SCH-01** Review [candidate chapter links](docs/GUIDE_CHAPTERS.md) for Maimonides’ *Guide* and its five commentaries in both directions, showing gaps and labelling unreviewed links.
- [ ] **STEIN-01** Index Steinschneider’s *Die hebräischen Übersetzungen des Mittelalters* by entry and page/scan leaf, retaining original OCR, corrections, and manuscript/edition links; also seek a searchable *Fihrist* and align Dieterici’s selections with the four Hindawi *Rasāʾil* volumes.

### Early Islamic Works

Follow [`docs/EARLY_ISLAMIC_WORKS.md`](docs/EARLY_ISLAMIC_WORKS.md). Check permissions per edition, translation, and image separately.

- [ ] **EIW-01** Resolve the Schøyen MS 2980 discrepancy, review ten changed records, and recheck the advertised JSONL manifest before refreshing the catalogue.
- [ ] **EIW-02** Review 17 proposed work matches, 30 author matches, 1,199 unresolved works, and 799 OpenITI leads individually (keep lost/unresolved works in the metadata index).
- [ ] **EIW-03** Collate independent Arabic witnesses against print; review withheld leads and resolve ambiguous work identities before offering further editions.
- [ ] **EIW-04** Extend passage evidence, split codices, and diplomatic collation beyond the Quran.
- [ ] **EIW-05** Verify the coverage page on a phone and in the live reader (large type, screen readers, Eastern digits, offline access, overlapping citations, filtered navigation).
- [ ] **EIW-06** Verify *Bānat Suʿād* parallel reading in both directions (57 matches, both gaps, abridgement vs. exact-pair labels, further translations).
- [ ] **EIW-07** Store the 435 MB Leiden Or. 298 mirror in separate facsimile storage; check line anchors for PERF 731, PERF 665, and Raqqāda before promoting passage candidates and record image rights.
- [ ] **EIW-08** Review 154 proposed verse links to physical objects and extend to hadith and other passages.
- [ ] **EIW-09** Check quotation spans and recensions for al-Warrāq, al-Rassī, and al-Ǧāḥiẓ; separate bibliographic references from fragments.
- [ ] **EIW-10** Add a geographic map when holding coordinates become available.
- [ ] **EIW-11** Test incremental catalogue updates with existing downloads so installed editions and source pins stay intact.

### Arabic–Latin, Classical Arabic & Persian

- [ ] **ALC-06 — Translation catalogue:** Import Würzburg's complete published translation list (v0.4.0: 151 records), with stable upstream IDs, multilingual titles, translator certainty, bibliography, incipits/explicits and source links. Keep catalogue/edition IDs distinct; preserve CC BY-SA 4.0 attribution in an optional Tier B artifact; check provenance and release fingerprints, and verify import completeness.
- [ ] **ALC-07 — Missing counterparts:** Build a deduplicated acquisition queue by reconciling ALCorpus metadata against all installed/remote CrispFolio editions and independent witnesses (DARE, OpenITI, historical editions). Prioritize Ibn Rušd, Ibn Sīnā, al-Fārābī, Isḥāq al-Isrāʾīlī, Iḫwān al-Ṣafāʾ, Qusṭā ibn Lūqā, Ps.-Aristotle, and Galen. Confirm extantness, precise scope, edition-specific redistribution rights and quality before Tier A/B publication. Never treat a link alone as an edition.
- [ ] **ALC-08 — Corpus-wide alignment:** Inventory all reviewed Arabic–Latin work/translation edges and use verified TEI references, chapter structure, milestones and qualified ARI-06 methods to generate bidirectional candidate links. Preserve gaps, alternate translations, scope, digests and evidence; validate held-out real data before reader promotion. Use free local compute.
- [ ] **ALC-09 — Greek–Arabic–Latin synoptic navigation:** Resolve corresponding Greek originals and historical translation chains, especially Aristotle, Alexander, Galen and Liber de causis (Proclus as source, not a literal translation). Audit Graeco-Arabic Studies per edition; preserve separate translation and commentary relations and qualify passage links independently.
- [ ] **ALC-10 — Historical bilingual terminology:** Derive contextual Arabic–Latin lexical candidates from verified passage pairs, retain morphology, frequencies, author, translator, confidence and backlinks; keep unqualified suggestions and CC BY-SA-derived data separate from store assets.
- [ ] **ALC-11 — Translator profiles:** Index translator identity, uncertainty and translation-specific metadata; compare lexical usage on aligned, licensed evidence, separating author/genre confounding from translator effects.
- [ ] **ALC-12 — ALGloss:** Audit Arabic and Latin Glossary export and per-source rights. Link externally until an explicit redistribution grant is verified; do not copy unknown-license content or modern editorial glosses into the corpus.
- [ ] **ALC-13 — Editorial apparatus:** Audit website TEI against archived XML for page/line coordinates, variant readings, corrections and witnesses. Preserve original TEI and offer optional scholarly metadata only with verified rights and stable edition anchoring.
- [ ] **ALC-14 — DARE and Hebrew transmission:** Audit DARE text editions, Hebrew translations and supercommentaries, prioritizing missing Ibn Rušd counterparts and third-language pathways; add metadata links first, then eligible e-texts with exact edition attribution.

- [ ] **ALC-01 / 03 / 04 / 05** Verify Arabic–Latin work groupings under partial downloads and review two unmatched Arabic works ([`docs/ALCORPUS.md`](docs/ALCORPUS.md)); extend the marks audit to the remaining 32 Arabic editions (prose/verse/paratext separately); verify [chapter correspondences](docs/alcorpus-chapters.md) and [twelve heading pairs](docs/alcorpus-terms.md) against cited passages.
- [ ] **EVD-04** Acquire edited 10th–19th-century Arabic prose with independent Latin/English/German/French parallels (philosophy, kalām, uṣūl al-fiqh, Christian-Arabic, dictionaries/biographies).
- [ ] **HAFEZ-PD-01** Clear and verify a complete Tier A Hammer-Purgstall (1812–13) witness (confirm Harvard/HathiTrust `hvd.hxkeqk` & `hvd.hxjhs9` contribution dates and live item notices; never use the restricted Harvard/IDI OCR dataset), sample ≥8 pages against diplomatic transcriptions before running Fraktur OCR, and keep Perseus Clarke/Hammer TEI in Tier B.
- [ ] **Arabic & Persian source gaps:** Follow [`docs/ARABIC_VOCALIZED.md`](docs/ARABIC_VOCALIZED.md); locate openly licensed editions for *Iḥyāʾ* bks 29–40, *Canon* bks 2/4/5, *Kitāb al-zahra*, restricted Ghazali/hadith/OpenITI texts, and complete Persian histories (Narshakhi, *Jahangosha-ye Naderi*, *Nezam al-Tavarikh*, *Taqvim al-Tavarikh*).

### Medieval Latin, Patristics & Early Modern

Start from [`docs/MEDIEVAL_ETEXTS.md`](docs/MEDIEVAL_ETEXTS.md), [`docs/MEDIEVAL_SOURCES.md`](docs/MEDIEVAL_SOURCES.md), and [`docs/AUTHOR_EXPANSION.md`](docs/AUTHOR_EXPANSION.md).

- [ ] **MED-05/06/11/13–16** Collate Leuven Francis of Marchia I qq. 53–54, Ghent Bonaventure leaves, Berthold 8D vs. Regensburg, Clm 13501/Ansbach Ms. lat. 62 incipits, and Cod. Cus. 96 f. 105rb; run `mirror_medieval_latin.py` before HF catalogue rebuilds; audit remaining [Albert volumes](docs/MED_ALBERT.md); expand rights-cleared witness acquisition ([inventory](docs/MEDIEVAL_ACQUISITION.md)) and confirm GW/ISTC/CHeST terms; run CER/WER harness on held-out real manuscript/early-print transcriptions.
- [ ] **MED-24 / 25 / 26 / 36** Recheck six unpaired Reichenau prints (`tool/audit_reichenau.py`), verify PAGE/TEI identity of the six Reichenau excerpts (`tool/verify_reichenau_ground_truth.py`), resolve remaining LTA works and three rights holds, and recheck seven withheld London witnesses.
- [ ] **MED-28–31** Verify eligible [SCTA](https://scta.info/) sections against immutable mirrors; cross-reference [DRCS](https://drcs.zahnd.be/) with SCTA/shelfmarks/IIIF; trace Eckhart/Tauler/Cusanus through [PiK](https://pik.ku.de/) and locate Paris 1514 vol. II (*Opera* Seville scans `ARes38417`, *Excitationes*); build SIEPM/AHDLMA register and evaluate Richard Rufus, Gloss-e, and Index Thomisticus Treebank.
- [ ] **MED-34** Check [Wroot Bonaventure](https://bonaventure.wrootpress.com/) drafts against Quaracchi/SCTA, verify auxiliary index before publication, keep in Tier B, and investigate store-safe permission.
- [ ] **MED-Textor / digilibLT:** Continue the [137-candidate review](docs/MEDIEVAL_ETEXTS.md) and prior holds; acquire individually licensed, source-proofread digilibLT TEI from the [375-record catalogue](tool/medieval_digiliblt_catalogue_leads.json), using per-file header rights, exact credit, SHA-256, source/derivative deduplication and immutable HF read-back before reader activation. Prioritize Boethius, late antique philosophy, grammar, law, Christian sources; no aggregate authentication bypass. Keep exact 2.5/3.0 IT NC-SA in the research tier and distinguish source proofread from provisional OCR.
- [x] **MED-digilibLT originals:** Audited all 375 registered public CLARIN-IT editions: 349 new provider-proofread original TEI (5,291,947 word tokens), 19 exact handles already represented by Textor derivatives, 7 held. Publication and reader pins: [immutable HF revision f14d37c6](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/f14d37c63e2f708c6c9b3349f694fa6ad03d94a1), seven audited receipts and per-file SHA-256. Exact Italian CC BY-NC-SA 3.0 (348) and 2.5 (1), research only.
- [ ] **MED-digilibLT holds:** Seek provider correction or independent edition-ID confirmation for OPEN-666, OPEN-943, OPEN-831, OPEN-834, OPEN-902; seek explicit proofreading/reading-only evidence for OPEN-755 and OPEN-920. Do not waive identity or quality checks or repeat previously published files.
- [ ] **MED-37–44** Expand independently cleared editions across Hammer-Purgstall (Graz letters + monographs), Scotus/Scotists, Ockham (Dialogus batch verification), Abaelard/Anselm, Chartres school, Henry of Ghent, Tauler/Seuse (Vetter/Bihlmeyer + TextGrid rights audit), and Zwingli/Bullinger/Swiss Reformation (audit UZH Corpus Reformatorum, e-rara text, ReM M340; keep three partial Latin witnesses labelled).
- [ ] **LAT-3, Latin & Patristic gaps:** Audit additional Carolingian works in `tool/migne_carolingian.json`; seek clear-licence editions of Peter Damian, Rupert of Deutz, Honorius, Hildegard, John of Salisbury, William of Saint-Thierry, Aquinas (*De unitate intellectus*, *De regno*), Boccaccio (*De mulieribus claris*), *Epistolae obscurorum virorum* II, Descartes’ *Principia*, and Trent decrees; review *Summa Halensis* CC BY-NC-ND notice and clean BKV *Summa* OCR; add cleared BKV volumes (*Didascalia*, *Didache*/Clement, Hippolytus) and proofread English/French/German early prints before 1901 (North/Hobbes/Grimeston/Norton section numbering, Bayle’s *Dictionnaire*, DTA 158 missing formulas, Dewing Procopius/Mozley Statius death dates, TCP candidates).

### Scholarly original-language e-text expansion (2026-12-30)

Prefer edited, proofread, or diplomatic full e-texts; never count a facsimile, metadata record, uncollated OCR, or excerpt as a complete scholarly edition. Reconcile author/work/language/edition and exact hashes with the existing catalogue before admitting variants. Keep evidence, explicit edition-level grants, withheld reasons, and quality labels; do not infer rights from free access. Use one consolidated free-tier HF publication for approved payloads, with independent read-back and immutable reader pins; no app CI for data-only commits.

- [x] **MED-SCHOLARLY-01** — Published and independently read back 54 Tier A original-language selections (21 Latin CroALa, 13 Middle Dutch DBNL, 20 Middle English CME), 10,418,411 compressed bytes; local reader validation: 136,401 passages and 3,829,598 tokens. [Immutable HF revision](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/4fa3ce10726e381c222b4ddebb894890ea8136b7), [receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4fa3ce10726e381c222b4ddebb894890ea8136b7/audit/medieval_736dc7f70316a749a9d1f3f1aef4beb5d2b89065271328be9eb50b51af90cae5.json). Reader uses exact compressed hashes and revision. [Acquisition ledger](docs/SCHOLARLY_ETEXTS.md).
- [x] **MED-SCHOLARLY-02** — Completed the second historical-source CroALa review (43 accepted original Latin selections, 39 held; 14 CC0 and 29 CC BY 4.0), published 2,877,271 gzip bytes and independently verified the pinned HF files, catalogue, manifest and receipt. Local full reader import: 44,049 passages, 845,911 tokens. Combined scholarly original-language shelf: 97 selections, all Tier A. [Audit](tool/scholarly_etext_wave2_audit.json), [HF revision](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/0b3ce6860e0d67cba39b91ed767af7230d5d33cf), [receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/0b3ce6860e0d67cba39b91ed767af7230d5d33cf/audit/medieval_b2dd5aedf60cdd063cd8a5b32dfcb7d8bdf6babdec0604af23a820bc8b73797b.json). No app CI or paid jobs.
- [ ] **MED-SCHOLARLY-03** — Continue the independent-edition searches for the 39 wave 2 holds and other unresolved CroALa candidates. Prioritize religious/philosophical original texts, independently licensed historical editions underlying modern critical texts, and CAMENA originals only with their verified share-alike terms (Tier B where required). Avoid duplicate source witnesses; do not treat mixed-language reading tracks, translations, or uncollated OCR as cleared originals. Continue the DBNL/CME, BFM, RBT, MHDBDB, Textor and ELA lanes below.
- [ ] **MED-CROALA** — Audit the [CroALa TEI repository](https://github.com/nevenjovanovic/croatiae-auctores-latini-textus) at 729f0ee28de9d35c94009e877e500fae5e971299 (573 documents; preliminary historical-source screen 92). CC BY 4.0 for current repository, check underlying edition and every component separately. Start Marulić *Evangelistarium*, Flacius *Clavis scripturae sacrae*, Andronicus and Nimira; separate modern source editions and mixed-language historical translations.
- [ ] **MED-DBNL** — Acquire individually public-domain, diplomatic [DBNL](https://www.dbnl.org/) XML, starting Ruusbroec volumes 2–6 (1858–1868) and Hadewijch poems (1875). Attribute DBNL/KB; hold Hadewijch 1895 prose where individual rights notice conflicts; verify work attribution and split collected volumes without losing page references.
- [ ] **MED-CME** — Screen [Corpus of Middle English](https://www.medictionary.info/pages/CME_with_URLs.html) (approx. 300 XML files, May 2026 reformat) for historical editions of Rolle, Wyclif, Wycliffite Bible, Seuse in Middle English, Pecock, homilies and monastic devotion. Verify unrestricted corpus XML grant independently from dictionary and individual editions; preserve historical spelling and label excerpt scope.
- [ ] **MED-BFM** — Audit [BFM2026](https://txm-bfm.huma-num.fr/txm/) (422 texts, approx. 7M words) and NAKALA TEI, starting religious/philosophical subsets; Etalab open licence subject to per-record rights (text, editorial apparatus and annotation separately). Provider portal reports maintenance through 2027-01-04; use published archives where available, no repeated retries.
- [ ] **MED-RBT** — Audit eight [Regula Benedicti Trust](https://regulabenedicti.org/library/) CC BY 4.0 monastic TEI editions (Benedict, Gregory, Benedict of Aniane, Hildegard, Bernard, Rupert, Desiderius); review Latin bases and correction methodology, not translations initially.
- [ ] **MED-MHDBDB** — Screen [MHDBDB TEI](https://github.com/DigitalHumanitiesCraft/mhdbdb-tei-only) CC BY-NC-SA 4.0 data (Tier B; not MIT software), check historical base editions and relevant devotional material; do not assume Tauler/Seuse are included. Continue ReM/ReF XML for available witnesses.
- [ ] **MED-TEXTOR** — Reconcile 380 remaining provider-labelled Textor catalogue IDs not matched by current edition-audit IDs; favor genuinely new corrected editions, do not repeat already accounted-for 153 openMGH volumes or promote uncollated OCR. Preserve all prior holds and SCTA/VN independent-edition searches.
- [ ] **MED-ELA** — Investigate [Eurasian Latin Archive](https://dasmemo.unisi.it/en/docs/ela/) (reported NC-SA; verify actual download and explicit per-edition grants) for original Latin and Chinese religious/philosophical texts; audit [Epistemon](https://www.bvh.univ-tours.fr/Epistemon/principeseditoriaux.asp) separately, withhold additional private/research-only or ambiguous terms. Keep metadata links for unresolved records.

### Biblical, Apocrypha & Church History

- [ ] **Biblical coverage & browser ZIP install:** Verify local publisher-ZIP installation, cancellation, replacement protection, and store rules in a browser; fill book/numbering gaps in [`docs/BIBLICAL_COVERAGE.md`](docs/BIBLICAL_COVERAGE.md); revisit Turkish/Burmese editions if clear rights appear.
- [ ] **BIB-06, BIB-08–15** Review remaining OCP editions and their TEI apparatus. Acquire Christian apocrypha and Nag Hammadi texts. Shipped `BIB-09` cross-edition concordance shortcut from word concordances (`concordance.dart` → `LibraryConcordancePage` with prefilled query & auto-search, tested in `bilingual_concordance_shortcut_test.dart`); remaining: Hebrew–Greek Septuagint correspondences (`BIB-10`), manuscript transcriptions, ancient versions, syntax, commentaries and historical concordances.
- [ ] **ECC-01–07** Collate Friedberg II & promulgation bulls against print (`ECC-01`); audit church narratives/creeds/councils (`ECC-02`); collate 1917 canons, *Liber extra* links, and distinguish *Corpus iuris canonici* from 1917/1983 Codices (`ECC-03`); acquire/verify French translations (`ECC-05`); audit unlinked headings & Bachofen/Woywod copies in [`docs/cic1917/README.md`](docs/cic1917/README.md) (`ECC-06`); check Chanut’s untranscribed pages & Trent closing documents (`ECC-07`).

### Classical Greek, Aristotle, Vetera Novis & Sanskrit

- [ ] **ARI-02 & Aristotle German:** Review remaining Taylor/Owen candidates; add public-domain German translations aligned within Bekker columns and add citations for minor works ([`docs/ARISTOTLE_EDITIONS.md`](docs/ARISTOTLE_EDITIONS.md)).
- [ ] **VN-01–12** Cross-check [`docs/VETERA-COMMENTARIES.md`](docs/VETERA-COMMENTARIES.md) and review 463 B03 structural links; sync official VN catalogue (`VN-05`), add cleared English/Spanish/Portuguese/Latin translations (`VN-06/07`, resolve six Jowett gaps, 73 biblical editions, Frassen/Portuguese gaps, and compare nine pinned [Spanish dialogues](docs/VN-SPANISH-WIKISOURCE.md) with print); audit mixed/SA licences, life-plus-70 dates in `tool/hf_clearance.json` (Dodds, Gauthier, Grottaferrata Lombard, Staats, d’Alverny), and keep quarantined Proclus objects excluded (`VN-08/12`); seek independent Tier A Greek transcriptions and review [ten Greek print samples](docs/VN-GREEK-PRINT.md), [Creuzer diacritics](docs/CREUZER-VARIANTS.md), 187 provisional Cratylus groups, four Latin exceptions, 13 Michael on *Ethics* V references, and [withheld editions](docs/VN-WITHHELD-EDITIONS.md) (`VN-03/04/09/10/11`).
- [ ] **MTP-01–08 (Classical & Sanskrit):** Reconcile edition-level discovery (`MTP-01`), add missing Tier A Greek/Latin works (Plato attributed, Plutarch *Moralia*, Lysias, Herodotus — fix Macaulay 7.35 anchor & missing 6.122 Greek) and eligible Tier B witnesses (`MTP-02/03`); expand Sanskrit/Hindu/Buddhist/Jain philosophical witnesses (Upaniṣads, Śaṅkara, Nāgārjuna, Śāntideva, sūtras, Bhartṛhari, Kālidāsa; review 183 Yoga correspondences) with Devanagari/IAST support, canonical passage alignment, multi-model translation checks, and external links for protected editions (`MTP-04–08`).
- [ ] **Greek corpora & Byzantine gaps:** Clear layers of the Open Greek Corpus (81.9M tokens); establish rights/editions for Greek Wikisource gaps (Gratsiatos, Pallis, Gryparis, *Erotokritos*, Psycharis) and acquire old-edition Byzantine texts (Psellos, Skylitzes, Choniates, Eustathios, *Chronicle of the Morea*, Machairas, Hesychius).

### Judaica: TorahCloud & Otzar (`TC-01`–`08`, `OTZ-01`–`08`)

Use TorahCloud strictly for discovery (no automated fetch, no ingestion/training from TorahCloud packs).

- [ ] **TC-01–08** Reconcile all 81 shelf entries by tractate/edition (`TC-01`); acquire independent medieval Jewish philosophy/ethics (`TC-02`), classical Midrash (`TC-03`), mysticism/Hasidism/Musar (`TC-04`), tractate-level Mishnah/Bavli/halakhah (`TC-05`), and cleared translations (`TC-06`); maintain rights gating & deterministic coverage tooling (`TC-07`); verify authorized passage/Bible navigation (`TC-08`: resolve nine unmatched titles & four homonyms in [`docs/TORAHCLOUD_FOLLOWUP.md`](docs/TORAHCLOUD_FOLLOWUP.md), keep three rights holds, check 135 credits, measure unmarked Tanakh quotation precision, review 1,764 Kaufmann–Romm / 46 Torah Ohr / 29 Derekh / 6 Alnakawa–Rosanes / 180 repeated-wording links, check ChabadText notices, seek proofread *Paaneach Raza* & *Panim Yafot*, collate six Warsaw *Yalkut Reuveni* paragraphs).
- [ ] **OTZ-01–08** Reconcile Otzar discovery across inventories (`OTZ-01`), acquire missing Sefaria PD/CC0/CC BY & eligible Dicta editions (`OTZ-02/03`), expand philosophy/grammar/lexicography (`OTZ-04`), responsa/Kabbalah/Hasidism/Musar (`OTZ-05`), multilingual alignments (`OTZ-06`), Hebrew vocalization index (`OTZ-07`), and external historical-edition registers (`OTZ-08`); apply 17 upstream rights flags ([`docs/OTZAR_UPSTREAM_RIGHTS.md`](docs/OTZAR_UPSTREAM_RIGHTS.md)), reconcile 277 Friedberg offers, extract Open Siddur Aramaic/English *Megilat Antiokhos*, review 20,904 Lieberman matches, 23 held records ([`docs/OTZAR_FOLLOWUP.md`](docs/OTZAR_FOLLOWUP.md)), and six historical variants; keep `tool/judaica_rights_holds.json` in force.
- [x] **OTZ-05/06** Publish and independently read back 77 [licensed Otzar witnesses](docs/OTZAR_LICENSED.md) (65 exact Sefaria versions and 12 direct Malbim lexical editions); activate 77 verified immutable reader pins and 1,590 exact Malbim verse-commentary links (42 audited editions, 30,560 matched segments cumulatively).
- [ ] **OTZ-02/04/08** Review direct Hebrew Wikisource Tosefta (Vilna and separately licensed historical witnesses), avoiding Mechon Mamre PD-label conflicts; investigate Meiri chapter availability and edition provenance.
- [ ] **Sefaria & Hebrew Wikisource gaps:** Split next Sefaria additions out of `tool/sefaria_library_works.json` (508/512 KB); locate free texts for *Mishnah Berurah* 1–186, *Darkhei Moshe* on *Choshen Mishpat*, complete *Maggid Mishneh*/Ra’avad/*Lechem Mishneh*, Rashba/Meiri/*Netzach Yisrael*/*Parashat Derakhim*/*Tur Bareket*/*Sefer Karnayim*, Chatam Sofer second series, *Haflaah*/*Chiddushei HaRim*, ~60 unattributed pointed songs, and pre-1931 medieval Hebrew poetry editions (Shmuel ha-Nagid, Ibn Gabirol, Judah Halevi, Moses ibn Ezra).

### HALL-01–05 / SCTA-DATA — full-source review and vocalization expansion (2026-12-30)

- [ ] **HALL-01** Compare all 1,745 Hallberg v1 metadata records with the live HF catalog and current reader offers; keep exact publisher book IDs and edition identity. Explicit original-work public-domain colophon and dataset CC BY 4.0 are required for text redistribution; translations additionally require a separately verified translation grant and contributor attribution.
- [ ] **HALL-02** Acquire every eligible original-language born-digital witness, prioritizing historical philosophy, religion, literature, grammar, poetry and high source-supplied diacritic density. Measure marks, vowel/sukun, shadda, final and internal marks without adding machine-generated vocalization; preserve source bytes and exclude unlicensed or unresolved rights. Deduplicate by stable book ID and payload digest; retain separate editions where warranted.
- [ ] **HALL-03** Preserve full-corpus coverage audit with rights outcomes and ranked vocalization. Publish source text and evidence to HF with exact parent guard, pinned receipts, reader integration, Arabic mark filters and Tier A attribution; use free-tier local acquisition and one focused publishing job if needed. No false claim of fully vocalized gold.
- [ ] **HALL-04** Review eligible Arabic translations individually, including author, original title/language, translator and reviewer; reconcile with Greek/Latin/Hebrew and other original-language witnesses; do not infer identity by title alone.
- [ ] **HALL-05** Add reproducible source-supplied mark measurements for the recently published DCGAS/ALCorpus material, preserving Tier B separate from Tier A; verify independent gold before training/calibration and distinguish paratext/verse from prose.
- [ ] **SCTA-DATA** Beyond the already mirrored licensed reading TEI, audit the released SCTA corpus data (paragraphs, ancestor/expression maps, question titles, citations and lemmas), independently pin the official release, compare coverage against existing reader texts, and add rights-separated Tier B research/navigation assets only with explicit licence and trustworthy IDs. Do not duplicate source texts or promote unverified passage links. Preserve draft status and do not bypass withheld component rights.

- [ ] **DCGAS-ALL** Review the 304 additional official DCGAS TEI witnesses whose individual headers explicitly grant CC BY-SA 4.0 (326 eligible-to-review headers including 22 mirrored); fully fetch and validate XML, source references, language, edition identity, volume structure, exact text hashes and vocalization coverage before Tier B acquisition; retain seven unresolved headers on hold. Prioritize Arabic philosophical witnesses, Greek originals and genuine translation pairs. See `tool/dcgas_header_candidates.json`.
  - [x] Full-source audit: 308 additional cleared editions (216 grc / 92 ar; one Tier A, 307 Tier B), two exact split duplicates, one missing grant. Frozen source/header/record pins and coverage audit; 33 bilingual work-family candidates. See `docs/dcgas-full-expansion.md`.
  - [ ] Publish verified HF batches, pin full reader and coverage after object readback, verify collection tests; preserve previous editions and shared catalogue writes.

- [ ] **HALL-MIXED** Four additional explicitly licensed modern translations (one Tier A CC BY 4.0, three Tier B including NC/SA). Retain original grant and translation grant, original title/editor/translator and publisher colophon. Freeze exact text/audit hashes; keep six unclear or ND/reserved original-rights cases withheld. Publish with next corpus batch after the two current writer jobs; pin separate reader/mark evidence. See `docs/hallberg-mixed-translation-review.md`.
