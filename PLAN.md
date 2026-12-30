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
- [ ] **REL-04** Profile migration checks: verify Hebrew grammar, Kaufmann, and early German editions in an existing reader profile, including saved review preferences and offline reopening.
- [ ] **App signing & store distribution:** Obtain signing certificates, test on physical iOS, Android, macOS, and Windows devices, prepare store metadata, and decide whether Apple builds may offer opt-in Tier B downloads from `cstr/crispfolio-sources` via Settings.
- [ ] **Companion server deployment:** Deploy `server/` to `crispstro.be` with OAuth callback routes.
- [ ] **Native engines & WebAssembly:** Build and verify native engines (`native/build.sh`) on iOS, macOS, and Windows; evaluate faster ARM arithmetic, browser relaxed SIMD on ARM, WebGPU, and models > 200 MB. After CrispEmbed PR 391 merges, bump the pinned revision in `native/build.sh` for Eynollah/corrected lines and check library sizes.
- [ ] **Phone download & memory baselines:** Measure download time and peak memory for the 17 MB `wlc` pack on real phones (desktop browser baseline: 3 s, 220 MB).
- [ ] **CAP-01 / CAP-02 / CAP-03** Model inventory & runtime checks: compare new upstream model releases on reviewed supported/experimental pairs; verify native vs. browser matchers and Arabic clitic-segmentation impact; measure memory, cancel/retry/removal, and exact byte-digest provenance across phone, desktop, and browser; measure vocalizer disagreements on reviewed Arabic/Hebrew passages and test multilingual semantic search & parallel retrieval ([desktop/memory checks](docs/PLAN.md#reader-checks)).
- [ ] **CI timing review:** Compare shared-runner durations before/after `tool/side_by_side.sh`, `tool/browser_tests.py`, and `tool/ci_checked.py`, keeping required checks on one runner.

---

## 2. Reader, Study & Parallel Alignment

### Parallel reading and Latin analysis

- [ ] Evaluate richer dependency labels on texts with documented training exclusions. Compare governor choice separately from relation labels and inspect remaining abbreviation splits.
- [ ] Evaluate meanings within a single entry on unseen, independently sense-tagged passages. Check [biblical name hints](docs/LATIN_WORDS.md#biblical-names) on independently annotated passages, especially where common nouns share the same spelling. Check whether noun and adjective choices for *Iudaeus* and the local cues for *maria* generalize beyond the passages used for development.
- [ ] Verify the installed native release on a clean device, including offline reuse of a downloaded model.
- [ ] Evaluate contextual quantity suggestions on independent prose outside D’Ooge. Review Greek names and variable final vowels separately. Preserve the shared-mark preview for ambiguous readings.
- [ ] Add and verify reader catalogue pins when the [21 Radak witnesses](docs/OTZAR_RADAK.md) and 144 historical author files are ready.

### Study Pane, Workspaces & Facsimiles

- [ ] **PANE-02** Accessibility & preset review: audit word, passage, and open-text defaults with large text and screen readers across all five presets, keeping direct access to citations, variants, and chapter commentary while clearly distinguishing manual corrections, editorial readings, and predictions.
- [ ] **PAR-01** Named workspaces: verify independent live scroll positions in unequal editions, including reopening from Sessions and restoring each visible pane after changing the primary edition.
- [ ] **PAR-02** Bidirectional word links: highlight multiword links in both directions, persist edits, distinguish editorial/automatic/reviewed links, jump to occurrences from frequency counts, and verify unequal divisions, stale alignments, and reinstalls (coordinate with `EVD-01/02/06`).
- [ ] **FAC-01 / FAC-02** Facsimile & multi-display sync: verify printed page, folio side, and region offsets against independent facsimiles; keep OCR overlay corrections separate from sources; test linked pan/zoom across two physical displays (rotated scans, missing pages, low memory, fully offline).
- [ ] **MED-32** Verify citation links and highlighted scan regions against real IIIF v2/v3 manuscript manifests on physical displays.
- [ ] **MED-33** Combine lemma concordances with quotation and paraphrase search across editions. Review proposed parallels in scholastic corpora for evidence of dependence.
- [ ] **QA-01–QA-08 (live & physical tablet):** Repeat the eight core scholarly journeys against live published releases and physical tablets ([tablet checklist](docs/PLAN.md#scripture-study-on-a-physical-tablet)); offline fixtures are already automated in `app/test/qa_journeys_test.dart`.

### Scholarly Infrastructure (`SCH-03`–`10`)

- [ ] **SCH-03 (P0)** Curate more domain-specific philosophical terms and verify attestations against full editions.
- [ ] **SCH-04 (P0)** Stable author, work, translation, and edition IDs with script/title variants: `ScholarlyIdentity` (`author:`/`work:`/`translation:`/`edition:`), 18 reviewed cross-tradition authors and 29 works with multilingual script/title variants, bare shared short-name guards + automated `authors.dart` alias audit, `folio identity` CLI/MCP, and `AuthorPage`/`WorkPage` authority strips with cross-script search are shipped. Remaining: assess replacing fixed app URLs with `catalog/variants.jsonl` and expand reviewed authority coverage across additional corpora.
- [ ] **SCH-05 (P1)** Extend held-out commentary quotation evaluation to larger external commentary corpora (`runQuotationBenchmark`, `tool/benchmark_quotations.dart` covering 4-tradition held-out panels with negative controls, and automated reader `Reviewed`/`Candidate` badge tests in `app/test/scholarly_ui_wiring_test.dart` are shipped).
- [ ] **SCH-06 (P1)** Reconcile shelfmarks against SCTA, DRCS, PiK and Steinschneider catalogue exports and review conflicting identifications.
- [ ] **SCH-07 (P1)** Verify page-synchronized diplomatic/normalized offsets (`DiplomaticPageSync`, `folio diplomatic`) and reviewed expansion tables against full archival ALTO/early-print editions.
- [ ] **SCH-08 (P1)** Expand reviewed sense and primary-source citation annotations across full installed historical dictionary editions (15-dictionary `historicalDictionaryRegister` and `Entries` UI edition/author/licence/primary-citation provenance display are shipped).
- [ ] **SCH-09 (P2)** Extend evaluation of transposition detection, `overlappingApparatus`, and `filterApparatus` on multi-witness medieval apparatus files.
- [ ] **SCH-10 (P2)** Expand reviewed reception registers across additional traditions and editions.

### Translation Evidence & Reusable Alignments (`EVD-01`–`06`, `ARI-03`–`07`)

- [ ] **EVD-01** Test multiword highlighting with screen readers, large type, and mixed scripts; verify alternative translations against decoder scores and flag omissions/additions only with independent evidence.
- [ ] **EVD-02** Verify alignment-exchange import/export and reinstall/conflict merges on physical devices (`AlignmentExchangeDocument` supporting many-to-many & unaligned paragraph/sentence/word spans, provenance, reader-edit-preserving merges, `buildCorrectedLinkLayer`, `toLinkChanges`, `folio alignment-export` CLI/MCP, `Shelf.exportAlignmentExchange`/`importAlignmentExchange`, `ExportPage` JSON export/import UI with conflict-policy toggle, and automated reinstall/conflict tests in `app/test/alignment_exchange_ui_test.dart` are shipped).
- [ ] **EVD-03** Measure grammatical case endings separately from visible final-mark counts; distinguish editorial/generated/reviewed marks and combine century/genre/author/transcription metadata with catalogue filters.
- [ ] **EVD-05** Extend Arabic vocalization review to individual signs within scored letter clusters where supported, keeping original code points immutable and gating training exports on rights/consent.
- [ ] **EVD-06** Synchronize switchable original, vocalized, DIN 31635, historical Latin, modern, and machine translations with morphology, dictionaries, commentary, and variants across RTL/LTR toggles and narrow screens.
- [ ] **ARI-03** Obtain independent human reviews of projected Bekker positions across Aristotle works (exact, ±5/±10 words, omissions, abstentions).
- [ ] **ARI-04** Test continuous pane synchronization on physical devices, reconcile *Isagoge*, and extend independently reviewed pairs ([chapter checks](docs/ARISTOTLE_EDITIONS.md#chapter-anchored-parallel-reading-nicomachean-ethics)).
- [ ] **ARI-05** Benchmark bilingual concordance latency and peak memory in a large installed library.
- [ ] **ARI-06** Expand the [word alignment benchmarks](docs/ALIGNMENT_BENCHMARKS.md) with independently annotated Latin–English and Arabic–English passages and semantic spans. Compare awesome-align and SimAlign with mBERT and multilingual E5 on grc–en, grc–de, la–de, ar–de, ar–en, hbo–de and short de–en passages. Validate thresholds on held-out data before changing defaults or language support. Keep benchmark texts out of store assets.
  - Distributed fine-window rescue tested: replay 2→4/4 genuine work accepts, 0/12 different-work; fresh qualification 2→3/5 genuine, unchanged 1/20 different-work; 4/7 development genuine, so no promotion. Catalogue-relative work ranking fails omission/disjoint controls on replay and qualification. Develop denser/longer stratified semantic sampling and same-topic negatives on separate development works; obtain independently adjudicated short and nonoverlapping passage spans, then freeze and qualify on further unseen translators. Keep current defaults.
  - Evaluate directional support over full windows, unrelated-candidate rejection, splits and merges on independently annotated spans from unseen Greek and English editions.
  - Exact-input span prediction bridge: pinned E5/CSLS/gap-support diagnostic and separate independent-gold binding, with fixed TransRead literary null-annotation controls (CC BY-SA benchmark only, historical originals/translations checked). Frozen local results: Jane 17/18 sure, 30/31 group-supported with one absent edge; Voyage 43/52 sure, 50/50 group-supported, zero absent edges (only one known null). No promotion; Latin/Arabic natural passage omissions and independent word gold remain open.
  - Test overlap detection and block-size-aware evidence on new historical editions with natural omissions. Preserve separate qualification data for unseen translators and Latin and Arabic texts.
  - Independent natural-omission scoring scaffold is implemented (`tool/semantic_span_gold_eval.py`); obtain exhaustively reviewed span gold, keep unknown/partial/absent distinct, freeze a development receipt, and evaluate unseen work/translator predictions. Synthetic protocol tests are not qualification evidence.
  - Independent LASER/Tatoeba Latin–English and Arabic–English results: 416 paired references in three disjoint samples, 1,280 real E5 encodes. Frozen residual, exact assignment, strict-extension and two-prompt consensus/fusion comparisons are recorded; no joint recall-without-regression gate qualified. Latin confirmation gained 7 correct / 0 additional wrong links but Arabic gained 4 / 2; qualify on fresh historical work before adopting any language-specific policy.
  - Four historical parallel stress panels (Greek–German, Greek–English, Arabic–Latin, Greek–Latin): 53 source pairs, ten fixed intact/deletion/permutation/noise conditions, 989 real E5 windows without truncation. Reuse label-free reciprocal retrieval and omission-aware monotone path, reciprocal CSLS recovered 335/405 (23 wrong, eight disjoint false edges) vs ordered path 280/405 (27 wrong, ten disjoint false edges); support-gated path had zero wrong but only 91/405. No policy qualified, no independent word accuracy claim. Extend to additional authors, translators and independently reviewed spans; calibrate on disjoint development works before any reader promotion.
  - Exact offline two-pass tiled CSLS matches dense retrieval in 36 real comparisons and a 2,048 × 3,072 synthetic scale fixture. Port/test bounded-memory retrieval and block-size-aware evidence on actual reader hardware; evaluate ANN/partition candidates against the exact comparator.
  - Implemented pure Dart exact two-pass CSLS (144 dense score/margin equivalence comparisons, 12.6M-call scale fixture with preflight budgets); next integrate into an opt-in worker path and test physical devices.
  - Repaired XLM-R GGUF metadata/position-offset handling. Two-encoder frozen policy passes fresh relative Tatoeba gate (+4 Latin, no extra wrong/absent links; Arabic unchanged; disjoint errors remain), so keep reader defaults unchanged and confirm on historical sources. Base-only fails per-scenario safety.
  - Pinned CC BY-SA Tier B Liber de causis structural benchmark (31 Arabic vs 32 Latin chapters; actual one-to-two split). Evaluated frozen policies without republishing text: reciprocal 24/32 intact, path 20/32, filtered 1/32, all fail the actual split. Develop size-aware split proposals and less brittle contrast on a separate development work, qualify on further unseen historical work; seek exhaustive independently adjudicated natural omissions and word/span gold.
  - Acquired four independently edited Arabic–Latin ALCorpus panels (115 common paragraph/chapter references; 1,235 nontruncated E5 windows). Size-aware window extension gains +20 correct on initial paragraph qualification but +1 wrong disjoint link; reject. Frozen overlap gate repairs relative development safety (+21 correct / 0 extra wrong) but abstains on both untouched chapter confirmation works. Keep failed receipts and reader defaults unchanged; next redesign long-unit evidence with window-count-aware calibration and independent overlap anchors, develop on examined data and qualify on a further untouched historical work.
  - Implemented length-aware distinctive window votes plus unit-level anchor gate. Three examined chapter works and cross-work negatives: +17 correct / 0 added wrong edges; untouched Avicenna De generatione et corruptione 10–15 (546 windows): 36→44/46 correct, 2→2 wrong, split recall 10→18/20, relative safety in all 11 scenarios. Synthetic chapter transfer qualifies; actual Causis IV split still fails. Next test on further untouched works/real split boundaries and opt-in reader worker; do not promote defaults yet. Heading audit identifies six further candidate ALCorpus works needing explicit reference mapping.
  - Validate the frozen omission rule on independent historical editions and unseen translators. Measure incorrect links across gaps as well as accepted matches. Compare local window scoring with the whole passage for long inputs.
  - Closed reciprocal-anchor gaps with complementary window evidence recover both genuine Liber de causis IV links (0→2/2; intact 24→26/32, zero wrong) on development. Across 41 development scenarios previous 264→268/311 correct, 26→26 wrong. Seven fresh panels, 56 scenarios, 896 vectors: reciprocal 191→198/323 correct, 76→76 wrong, split 33→40/102; the previous length policy recovers Alcabitius' real prologue split (intact 5→6/6). New bracket rule abstains throughout fresh qualification, so independent incremental recall does not yet qualify. New authors Zahel and al-Battani, untested Plants II and Alcabitius boundary excerpts, independent STEPBible Job/Numbers/Amos actual split gold. Next develop partial 2:2 boundary bridges without Cartesian links, terminal/weak-anchor recovery, Arabic diacritic normalization and short-span scoring on development, with new reserved natural splits for confirmation. No production default changes.
  - Confirm the exact translation edition, export format and annotation rights for [Boano’s Latin prose alignments](https://ugarit.ialigner.com/userProfile.php?tgid=14779&userid=143818). Check the [annotation guide](https://ugarit.ialigner.com/guidelines/Latin-English.pdf), [passage 63](https://ugarit.ialigner.com/text.php?id=37892) and [edition licence](https://github.com/Library-of-Digital-Latin-Texts/balex/blob/main/LICENSE.md) separately.
  - Separate works and translators across evaluation splits. Freeze development thresholds, preserve one-to-many and unaligned cases and report precision, recall and coverage on physical devices.
  - Review the English *Bellum Alexandrinum* edition at its pinned revision for publication. Keep the [Scaife segment links](https://atlas.perseus.tufts.edu/text-alignments/) separate from independently reviewed word alignments.
- [ ] **Translation & semantic search benchmarks:** Run `packages/folio_tools/tool/compare_translations.dart` (doubt checks + chrF) on texts with printed translations; generate and publish semantic search indexes for additional Bible editions via `tool/publish_assets.py`.

### Scripture & Comparative Reading (`PARITY-01`–`08`)

- [ ] **PARITY-01 (P0)** Obtain written permission for each edition and verify its terms before enabling remote access.
- [ ] **PARITY-03 (P1)** Have a second reader verify all 15 topic anchors against full editions.
- [ ] **PARITY-05 (P1)** Recorded reading: pilot a cleared audio recording with narrator credit, revision, digest, cue seeking, background playback, and independent offline removal.
- [ ] **PARITY-06 (P1)** Navigation: shipped portable attributed link generation/parsing (`EditionCitation.portableLink`, `attributedLink`, `parsePortableLink`) and automated zoomed narrow-phone chapter navigation tests (`app/test/offline_privacy_and_navigation_test.dart`). Remaining: verify physical-device pinch-zoom/touch gestures and screen-reader inline previews on live releases.
- [ ] **PARITY-07 (P2)** Edition review: audit Haydock, Spurgeon, and patristic reception citations against the catalogue with edition-level rights/numbering metadata.
- [ ] **PARITY-08 (P2)** Audit live browser and native network traces under `Offline-only mode` (app-wide `Shelf.offlineOnly` guards are enforced across downloads, models, fonts, semantic indexes, compact dictionaries, remote `TranslationService` in `machinesFor`/`translateInto`, `FolioScanView` remote images, IIIF/OCR, `ScanProofView`, Daf, Münster lookups, and contribution uploads, verified with zero-HTTP-request regression tests in `app/test/offline_privacy_and_navigation_test.dart`) and keep reminders opt-in and device-local.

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

- [ ] **LEARN-01** Extend the authority register before grouping further homonyms.
- [ ] **LEARN-02** Verify desktop GUI Anki exchange and physical sync (leave FSRS and review histories in Anki).
- [ ] **LEARN-03** Measure sustained review latency and retention on low-memory devices.
- [ ] **LEARN-04** Validate selection, word details, and parallel overlays with VoiceOver and TalkBack.
- [ ] **LEARN-05** Review further sense-specific evidence while keeping spelling-only matches separate.
- [ ] **LEARN-06** Evaluate teaching outcomes on independent learners.
- [ ] **LEARN-07** Test Apple builds, backgrounding, and audible speech playback on handsets.
- [ ] **LEARN-08** Adjudicate [1,138 unresolved lines](docs/LEARNING.md#full-line-review-of-the-four-teaching-texts) after 5,353 exact Greek-token matches among 6,491 candidates; hold Colson pending edition ID, Nunn/Metzger pending rights; check Moss appendix, Souter 1916, and Blass tables.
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
- [ ] **EIW-10** Add a geographic coordinate map once catalogue records carry holding coordinates (AH/CE conversion, uncertain-date & preservation filters, half-century timeline, and holding-region distribution are shipped in `QuranWitnessIndex` and `EiwWitnessPage`).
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
- [ ] **ALC-15 — Release monitoring:** Implement deterministic local change detection for catalogue and archive releases, compare stable IDs and renamed editions, report additions/deletions/changes and rights drift without auto-publishing. Publish only verified immutable assets, no paid jobs or unnecessary hosted CI.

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
- [ ] **MED-37–44** Expand independently cleared editions across Hammer-Purgstall (Graz letters + monographs), Scotus/Scotists, Ockham (Dialogus batch verification), Abaelard/Anselm, Chartres school, Henry of Ghent, Tauler/Seuse (Vetter/Bihlmeyer + TextGrid rights audit), and Zwingli/Bullinger/Swiss Reformation (audit UZH Corpus Reformatorum, e-rara text, ReM M340; keep three partial Latin witnesses labelled).
- [ ] **LAT-3, Latin & Patristic gaps:** Audit additional Carolingian works in `tool/migne_carolingian.json`; seek clear-licence editions of Peter Damian, Rupert of Deutz, Honorius, Hildegard, John of Salisbury, William of Saint-Thierry, Aquinas (*De unitate intellectus*, *De regno*), Boccaccio (*De mulieribus claris*), *Epistolae obscurorum virorum* II, Descartes’ *Principia*, and Trent decrees; review *Summa Halensis* CC BY-NC-ND notice and clean BKV *Summa* OCR; add cleared BKV volumes (*Didascalia*, *Didache*/Clement, Hippolytus) and proofread English/French/German early prints before 1901 (North/Hobbes/Grimeston/Norton section numbering, Bayle’s *Dictionnaire*, DTA 158 missing formulas, Dewing Procopius/Mozley Statius death dates, TCP candidates).

### Scholarly original-language e-text expansion (2026-12-30)

Prefer edited, proofread, or diplomatic full e-texts; never count a facsimile, metadata record, uncollated OCR, or excerpt as a complete scholarly edition. Reconcile author/work/language/edition and exact hashes with the existing catalogue before admitting variants. Keep evidence, explicit edition-level grants, withheld reasons, and quality labels; do not infer rights from free access. Use one consolidated free-tier HF publication for approved payloads, with independent read-back and immutable reader pins; no app CI for data-only commits.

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
- [ ] **BIB-06–15** Review remaining OCP editions & TEI apparatus (`BIB-06`), add canon/tradition metadata (`BIB-07`), acquire Christian apocrypha/Nag Hammadi (`BIB-08`), expose cross-edition concordance & lexical links in reader (`BIB-09`), add Hebrew–Greek LXX lexical correspondences (`BIB-10`), and expand manuscript transcriptions, ancient versions, syntax, commentaries, and historical concordances (`BIB-11–15`).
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
- [ ] **Sefaria & Hebrew Wikisource gaps:** Split next Sefaria additions out of `tool/sefaria_library_works.json` (508/512 KB); locate free texts for *Mishnah Berurah* 1–186, *Darkhei Moshe* on *Choshen Mishpat*, complete *Maggid Mishneh*/Ra’avad/*Lechem Mishneh*, Rashba/Meiri/*Netzach Yisrael*/*Parashat Derakhim*/*Tur Bareket*/*Sefer Karnayim*, Chatam Sofer second series, *Haflaah*/*Chiddushei HaRim*, ~60 unattributed pointed songs, and pre-1931 medieval Hebrew poetry editions (Shmuel ha-Nagid, Ibn Gabirol, Judah Halevi, Moses ibn Ezra).
