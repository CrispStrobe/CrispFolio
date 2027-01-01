# History

Completed plan items and lanes, newest first.

## 2027-01-01

- **Reproducible Corpus Studies (`STUDY-04` Diachronic Corpus Explorer & `STUDY-06` Independent Annotation, Blinded Review & Multi-Reviewer Adjudication) — CLI, MCP & Flutter GUI.**
  - **`STUDY-04` Diachronic Corpus Explorer ([`diachronic.dart`](../packages/folio_core/lib/src/diachronic.dart), [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart), [`statistics_page.dart`](../app/lib/pages/statistics_page.dart)):** Added conservative chronological date resolution (`resolveDiachronicDate`, flagging approximate dates like `c.`, `circa`, `fl.`, and century spans without fabricating dates for undated editions) and `analyzeDiachronicCorpus` (contiguous chronological bins with explicit `isGap` empty gap bins, isolated `undatedPacks` disclosure, `language`/`author`/`fromYear`/`toYear` filters, per-bin document-level 95% confidence intervals `[ciLowPer10k, ciHighPer10k]`, per-bin clickable `DiachronicSampleHit` concordance passages, Mann–Kendall $\tau$/Spearman $\rho$/OLS slope/$R^2$/Pettitt change-point diagnostics, optional early-vs-late signed Dunning $G^2$ & Log Ratio period contrasts, CSV export, and publication SVG chart with shaded gaps & error bars). Wired `folio diachronic` / MCP `corpus_diachronic` and the interactive **Diachronic** card in `StatisticsPage` (with `50y`/`100y`/`200y` bin chips, gap & undated disclosure, clickable passage links jumping directly to `ReaderPage`, and **Copy CSV** / **Copy SVG**).
  - **`STUDY-06` Independent Annotation, Blinded Review & Multi-Reviewer Adjudication ([`adjudication.dart`](../packages/folio_core/lib/src/adjudication.dart), [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart), [`reuse_page.dart`](../app/lib/pages/reuse_page.dart)):** Added deterministic `stableReuseSpanId`, `buildBlindedReviewSet` / `exportBlindedReviewJsonl` (deterministically shuffled review packets stripping detector scores/tiers and stamping pack SHA-256 digests), multi-format `parseReviewerDecisions` (JSON array, JSONL, CSV/TSV), conflict-preserving `mergeReviewerDecisions` (retaining every original vote alongside `adjudicatedVerdict` and flagging SHA-256 edition drift both against current packs and across reviewers), `computeInterAnnotatorAgreement` (Raw agreement $P_o$, pairwise Cohen’s $\kappa$, Fleiss’s $\kappa$, Krippendorff’s nominal $\alpha$, mean token-span IoU, label distribution, disagreement pairs, Markdown report), and `buildAdjudicatedGoldSet` (work-pair stratified `train`/`dev`/`test` splits preventing leakage, SHA-256 & licence receipts, private notes stripped by default, `toEvalCsv()` compatible with `folio eval-reuse --gold=@file`). Wired `folio adjudicate` / MCP `adjudicate_annotations` (`--action=blind|merge|agreement|export-gold`) and the **Blinded Review & Adjudication** dialog in `ReusePage`.
  - **User-Facing Documentation Sync:** Updated [`docs/DH_WORKBENCH.md`](DH_WORKBENCH.md), [`docs/CLI_REFERENCE.md`](CLI_REFERENCE.md), [`docs/GETTING_STARTED.md`](GETTING_STARTED.md), [`docs/README.md`](README.md), and [`README.md`](../README.md) (121 MCP tools, 137 total CLI commands) in clean user-facing how-to / API reference style.
  - Verified: 4/4 `folio_core` tests (`study04_06_test.dart`), 98/98 `folio_tools` tests (`dh_workbench_test.dart` + `tools_test.dart`), 31/31 Flutter UI widget tests (`app/test/dh_workbench_ui_test.dart`), `words_test.dart` DE/FR error localization guard (1/1), `dart analyze packages/folio_core packages/folio_tools` (0 issues), `flutter analyze` on all touched app files (0 issues), and live CLI E2E run (`import` dated/uncertain/undated packs → `diachronic --bin_years=100 --contrast_split=1200` → `adjudicate --action=blind --format=jsonl` → `adjudicate --action=agreement` → `adjudicate --action=export-gold --format=csv`).

- **Scholarly Infrastructure Wave 16 (`SCH-03` 320-concept milestone, `SCH-10` reception TSV/GraphML/DOT exporters, `SCH-07` diplomatic TSV/Markdown exporters).**
  - Expanded [`term_concordance_terms_extended.dart`](../packages/folio_core/lib/src/term_concordance_terms_extended.dart) from 300 to **320 canonical philosophical concepts across all 11 languages/scripts** — adding Stoic epistemology & ethics (`kataleptic-impression`/`φαντασία καταληπτική`, `oikeiosis-appropriation`/`οἰκείωσις`, `ruling-faculty-hegemonikon`/`ἡγεμονικόν`), Neoplatonic theology (`henad-divine-unity`/`ἑνάς`, `theurgy-divine-work`/`θεουργία`), scholastic & modal logic (`logical-consequence-consequentia`/`al-luzūm`/`vyāpti`, `de-dicto-de-re-modality`, `modal-compossibility`), Islamic/Jewish legal & mystical philosophy (`divine-command-obligation`/`wājib`/`farḍ`/`vidhi`, `rational-consensus-ijma`, `divine-contraction-tzimtzum`, `mystical-cleaving-devequt`), Sāṃkhya/Vyākaraṇa/Jaina philosophy (`primordial-nature-prakriti`, `pure-witness-purusha`, `tripartite-qualities-guna`, `meaning-burst-sphota`, `non-onesidedness-anekantavada`), and modern phenomenology & philosophy of language (`phenomenological-reduction`, `intersubjectivity`, `speech-act-performative`/`al-inšāʾ`), with 320/320 carrying canonical loci and 300+ resolving directly to `SCH-04` works.
  - Added [`exportReceptionTsv`](../packages/folio_core/lib/src/reception_links.dart), [`exportReceptionGraphMl`](../packages/folio_core/lib/src/reception_links.dart), and [`exportReceptionDot`](../packages/folio_core/lib/src/reception_links.dart) in [`reception_links.dart`](../packages/folio_core/lib/src/reception_links.dart), and [`exportDiplomaticSyncTsv`](../packages/folio_core/lib/src/diplomatic_sync.dart) and [`exportDiplomaticSyncMarkdown`](../packages/folio_core/lib/src/diplomatic_sync.dart) in [`diplomatic_sync.dart`](../packages/folio_core/lib/src/diplomatic_sync.dart), wired into `folio reception --format=text|tsv|graphml|dot|json` and `folio diplomatic --format=text|tsv|markdown|json` ([`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart)). Synchronized [`SCHOLARLY_TOOLS.md`](SCHOLARLY_TOOLS.md), [`CLI_REFERENCE.md`](CLI_REFERENCE.md), [`README.md`](../README.md), and [`PLAN.md`](../PLAN.md).

- **DH Workbench Wave 12 (`DH-49`–`DH-51`): BaseX/eXist-db TEI Extraction & Entity Networks, PAUP* Stemmatology Diagnostics & Vector SVG, and Upgraded Critical Web Edition.**
  - **`DH-49` Structured TEI Extraction & Entity Co-Occurrence Networks:** Added `TeiExtractRow`, `TeiExtractionResult` (formula-safe RFC-4180 CSV/TSV, Markdown, JSON), `extractTeiElements` (capturing nested `<quote>`, `<bibl>`, `<ref>`, child attributes, enclosing `<said @who>` speakers, and regex filtering), and `TeiCooccurrenceGraph` / `buildTeiCooccurrenceGraph` (Gephi GraphML, Graphviz DOT, CSV) in [`structure.dart`](../packages/folio_core/lib/src/structure.dart), exposed via `folio tei-extract` (`extract_tei_elements`) and `folio tei-network` (`tei_cooccurrence_network`) in [`philology_commands.dart`](../packages/folio_tools/lib/src/commands/philology_commands.dart).
  - **`DH-50` PAUP* Stemmatology Diagnostics, Rooting & Vector SVG:** Added `rootTreeAtOutgroup`, `midpointRoot`, `RobinsonFouldsResult` / `robinsonFouldsDistance`, `SiteDiagnostic` / `ParsimonyDiagnostics` / `evaluateSiteDiagnostics` (Kluge & Farris per-site & ensemble Consistency Index `CI`, Retention Index `RI`, parsimony-informative & homoplastic site detection), and standalone vector `renderTreeSvg` in [`phylogeny.dart`](../packages/folio_core/lib/src/phylogeny.dart); exposed via `folio stemma-diagnostics` (`stemma_diagnostics`) and wired into **Phylogeny & splits** in [`family_page.dart`](../app/lib/pages/family_page.dart) (Midpoint / Unrooted / Outgroup selector, `CI`/`RI` + NJ↔UPGMA RF display, and **Copy Stemma SVG**).
  - **`DH-51` Upgraded Standalone HTML5 Critical Web Edition:** Enhanced `exportWebEdition` in [`critical_edition.dart`](../packages/folio_core/lib/src/critical_edition.dart) with an interactive **Witness Reconstruction switcher** (`<select id="wit">`) rendering each witness's full text per passage, live search across witness text and apparatus entries, client-side HTML escaping, and an embedded midpoint-rooted vector **SVG stemma** with PAUP* `CI`/`RI` diagnostics.

- **DH Workbench Wave 13 (`DH-52`, `DH-53`, `DH-54`): Multivariate PCA/Clustering & Rolling Stylometry, Tesserae v5 Allusions / Heatmaps / `folio eval-reuse`, and Reader App Sidecar Index Management.**
  - **`DH-52` Multivariate Corpus Modeling, Rolling Stylometry & Change-Points ([`multivariate.dart`](../packages/folio_core/lib/src/multivariate.dart), [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart), [`statistics_page.dart`](../app/lib/pages/statistics_page.dart)):** Added deterministic Jacobi-eigenvalue DFM PCA (`computeDfmPca`, `PcaResult`: explained variance, coordinates, top positive/negative feature loadings, CSV), K-Means++ (`kmeans`) and Hierarchical Agglomerative Clustering (`ward`/`average`/`complete` with Newick dendrograms, Silhouette scores, and distinctive cluster features) via `folio cluster` / MCP `corpus_cluster`; added R `stylo`-style sliding-window authorship attribution (`rollingStylometry`, `folio rolling-style` / MCP `corpus_rolling_stylometry`) detecting style-shift breakpoints; added OLS linear regression (slope, $R^2$, $p$-value) and Pettitt/CUSUM change-point analysis (`analyzeTrajectoryChangePoint`) wired into `folio trends` and **Word trends**; added interactive **PCA & Document Clustering** (with clickable PC1 loading chips wired to visual KWIC brushing) and **Rolling Stylometry** UI cards to [`StatisticsPage`](../app/lib/pages/statistics_page.dart).
  - **`DH-53` Tesserae v5 Allusion Scoring, Intertextual Borrowing Heatmaps & `folio eval-reuse` ([`reuse_eval.dart`](../packages/folio_core/lib/src/reuse_eval.dart), [`text_reuse.dart`](../packages/folio_core/lib/src/text_reuse.dart), [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart), [`reuse_page.dart`](../app/lib/pages/reuse_page.dart)):** Added canonical distance-penalized inverse-frequency + phonetic character-trigram echo + cross-lingual philosophical-concept-bridge Tesserae v5 scorer (`scanTesseraeAllusions`, `ReuseMode.tesserae` in `folio reuse --mode=tesserae` and `ReusePage`), 2D section-by-section borrowing heatmap (`buildReuseHeatmap`, CSV & publication SVG via `--heatmap=csv|svg` and **Heatmap** tab in `ReusePage`), and offline gold-pair precision/recall/F1/MRR evaluation harness (`evaluateReusePredictions`, `folio eval-reuse` / MCP `evaluate_text_reuse`).
  - **`DH-54` Reader App Sidecar Index Manager & Reuse Sidecar Integration ([`shelf.dart`](../app/lib/data/shelf.dart), [`reuse_page.dart`](../app/lib/pages/reuse_page.dart), [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart)):** Implemented `SidecarIndexLibrary` on `Shelf`, added the **Corpus Sidecar Indexes** dialog (`ReusePage` toolbar) for inspecting `.folio-cidx`/`.folio-ridx` status, incremental **Build / Update**, interactive decomposed UD `feat.*` queries (`pos=VERB & feat.Voice=Pass`), and **Clear**; wired `--use_index=yes` sidecar acceleration reporting into `folio reuse`; synchronized user-facing docs ([`docs/DH_WORKBENCH.md`](DH_WORKBENCH.md), [`docs/CLI_REFERENCE.md`](CLI_REFERENCE.md), [`docs/GETTING_STARTED.md`](GETTING_STARTED.md), [`docs/README.md`](README.md), [`README.md`](../README.md)) including [`docs/RESEARCH.md`](RESEARCH.md) / `folio research` (119 MCP tools, 135 total CLI commands).
  - Verified: 6/6 `folio_core` tests (`wave13_dh_test.dart`), 9/9 `folio_tools` tests (`dh_workbench_test.dart`), 29/29 Flutter UI widget tests (`app/test/dh_workbench_ui_test.dart`), `words_test.dart` error localization check (1/1), `dart analyze packages/folio_core packages/folio_tools` (0 issues), `flutter analyze` on all touched app files (0 issues), and live CLI E2E run (`cluster` Ward/Silhouette/Newick → `rolling-style` shift detection → `trends` OLS/Pettitt → `reuse --mode=tesserae --heatmap=csv --use_index=yes` → `eval-reuse`).

- **Crisp Diacritics font pin sync (`Polytonic Gentium 6.112` / `crisp-diacritics v0.3.8`).**
  - Updated [`diacritics_fonts.dart`](../app/lib/data/diacritics_fonts.dart) to commit `7184552d2e80303124596ffb5aefe440aa90499f` (`Polytonic Gentium 6.112`, SHA-256 `de0d0dbc…`; `Niqqud Noto 2.010` unchanged at `4c6c4fea…`): `GR-HQ-5` Smyth §176 penult circumflex → acute (`Pass 4B-2b`), Smyth §163 antepenult → penult acute shift (`Pass 4B-2c`, preserving Attic `-εῳ` and `Ἅιδ-`), initial-diphthong double-breathing guard (`Pass 5A`), and 13 train-verified retained-mark `typed_guard` forms (`+268 / −14` = `95.04%` pitch-only precision across 37 editions, `+473` across 57 works, `0 / 466,196` conflicts, `0` regressions across SBLGNT, UD, and 40 `ss08` intact editions).

- **DH Workbench Wave 11 (`DH-40`): Persistent Multi-Pack Sidecar Indexes (`.folio-cidx`, `.folio-ridx`, `.folio-ann`), `LibraryIndexManager` + `folio index` CLI/MCP, Background Isolate Workers with Streaming Progress & Cancellation, and User-Facing Docs Sync.**
  - **Pure-Dart Sidecar Indexes ([`sidecar_index.dart`](../packages/folio_core/lib/src/sidecar_index.dart)):** Added compact binary delta-varint `CorpusSidecarIndex` (`.folio-cidx` indexing `lemma`, `word`, `pos`, `relation`, and decomposed Universal Dependencies `feat.*` columns such as `feat.Case`, `feat.Voice`, `feat.Tense`, with per-pack SHA-256 freshness stamps, incremental `update()`, and conjunction queries `parseAndQuery('pos=VERB & feat.Voice=Pass')`), `ReuseSidecarIndex` (`.folio-ridx` character $k$-gram and token winnowing shingle index with SHA-256 incremental updates and `candidateSeeds()`), and `AnnSidecarIndex` (`.folio-ann` pure-Dart HNSW multi-layer approximate nearest-neighbor vector index with binary round-trip and sub-quadratic `paraphraseMatches()`).
  - **`LibraryIndexManager` & `folio index` CLI/MCP ([`sidecar_manager.dart`](../packages/folio_tools/lib/src/sidecar_manager.dart), [`sidecar_manager_io.dart`](../packages/folio_tools/lib/src/sidecar_manager_io.dart), [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart)):** Added pure-Dart `SidecarStore` / `SidecarIndexLibrary` / `MemorySidecarStore` / `LibraryIndexManager` and atomic disk `FolderSidecarStore` (`<FOLIO_HOME>/indexes/`), wired onto `MemoryLibrary` and `FolderLibrary`, and registered `folio index` / MCP `manage_corpus_indexes` (`--action=status|build|rebuild|query|clear`, `--kind=all|cidx|ridx|ann`, `--text`, `--query`, `--feature`, `--limit`).
  - **Background Isolate Workers & Cancellation ([`dh_worker.dart`](../app/lib/data/dh_worker.dart), [`dh_worker_io.dart`](../app/lib/data/dh_worker_io.dart), [`dh_worker_web.dart`](../app/lib/data/dh_worker_web.dart), [`reuse_page.dart`](../app/lib/pages/reuse_page.dart)):** Added cancellable `DhBackgroundJob<T>` with live `DhTaskProgress` streaming — backed by native `Isolate.spawn` + `Isolate.kill(priority: Isolate.immediate)` on desktop/mobile and cooperative chunked `CancellationToken` scheduling on Web/Wasm — wired into `ReusePage` with a determinate progress bar, live stage/percentage indicator, and immediate **Cancel** button (`ValueKey('reuse-cancel-btn')`).
  - **User-Facing Documentation Sync:** Updated [`docs/DH_WORKBENCH.md`](DH_WORKBENCH.md) (Sections 4, 6–8 with parameter tables and practical recipes for `prosody-overlay`, `serve-data`, `appendix`, and `index`), [`docs/CLI_REFERENCE.md`](CLI_REFERENCE.md) (all 114 registered CLI/MCP tools + 16 standalone CLI commands = 130 commands), [`docs/GETTING_STARTED.md`](GETTING_STARTED.md), [`docs/README.md`](README.md), and [`README.md`](../README.md) in clean new-user how-to / API reference style with zero internal ticket IDs.
  - Verified: 11/11 `folio_core` tests (`sidecar_index_test.dart`, `wave10_dh_test.dart`), 96/96 `folio_tools` tests (`dh_workbench_test.dart` incl. disk `FolderLibrary` incremental sidecar reuse, `tools_test.dart`), 27/27 Flutter UI widget tests (`app/test/dh_workbench_ui_test.dart` incl. real native `Isolate.spawn` progress streaming, sidecar build, and `CancelledException` cancellation), `dart analyze packages/folio_core packages/folio_tools` (0 issues), `flutter analyze` on all 5 touched app files (0 issues), and live CLI E2E run (`import` → `index --action=build --kind=all` → incremental `index --action=build --kind=cidx` reusing unchanged pack → `index --action=query --query='pos=VERB & feat.Voice=Pass'` → `index --action=status`).

- **Scholarly Infrastructure Wave (`SCH-03` 300-concept milestone, `SCH-04` 80 authors / 115 works, `SCH-10` 90 reception links, `SCH-06` shelfmark summary & Markdown/JSON exports).**
  - Expanded [`term_concordance_terms_extended.dart`](../packages/folio_core/lib/src/term_concordance_terms_extended.dart) from 280 to **300 canonical philosophical concepts across all 11 languages/scripts** — adding Avicennan & Scholastic semantics (`intentio prima`, `intentio secunda`, `mafhūm`/`intension`, `miṣdāq`/`extension`), Aristotelian/medieval metaphysics & noetics (`ens qua ens`, `forma substantialis`, `forma accidentalis`, `potentia activa`, `potentia passiva`, `analogia proportionalitatis`, `al-ʿaql al-mustafād`, `al-ʿaql bi-l-malaka`, `al-ʿaql al-hayūlānī`), arguments for God’s existence (`burhān al-ṣiddīqīn`, `dalīl al-ḥudūṯ`, `dalīl al-ʿināya`), ethics & politics (`ēthos`/`khuluq`, `imāma`), and Indian/Scholastic epistemology (`pratyakṣa`/`notitia intuitiva`, `svasaṃvedana`/`apperceptio`), with 300/300 carrying primary-source loci and 285+ resolving directly to `SCH-04` works.
  - Expanded [`scholarly_identity.dart`](../packages/folio_core/lib/src/scholarly_identity.dart) from 72 → **80 reviewed canonical authors** and 105 → **115 canonical works** (adding Alexander of Aphrodisias, John Philoponus, Sextus Empiricus, al-Ashʿarī, Miskawayh, Fakhr al-Dīn al-Rāzī, Naṣīr al-Dīn al-Ṭūsī, Dignāga, Maimonides *Eight Chapters*, and Ibn Rushd *al-Kashf ʿan manāhij al-adilla*) and [`reception_links.dart`](../packages/folio_core/lib/src/reception_links.dart) from 80 → **90 reviewed citable reception links** with matching locus patterns.
  - Added [`ReconciliationSummary`](../packages/folio_core/lib/src/shelfmark_reconcile.dart), [`summarizeReconciliation`](../packages/folio_core/lib/src/shelfmark_reconcile.dart), and [`exportReconciliationMarkdown`](../packages/folio_core/lib/src/shelfmark_reconcile.dart) in [`shelfmark_reconcile.dart`](../packages/folio_core/lib/src/shelfmark_reconcile.dart), and wired `@file` input (`table: true`), `--conflicts_only=yes`, aggregate summaries, and `--format=text|tsv|markdown|json` into `folio shelfmarks` ([`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart)). Synchronized [`SCHOLARLY_TOOLS.md`](SCHOLARLY_TOOLS.md), [`CLI_REFERENCE.md`](CLI_REFERENCE.md), [`README.md`](../README.md), and [`PLAN.md`](../PLAN.md).

- **DH Workbench Wave 10 (`DH-42`, `DH-43`, `DH-44`): Passim Multi-Sequence Cluster Consensus Alignment & Guarded AI Triage, Local R/Python Data Bridge & Zenodo Methods Appendix, Cross-Linked Visual Brushing, OCR Uncertainty Warnings & Prosody-Layer CQL.**
  - **`DH-42` Passim Multi-Sequence Cluster Alignment, Overlap-Density Communities & Guarded AI Triage:** Upgraded `clusterReuses` in [`text_reuse.dart`](../packages/folio_core/lib/src/text_reuse.dart) from single-linkage union-find to greedy overlap-density community clustering (`minCommunityDensity`, `ReuseCluster.density`, preventing transitive chain drift) with chronological witness ordering (`inferPackYear`/`packYears`); added progressive star multi-sequence consensus alignment (`alignReuseCluster`, `ClusterAlignment`, `ClusterWitnessRow` with ASCII/Markdown/JSON output) and licence-screened AI triage (`forbidsReuseAiTriage`, `buildReuseVerificationPrompt`, `parseReuseVerificationResponse` blocking ND & SuttaCentral/Bilara `no-ai` sources and stamping outputs `ai-generated / unreviewed`); wired `--min_overlap`, `--cluster_align=yes`, and `--verify_ai=yes` into `folio reuse` / MCP `corpus_text_reuse` ([`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart)) and rendered **Consensus MSA** + **Copy MSA** and **AI triage prompt** / **AI blocked** controls in [`reuse_page.dart`](../app/lib/pages/reuse_page.dart).
  - **`DH-43` Desktop R/Python Live Data Bridge & Zenodo-Ready Methods Appendix:** Added pure-Dart RFC 6234 `sha256Hex`, `MethodsAppendix` / `buildMethodsAppendix` (`toMarkdown`, `toZenodoJson`, conservative bundle licence calculation, per-pack SHA-256 receipts, `.folio` script embedding, OCR disclosure), and thin R/Python client generators (`generateRBridgeClient`, `generatePythonBridgeClient`) in [`methods_appendix.dart`](../packages/folio_core/lib/src/methods_appendix.dart); added loopback-only (`127.0.0.1`) read-only HTTP bridge `FolioDataServer` in [`data_server_io.dart`](../packages/folio_tools/lib/src/data_server_io.dart) (`folio serve-data [--port=7420] [--token=...]`) and `folio appendix` / MCP `methods_appendix` in [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart); added one-tap **Methods Appendix** export + quick recipes in [`console_page.dart`](../app/lib/pages/console_page.dart).
  - **`DH-44` Cross-Linked Visual Brushing, OCR Uncertainty Warnings & Prosody-Layer CQL:** Added `CorpusOcrWarning` / `assessCorpusOcrShare` in [`textometry.dart`](../packages/folio_core/lib/src/textometry.dart) surfaced as `ocr_warning` in `folio textometry`, `folio keyness`, `folio matrix`, and `folio reuse` and as inline warning banners in [`statistics_page.dart`](../app/lib/pages/statistics_page.dart) and [`reuse_page.dart`](../app/lib/pages/reuse_page.dart); added cross-linked visual brushing (`_buildBrushPanel` linking CA scatter chips, Keyness rows, and Word Cloud directly to inline GDEX KWIC with Reader jump, Word Sketch, Trends, and full search) in [`statistics_page.dart`](../app/lib/pages/statistics_page.dart); added `buildHexameterProsodyOverlay`, `buildArudProsodyOverlay`, and `addProsodyLayersToPack` in [`scansion.dart`](../packages/folio_core/lib/src/scansion.dart) plus `folio prosody-overlay` / MCP `prosody_overlay` enabling both `GraphQuery` (`verse_line metre=hexameter`, `verse_line arud_meter=al-tawil`) and materialized CQP queries (`[metre_kind="dactyl"]`, `[arud_hemistich="first"]`).
  - Verified: 53/53 `folio_core` tests (`wave10_dh_test.dart`, `textometry_test.dart`, `scansion_test.dart`), 95/95 `folio_tools` tests (`dh_workbench_test.dart` incl. live loopback `FolioDataServer` 200/401/405 checks, `tools_test.dart`), 26/26 Flutter UI widget tests (`app/test/dh_workbench_ui_test.dart`), `dart analyze packages/folio_core packages/folio_tools` (0 issues), `flutter analyze` on all touched app files (0 issues), and live CLI E2E run (`import` → `reuse --cluster_align=yes --verify_ai=yes` → `appendix --format=markdown` → `prosody-overlay --attach=yes --materialize=yes` → `search '[metre_kind="dactyl"]'`).

- **Crisp Diacritics font pin sync (`Polytonic Gentium 6.111` / `crisp-diacritics v0.3.7`).**
  - Updated [`diacritics_fonts.dart`](../app/lib/data/diacritics_fonts.dart) to commit `a1cf4300d36a377161f364bc2bbe4b72782b1e3b` (`Polytonic Gentium 6.111`, SHA-256 `e4e136cb…`; `Niqqud Noto 2.010` unchanged at `4c6c4fea…`): `GR-HQ-4` word-final iota-subscript circumflex (`Pass 4B-2`, Smyth §214/§216), 11 retained-mark `typed_guard` forms, `εἶ` before strong punctuation (with `..` ellipsis guard), Smyth §187c elision retention (`Pass 4D`), and capitalized interrogatives `Τί`/`Τίς`/`Τίνα` (`+1,141 / −5` = `99.56%` pitch-only precision across 37 editions, `0 / 221,443` conflicts, `0` regressions across SBLGNT, UD, and 40 `ss08` intact editions).

- **User-Facing Documentation Overhaul (`docs/` rewrite for new users).**
  - Added [`docs/README.md`](README.md) (documentation navigation hub), [`docs/GETTING_STARTED.md`](GETTING_STARTED.md) (Reader App, CLI, search syntax, import/export, MCP setup, and environment variables), and [`docs/CLI_REFERENCE.md`](CLI_REFERENCE.md) (complete parameter-by-parameter reference verified against all 111 registered CLI/MCP commands and 14 standalone CLI commands).
  - Rewrote [`docs/SCHOLARLY_TOOLS.md`](SCHOLARLY_TOOLS.md), [`docs/DH_WORKBENCH.md`](DH_WORKBENCH.md), [`docs/CORPUS_GRAPH.md`](CORPUS_GRAPH.md), [`docs/LEARNING.md`](LEARNING.md), [`docs/LEARNING-ANKI.md`](LEARNING-ANKI.md), [`docs/LEARNING-SPEECH.md`](LEARNING-SPEECH.md), [`docs/LOCAL_OCR.md`](LOCAL_OCR.md), [`docs/WEB_OCR.md`](WEB_OCR.md), [`docs/crispnlp.md`](crispnlp.md), [`docs/SCRIPTURE_PARITY.md`](SCRIPTURE_PARITY.md), and [`docs/CORPUS_LICENCE_TIERS.md`](CORPUS_LICENCE_TIERS.md) as task-oriented user manuals explaining tools, exact parameters, defaults, GUI click-paths, and workflows without internal ticket IDs, CI run logs, or historical pilot track records (which remain archived here in `HISTORY.md` and `SOURCES.md`). Updated [`README.md`](../README.md) Documentation Map.

- **DH Workbench Wave 9 (`DH-39`, `DH-41`): Declarative Word Sketch Grammars / GDEX / Diachronic Sketches, Non-Destructive `.folio-layer` NLP Overlays & KWIC Thinning / Breakdown / Coding.**
  - **`DH-39` Declarative Word Sketch Grammars, GDEX & Diachronic Sketches:** Added `SketchDirection`, `SketchRule`, `SketchGrammar`, `defaultUdSketchGrammar` (active/passive `nsubj` vs `nsubj_pass`, 2-hop `obl`/`nmod` + `case` prepositional constructions, symmetric `conj_and`), `parseSketchGrammar`, `scoreGdexSentence`, `rankGdexExamples`, and `diachronicWordSketch` in [`textometry.dart`](../packages/folio_core/lib/src/textometry.dart); wired `--pos`, `--structure`, `--graph_node`, `--grammar`, `--gdex`, `--over_time`, and `--bins` into `folio sketch` / MCP `word_sketch` in [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart); added POS filter chips, **GDEX** toggle, and **Over time** diachronic shift card to [`word_sketch_page.dart`](../app/lib/pages/word_sketch_page.dart).
  - **`DH-41` Non-Destructive Stand-Off NLP Overlays & KWIC Thinning / Breakdown / Coding:** Added `buildNlpGraphOverlay`, `NlpAgreementReport`, `compareNlpAnnotations`, and `compareNlpGraphOverlay` (UPOS/lemma/morph/UAS/LAS + token disagreements) in [`conllu.dart`](../packages/folio_core/lib/src/conllu.dart); added the `combo` preset and `runExternalConlluOverlay` in [`external_nlp_io.dart`](../packages/folio_tools/lib/src/external_nlp_io.dart) and `--as-overlay` / `--overlay-id` / `--licence` to `folio tag-external` in [`cli.dart`](../packages/folio_tools/lib/src/cli.dart); upgraded `KwicConcordanceResult` in [`textometry.dart`](../packages/folio_core/lib/src/textometry.dart) with `KwicSortKey.gdex`, deterministic seeded thinning (`thinned`), `kwicBreakdown` (`L3..R3` × `word|lemma|pos|morph|relation`), and `ConcordanceCode` JSONL / stand-off `kwic_code` annotations, wired into `folio concordance` (`--sort=gdex --sample --seed --breakdown`) and `_KwicDispersionCard` in [`statistics_page.dart`](../app/lib/pages/statistics_page.dart).

- **DH Workbench Wave 8 (`DH-45`–`DH-48`): UD treebank evaluation harness, 2D TEI cross-tabulation, phylogenetic bootstrap & reuse diff/batch promotion.**
  - Added pure-Dart CoNLL-2018-style UD treebank evaluation (`evaluateUdPacks`, `evaluateConllu`, `UdEvalReport`: UPOS/XPOS/UFeats/Lemma/AllTags/UAS/LAS, per-DEPREL F1, UPOS confusion pairs, Markdown/JSON reports) in [`conllu.dart`](../packages/folio_core/lib/src/conllu.dart) and CLI/MCP `folio eval-ud` (`evaluate_ud_annotations`) in [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart) supporting offline `DH-07` qualification (with Old Church Slavonic deferred).
  - Added 2D TEI structural cross-tabulation (`crossTabulateStructure`, `StructureCrossTab`: Pearson $\chi^2$, $df$, Cramér's $V$, standardized residuals, CSV/Markdown) in [`structure.dart`](../packages/folio_core/lib/src/structure.dart), `--col-by` in [`concordance.dart`](../packages/folio_tools/lib/src/commands/concordance.dart), and the **Cross-tab** panel in [`statistics_page.dart`](../app/lib/pages/statistics_page.dart).
  - Added deterministic Felsenstein non-parametric bootstrap clade support (`bootstrapSupport`, `BootstrapResult`, bootstrap-annotated Newick) and pairwise witness agreement percentage CSV (`witnessAgreementCsv`) in [`phylogeny.dart`](../packages/folio_core/lib/src/phylogeny.dart), `--bootstrap` & `--export=agreement-csv` in `folio stemma`, and bootstrap summary + **Copy Agreement CSV** in [`family_page.dart`](../app/lib/pages/family_page.dart).
  - Added word-by-word Needleman–Wunsch reuse alignment diff (`alignReuseMatch` in [`text_reuse.dart`](../packages/folio_core/lib/src/text_reuse.dart)), deduplicated batch *apparatus fontium* promotion (`promoteReuseMatchesToFontium` in [`critical_edition.dart`](../packages/folio_core/lib/src/critical_edition.dart)), `--align=yes` / `--promote=yes` (with `stores: true` MCP guard) in `folio reuse`, and **Align diff** + **Record all fontium** in [`reuse_page.dart`](../app/lib/pages/reuse_page.dart).

- **Corpus Graph CLI & Reader Doc4CF polish (`GRAPH-02`/`07`/`08`).**
  - Added automatic Text-Fabric `.tf.zip` detection in `_zipFormat` and sibling `*.tf` folder bundling around `otype.tf` in [`corpus.dart`](../packages/folio_tools/lib/src/corpus.dart) (`unzipped`/`belongingTo`), making both `folio import <tf-folder-or-zip>` and the Reader `ImportPage` accept raw `.tf` folders and ZIPs directly.
  - Added `folio import --graph` (forwarding `preserveGraph` for TEI/ALTO/PAGE native `graph.*` preservation) and `folio import-overlay <base-text> <file.tf, folder or zip> [--out=<file.folio-layer>]` in [`cli.dart`](../packages/folio_tools/lib/src/cli.dart) for compiling and attaching Text-Fabric `mod=` feature modules with separate licences.
  - Wired opt-in Doc4CF AI enrichment (**Enrich with AI docs**, backed by `Shelf.service` / `generateCorpusDoc` with automatic `forbidsAiDocumentation` licence guard across base pack & active overlays, offline-only guard, `ai-generated / unreviewed` provenance chip, and live verified-recipe surfacing) into [`corpus_graph_page.dart`](../app/lib/pages/corpus_graph_page.dart) and [`offers.dart`](../app/lib/parts/offers.dart) with DE/FR localization, verified across Dart VM, Chrome, Flutter widget/localization tests, and [`docs/CORPUS_GRAPH.md`](CORPUS_GRAPH.md).

- **Scholarly Infrastructure Wave (`SCH-03` 280-concept registry + cross-language conceptual similarity, `SCH-08` 33-dictionary register + citation abbreviations & TSV/JSON exports).**
  - Expanded [`term_concordance_terms.dart`](../packages/folio_core/lib/src/term_concordance_terms.dart) / [`term_concordance_terms_extended.dart`](../packages/folio_core/lib/src/term_concordance_terms_extended.dart) from 260 to **280 canonical philosophical concepts across all 11 languages/scripts** — adding Aristotelian/medieval physics & causation (`causa formalis`, `causa materialis`, `impetus`/`mayl`/`saṃskāra`, `creatio continua`, `universal hylomorphism`), Sadrian & Akbarian metaphysics (`aṣālat al-wuǧūd`, `aṣālat al-māhiyya`, `waḥdat al-wuǧūd`/`advaita`), medieval semantics & skepticism (`syncategorematic term`, `skeptical equipollence`/`isostheneia`), Kantian & Spinozist philosophy (`synthetic a priori`, `practical reason`, `theoretical reason`, `intellectual love of God`/`amor Dei intellectualis`), moral & theological concepts (`compassion`/`karuṇā`/`raḥma`, `repentance`/`tawba`/`tešuvah`, `moral responsibility`/`taklīf`, `via eminentiae`), and epistemology (`epistemic justification`, `ostensive definition`), with 280/280 carrying primary-source loci and 265+ resolving directly to `SCH-04` works.
  - Added [`ConceptMatrixSimilarity`](../packages/folio_core/lib/src/term_concordance.dart), [`compareConceptMatrixRows`](../packages/folio_core/lib/src/term_concordance.dart) (language-independent cosine similarity over per-1,000-passage concept vectors), and [`exportConceptSimilarityTsv`](../packages/folio_core/lib/src/term_concordance.dart), wired `--similar=yes` into `folio terms` ([`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart)), and added clickable **Conceptually similar editions** cross-language neighbor chips in [`terminology_page.dart`](../app/lib/pages/terminology_page.dart) that jump directly into `Compare editions`.
  - Expanded [`historicalDictionaryRegister`](../packages/folio_core/lib/src/historical_dictionary.dart) from 29 to **33 historical dictionaries** (adding `redhouse-ota-en`, `ingerslev-la-de`, `doederlein-la`, and `strongs-greek`), added 17 classical/Islamic/Scholastic/Early Modern citation abbreviations (`Gal. Nat. Fac.`, `Biruni Ind.`, `Suhr. Ishraq`, `Sadra Asfar`, `Ibn Arabi Fusus`, `Khaldun Muq.`, `Scotus Ord.`, `Ockham SL`, `Cusa Doct. Ign.`, `Spinoza Eth.`, `Spinoza TTP`, `Leibniz Mon.`, `Leibniz Theod.`, `Hobbes Lev.`, `Locke Ess.`, `Hume Tr.`, `Rousseau CS`), and added [`exportHistoricalDictionariesTsv`](../packages/folio_core/lib/src/historical_dictionary.dart) / [`exportResolvedCitationsTsv`](../packages/folio_core/lib/src/historical_dictionary.dart) wired into `folio historical-dict --format=text|tsv|json`. Synchronized [`SCHOLARLY_TOOLS.md`](SCHOLARLY_TOOLS.md), [`README.md`](../README.md), and [`PLAN.md`](../PLAN.md).

- **DH-38 Full CQP Query Extensions & `GraphQuery` Bridge (CLI + MCP + GUI).**
  - Added pure-Dart Thompson NFA CQP engine [`cqp_engine.dart`](../packages/folio_core/lib/src/cqp_engine.dart) integrated into [`query.dart`](../packages/folio_core/lib/src/query.dart) (`Query.usesGraph`, `Query.run(pack, graph: ...)`, `Query.runOnGraph(graph)`): regex literals (`/pat/` with `i`/`s` flags, vocabulary-indexed `_Matches.regex`, and folded vs. exact layer dispatch), parenthesized token sequences & alternation `([pos="ADJ"]|[pos="DET"])+` with unbounded `+`/`*`/`{m,}` and lifted finite `{m,n}` repetition (replacing the old `_maxRepeat=20`/`_unboundedRepeat=8` backtracking caps), labeled post-match constraints (`a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case` with UD `morph` sub-feature extraction and `&`/`|`/`!`), `within s|clause|<tag attr="val">` boundaries across `CorpusGraph`, TEI `StructureIndex`, and sentence-punctuation fallback, and `dep(head, dep[, rel])` / `edge(from, to, name[, val])` bridging directly into `CorpusGraph` and stand-off `.folio-layer` `GraphOverlay` modules.
  - Bridged stand-off overlays & provenance into `folio search` / MCP `search_text` ([`reading.dart`](../packages/folio_tools/lib/src/commands/reading.dart), [`text_commands.dart`](../packages/folio_tools/lib/src/commands/text_commands.dart)) and added adaptive CQP syntax examples in [`search_page.dart`](../app/lib/pages/search_page.dart) (with DE/FR strings in [`german.dart`](../app/lib/words/german.dart) / [`french.dart`](../app/lib/words/french.dart)). Verified in [`cqp_query_test.dart`](../packages/folio_core/test/cqp_query_test.dart), [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart), and [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- **DH Workbench Wave 8 (`DH-33`–`DH-37`): SOTA Text Reuse, Cross-Lingual Paraphrases, Document-Feature Matrices, Dispersion Keyness & Unified Scripting Console.**
  - **`DH-33` SOTA Text Reuse Engine:** Upgraded [`text_reuse.dart`](../packages/folio_core/lib/src/text_reuse.dart), [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart), and [`reuse_page.dart`](../app/lib/pages/reuse_page.dart) with diagonal-banded Gotoh affine-gap Smith–Waterman local alignment (removing the 300-token ceiling up to 4,000-token block quotations, with IDF token weighting and explicit `AlignmentOp` token diffs), OCR/clitic-resilient character $k$-gram winnowing (`feature=char`), `--unattributed=yes` explicit-citation masking (TEI `<quote>`/`<cit>`/`<q>` + `fontes`), `--common-source` shared canonical anchor tagging (`annotateCommonSources`), passage distinctiveness (`significance`), and persistent `ReuseTriageRecord` / `addReuseTriageAnnotation` verdicts.
  - **`DH-34` Cross-Lingual & Paraphrase Reuse Wiring:** Exposed mean-centered `MeaningIndex.pieceVectors()` in [`meaning.dart`](../packages/folio_tools/lib/src/meaning.dart), wired `semanticParaphrasePieceMatches` directly into `folio reuse --mode=paraphrase|all` and `ReusePage`, and removed the same-language lock in `ReusePage` via an **All languages** toggle and per-text language rendering.
  - **`DH-35` Document-Feature Matrix & R/Python Handoff:** Shipped `DocumentFeatureMatrix` / `buildDocumentFeatureMatrix` in [`textometry.dart`](../packages/folio_core/lib/src/textometry.dart), `folio matrix` / MCP `corpus_dfm` in [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart), and the **Document-Feature Matrix & R / Python Export** card in [`statistics_page.dart`](../app/lib/pages/statistics_page.dart) supporting `auto|lemma|word|pos|morph|deprel|bigram|trigram` + custom CQL `--queries=...` columns, `raw|per10k|tfidf` weighting, RFC-4180 CSV, Matrix Market (`.mtx`), tidy TSV, `docvars` CSV, and starter R (`quanteda`) / Python (`pandas`) scripts.
  - **`DH-36` Dispersion-Aware Keyness, Statistical Tests & Volcano Plot:** Added pure-Dart `welchTTest`, `contingency2x2` ($\chi^2$, Cramér's $V$, odds ratio, two-sided Fisher's exact test), and `mannKendallTrend` (Mann–Kendall $\tau$ + Spearman $\rho$, wired into `folio trends`); upgraded `corpusKeyness` & `folio keyness` with `FeatureUnit` support, document/segment Range %, Gries's $DP$, and Welch's $t$-test (`sort=welcht`), plus an interactive Keyness **Volcano plot** (`_VolcanoPlotPainter`) in `StatisticsPage`.
  - **`DH-37` Unified Folio Scripting DSL, CLI REPL & GUI Console:** Added pure-Dart [`script.dart`](../packages/folio_core/lib/src/script.dart) (`parseFolioScript`) and [`script_runner.dart`](../packages/folio_tools/lib/src/script_runner.dart) (`FolioScriptSession` with `$var` bindings, interpolation, all registered commands, and `filter`/`sort`/`take`/`count`/`select`/`csv`/`tsv`/`json` pipes), CLI `folio run` & `folio shell` in [`cli.dart`](../packages/folio_tools/lib/src/cli.dart), and the interactive GUI [`console_page.dart`](../app/lib/pages/console_page.dart) (`ConsolePage`) with SPSS-style **"Open in Workbench Console"** buttons on `StatisticsPage`, `ReusePage`, and `WordSketchPage`.
  - Verified: 36/36 Dart package tests (`text_reuse_test.dart`, `textometry_test.dart`, `script_test.dart`, `dh_workbench_test.dart`), 20/20 Flutter UI widget tests (`dh_workbench_ui_test.dart`), `dart analyze` + `flutter analyze` (0 issues), and live CLI end-to-end execution (`import` → `matrix` → `keyness` → `reuse` → `run` → `shell`).

- **Scholarly Infrastructure Wave (`SCH-03` 260-concept registry, `SCH-05` 9-panel Syriac/Persian/Sanskrit quotation benchmark & exports, `SCH-10` 80 reception links).**
  - Expanded [`term_concordance_terms.dart`](../packages/folio_core/lib/src/term_concordance_terms.dart) from 240 to **260 canonical philosophical concepts across all 11 languages/scripts** — adding modal/scientific/logical principles (`possible world`, `incommensurability`, `principle of non-contradiction`, `law of excluded middle`, `infinite regress`/`tasalsul`/`anavasthā`), Patristic/medieval/theological concepts (`divine foreknowledge`, `beatific vision`, `natural theology`, `double truth`, `hypostasis`/`uqnūm`/`qnōmā`, `unmoved mover`, `mind–body dualism`), epistemology (`badīhī`/`per se notum`, `adaequatio rei et intellectus`, `coherence`, `anamnēsis`, `idrāk`), and practical/Indian philosophy (`lex naturalis`/`ṛta`, `civic virtue`, `ahiṃsā`), with 260/260 carrying primary-source loci and 245+ resolving directly to `SCH-04` works.
  - Upgraded [`quotation_candidates.dart`](../packages/folio_core/lib/src/quotation_candidates.dart) with Classical Syriac proclitic stripping (`ܘ`, `ܒ`, `ܕ`, `ܠ`), `stripSemiticProclitics` propagation to `extractPassageQuotationCandidates`, [`exportQuotationCandidatesTsv`](../packages/folio_core/lib/src/quotation_candidates.dart), and [`exportQuotationBenchmarkMarkdown`](../packages/folio_core/lib/src/quotation_candidates.dart); wired `--proclitics=yes` and `--format=text|tsv|json` into `folio quotations` ([`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart)) and expanded [`quotation_benchmark_test.dart`](../packages/folio_core/test/quotation_benchmark_test.dart) from 6 to **9 held-out panels** (adding Syriac, Persian, and Sanskrit commentaries alongside pure negative controls).
  - Expanded [`pilotReceptionLinks`](../packages/folio_core/lib/src/reception_links.dart) from 72 to **80 reviewed citable reception links** (adding Patañjali *Yogasūtra* → al-Bīrūnī *Taḥqīq mā li-l-Hind*, Galen *De naturalibus facultatibus* → Ḥunayn ibn Isḥāq Arabic, Plato *Meno* → Aristotle *APo.*, Aristotle *Topics* → Baghdad Arabic, Ibn Sīnā *Najāt* → al-Ghazālī *Tahāfut*, Maimonides *Guide* → Spinoza *TTP*, Locke *Essay* → Hume *Treatise*, and Hume *Treatise* → Kant *KrV*). Synchronized [`SCHOLARLY_TOOLS.md`](SCHOLARLY_TOOLS.md), [`README.md`](../README.md), and [`PLAN.md`](../PLAN.md).

- **Crisp Diacritics `Niqqud Noto 2.010` pin.**
  - Pinned `Niqqud Noto 2.010` (`4c6c4fea...` from `CrispStrobe/crisp-diacritics` `99a963cc` / `v0.3.6`) in [`diacritics_fonts.dart`](../app/lib/data/diacritics_fonts.dart), bringing `HEB-HQ-3` 14 training-verified zero-conflict rabbinic commentary collocation families (`+249 / 0` = `100.00%` precision across 8 CC0 commentaries, `+51` exact / `+51` screened across 86 Sefaria works with `0` regressed works, `43,923` on 18 Mishnah tractates `ss06`, `23,213/23,213` WLC canonical verses exact, and `−251` additional mismatches across 564,208 words in `HEB-HQ-1`). Verified in [`diacritics_fonts_test.dart`](../app/test/diacritics_fonts_test.dart).

- **ARI-05 Large-library bilingual concordance benchmark, header-only layer probing & source-match pruning.**
  - Added `BilingualConcordance.hasMatchIn` / `recordCheckedPair` in [`bilingual_concordance.dart`](../packages/folio_core/lib/src/bilingual_concordance.dart), optional header-only `inspectLayers` + empty-side early exit + source-match target-open pruning in [`library_concordance.dart`](../packages/folio_tools/lib/src/library_concordance.dart), and `FolderLibrary.inspectLayerNames` via `LazyPackReader` in [`folder.dart`](../packages/folio_tools/lib/src/folder.dart) (tested in [`library_concordance_test.dart`](../packages/folio_tools/test/library_concordance_test.dart) and [`mmap_test.dart`](../packages/folio_tools/test/mmap_test.dart)).
  - Added repeatable AOT/JIT benchmark [`tool/benchmark_bilingual_concordance.dart`](../tool/benchmark_bilingual_concordance.dart): across 40 linked pairs (80 packs, 960,000 tokens, 14.46 MB on disk), isolated AOT peak RSS remained **36.6 MB**, full pack opens dropped from 120 to 40–80, and common/medium/rare/absent query latency dropped from `241/101/83/75 ms` to **`196/62/35/32 ms`** (`opt-mmap`) with exact hit/pair parity. Also formatted `tool/doederlein_pack.dart`, `tool/doederlein_fr_pack.dart`, and `tool/verify_source_native_tei.dart`.

- **Scholarly Infrastructure Wave (`SCH-03` 240-concept registry + `ConceptMatrix` & `SCH-09` `folio apparatus` CLI/MCP).**
  - Expanded [`term_concordance_terms.dart`](../packages/folio_core/lib/src/term_concordance_terms.dart) from 220 to **240 canonical philosophical concepts across all 11 languages/scripts** (`ar`, `ar/Hebr`, `he`, `grc`, `la`, `fa`, `syc`, `sa`, `en`, `de`, `fr`) — adding Scholastic semantics & metaphysics (`suppositio`, `distinctio realis`, `distinctio formalis`, `univocitas entis`, `analogia entis`/`taškīk al-wuǧūd`), apophatic & mystical theology (`simplicitas divina`, `via negativa`/`tanzīh`, `coincidentia oppositorum`, `docta ignorantia`), epistemology (`tabula rasa`, `fiṭra`/`idea innata`, `al-wuǧūd al-ḏihnī`/`esse in intellectu`, `al-ʿilm al-ḥuḍūrī`, `al-ḥaraka al-ǧawhariyya`), legal/political philosophy (`iǧtihād`, `bonum commune`/`maṣlaḥa`, `ʿaṣabiyya`/`homonoia`, `volonté générale`), Kantian aesthetics (`reflective judgment`), and Indian/Aristotelian inferential ground (`vyāpti`/`hetu`/`al-talāzum`), all 240 carrying `SCH-04` primary-source loci.
  - Added [`ConceptMatrix`](../packages/folio_core/lib/src/term_concordance.dart), [`TerminologyConcordance.conceptMatrix`](../packages/folio_core/lib/src/term_concordance.dart), [`exportConceptMatrixTsv`](../packages/folio_core/lib/src/term_concordance.dart), and [`exportConceptMatrixCsv`](../packages/folio_core/lib/src/term_concordance.dart) (with optional per-1,000-passage normalization) and wired `--matrix=yes [--per_thousand=yes] --format=text|tsv|csv|json` into `folio terms` ([`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart)) plus one-tap **Matrix CSV** export and domain-filtered clickable progression rows in [`terminology_page.dart`](../app/lib/pages/terminology_page.dart).
  - Exposed `SCH-09` structured multi-witness apparatus extraction, overlap/witness/kind/certainty filtering, critical notation formatting, TSV/Markdown export, and pairwise `witnessAgreementMatrix` via the new `folio apparatus` CLI and `critical_apparatus` MCP command in [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart). Synchronized [`SCHOLARLY_TOOLS.md`](SCHOLARLY_TOOLS.md), [`README.md`](../README.md), and [`PLAN.md`](../PLAN.md).

- **Redhouse 1890 Turkish–English Lexicon (`redhouse-ota-en`, Tier A public domain OCR candidate).**
  - Integrated the two Internet Archive OCR parts of Sir James W. Redhouse, *A Turkish and English Lexicon* (Constantinople: A. H. Boyajian for the American Mission; London: Henry Frowde, 1890), part 1 SHA-256 `b08c25af…` (3,822,127 bytes) and part 2 `1da077de…` (4,603,020 bytes).
  - Added `tool/redhouse.py` (conservative heuristic segmentation of OCR lines into **53,906 candidate entries**, preserving part/line/page and language marker, all marked `needs_review`; Arabic-script headwords are often garbled, so entries use romanized headword candidates and retain OCR errors) and `tool/redhouse_pack.dart` (9,424,449-byte gzip pack, SHA-256 `5c6ed4f5…`).
  - Raw OCR parts, candidate JSONL and TEI mirrored at `lexicons/a/redhouse-ota-en/` (HF `d30f4331`); pack `packs/redhouse-ota-en.folio.gz` at HF `1bff991e`. Added catalogue entry `redhouse-ota-en` (language `ota`), aid test, DE/FR titles, matrix/source/plan/audit updates. Not independently collated against the printed scan.

- Added annotation layer import in the CLI and the reader’s [corpus graph](CORPUS_GRAPH.md). Attachments preserve the base edition and check its ID, token count and supplied digest.
- Reconciled the dictionary catalogues, including the Elementary Lewis identifier alias, direct TEI imports and German and French metadata. Checked published packs against their catalogue IDs and licences.

- Added Ingerslev and Horae Latinae as OCR candidates, Döderlein’s Latin synonyms and the full Gesenius–Tregelles transcription.
- Preserved combining macrons and reversible Latin text edits. Completed the catalogue facets, chronology, dossier and navigation work, including reusable search scopes, export formats and edition grouping.
- Consolidated the [workbench](DH_WORKBENCH.md) and [graph](CORPUS_GRAPH.md) milestones. These cover structured imports, corpus statistics, collation, editable apparatus entries, query tools, external annotation layers and publication formats.

- Benchmarked the [global semi-Markov aligner](ARI06_GLOBAL.md) with adaptive spans, affine omissions, adjacent transpositions, exclusion margins and forward-backward probabilities. Against [skip paths](ARI06_SKIP_PATH.md) the guarded hybrid gained 212 correct links, removed 113 wrong links and introduced zero new wrong or lost correct links in 571 development scenarios. Recall reached 69.11% with 413 remaining errors. Twenty additional separated-omission cases gained two correct links without regressions.
- Compared [retrieval, alignment and CPU scoring](ARI06_GLOBAL_ENCODERS.md) across E5-small/base, LaBSE and BGE-M3. Test pooling, window MaxSim, CSLS, whitening, Procrustes, historical hints, Rust and CrispEmbed parity and tiled ggml. SONAR lacks a Latin tag. CPU tiling showed no large-matrix speedup.
- Tested [reciprocal window agreement](ARI06_OVERLAP.md) on partial and unrelated excerpts. Across 571 development scenarios the filter added 32 correct links including 11 split/merge links and reduced wrong links from 413 to 308 with no new wrong links or lost matches. Recall reached 69.53%. A boundary error informed the final rule, so separated omissions are development data.
- Benchmarked [dual-path recovery](ARI06_CONSENSUS.md). Recall rose from 69.53% to 75.70% on 571 development scenarios (+468 correct, including 259 split/merge, 308 wrong unchanged). After one omission error on the first three Arabic–Latin works, freeze the revised rule and test Simon of Genoa and Mark of Toledo. Across 34 fresh scenarios recall rose from 57.69% to 77.69% with 20 existing errors and no new wrong or lost correct links. These provisional labels cover just 11 distinct fresh positive pairs.
- Benchmarked [recovery from either path](ARI06_RESCUE.md). Development recall reached 80.27% (+347 correct, 308 wrong unchanged). Across nine additional Arabic–Latin works the final replay gained 32 links, including 31 split/merge links, with no new errors. Seven works informed revisions. The last two unseen works gained 14 correct links with no new errors but have overlapping translator credits.
- Tested [interior span recovery and unattributed parallels](ARI06_TEXT_REUSE.md). The Book of Causes supplied all 116 correct interior proposals, with no new errors in 215 cases. Incomplete prior link IDs bound the additive gain at 75–116 across the previous 163 cases. Keep this experimental.
- `compact-alto-readings.yml` succeeded in [run 53029066970](https://github.com/CrispStrobe/CrispFolio/actions/runs/53029066970) (published & verified 10 oversized BLB ALTO line-reading derivatives at HF commit `7338264dd7401d4fdc4edb8103b890735247b4d3`; prior reviewed al-Kindī wikitext published at `4432db22a5fae8bde983cfe736b4d9fff619fa3c`). Hardened `tool/compact_alto_readings.py` and `tool/publish_arabico_latin_round4.py` with refresh-parent 409/412 retry + bounded backoff.
- `arabico-latin-round4.yml` succeeded in [run 53037438699](https://github.com/CrispStrobe/CrispFolio/actions/runs/53037438699) (published & SHA-256 read-back verified all 41/41 witnesses; `manifest: 17,617 → 17,658` at HF commit `1e3c66d4f22c4649e90fdc121a803594f1570283`, receipt `audit/arabico-latin-round4-2e93519df929acac.json`), verified by [`verify-expanded-dataset.yml` run 53039783232](https://github.com/CrispStrobe/CrispFolio/actions/runs/53039783232).
- Verified pinned HF publication receipts already recorded for `MED-SCHOLARLY-04` (`tool/scholarly_etext_published.json` → `4fa3ce10726e381c222b4ddebb894890ea8136b7`), `MED-CME-EXTRA` (`tool/scholarly_etext_cme-extra_published.json` → `2ec46ee49315e92b2434f6973d355e24c7e730a8`, 40 files), DBNL batches (`5ee259aaec1e967de09fd89eee766673860f0621`, `5e95b6576ad3a5025033374e1f77eeb1604a4edb`, `ead1b1ec204ff31312931a086df07c47433f2ada`), and documentary expansion ([run 52836155732](https://github.com/CrispStrobe/CrispFolio/actions/runs/52836155732)).

- **Crisp Diacritics `Niqqud Noto 2.009` pin.**
  - Pinned `Niqqud Noto 2.009` (`02ec713b...` from `CrispStrobe/crisp-diacritics` `a79c0721` / `v0.3.5`) in [`diacritics_fonts.dart`](../app/lib/data/diacritics_fonts.dart), bringing `HEB-HQ-2` `Pass 4H` phonological holam (`U+05B9`) restoration before shin dot (`U+05C1`) on non-mater consonants (fixing 48 literary-coalescence forms including `משה`, `במשה`, `שלש`, `בשלשה`, `השלשים`, `לרכש`, `יכבש`) plus 10 zero-conflict rabbinic commentary collocations (`+1,131 / −6` = `99.47%` precision on 8 CC0 commentaries, `+1,041` net exact across 86 Sefaria works, `+2` net on 18 Mishnah tractates, `23,213/23,213` canonical WLC verses exact, `−1,150` mismatches across 564,208 words in `HEB-HQ-1`). Verified in [`diacritics_fonts_test.dart`](../app/test/diacritics_fonts_test.dart).

- **DH Workbench Wave 7 (`DH-29`–`DH-32`) & `DH-07` OCS deferral.**
  - Shipped sortable KWIC concordance (`L1`–`L3`/`R1`–`R3`/`node`/`document`) & AntConc-style dispersion barcode plots (`kwicConcordance`, `kwicFromHits`, `DispersionPlotRow`, `folio concordance` / `corpus_kwic_concordance`), cumulative Vocabulary Growth Curves (`vocabularyGrowth`, Heaps's $K$/$\beta$, Zipf $\alpha$, `folio vocab-growth` / `corpus_vocab_growth`), and `CorpusGraph` (`Text-Fabric`) node/feature subcorpus slicing (`--graph-node=clause[typ=WayX]`) across `textometry`, `keyness`, `ngrams`, `vocab-growth`, and `concordance` in [`textometry.dart`](../packages/folio_core/lib/src/textometry.dart) and [`dh_commands.dart`](../packages/folio_tools/lib/src/commands/dh_commands.dart).
  - Shipped four-stream interactive critical apparatus editing (`addCriticalApparatusAnnotation`, `updatePackWithApparatus`, `folio annotate-apparatus` / `edit_critical_apparatus`, and the **Add apparatus entry** dialog in [`word_details.dart`](../app/lib/parts/details/word_details.dart)) plus the **KWIC & dispersion** barcode panel, clickable **Word cloud**, and **Vocabulary growth** chart in [`statistics_page.dart`](../app/lib/pages/statistics_page.dart).
  - Explicitly deferred Old Church Slavonic (OCS) in `DH-07` (`PLAN.md` & [`DH_WORKBENCH.md`](DH_WORKBENCH.md)). Verified in [`textometry_test.dart`](../packages/folio_core/test/textometry_test.dart), [`critical_edition_test.dart`](../packages/folio_core/test/critical_edition_test.dart), [`dh_workbench_test.dart`](../packages/folio_tools/test/dh_workbench_test.dart), [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart), and [`dh_workbench_ui_test.dart`](../app/test/dh_workbench_ui_test.dart).

- Added local dictionary selection directly below an empty Georges response. The [live reader test](../tool/GEORGES.md#personal-object-checks) now checks withheld suggestions as well as definitions.
- **Arabic Qāmūs dictionary (36,700 selected articles with root evidence, PR #394) & ETEXT reader recovery / catalogue search cache / ALTO backoff (PR #390).**
  - Integrated PR #394 (`qamus-ar` Tier B `CC-BY-SA-4.0` catalogue offer in [`lexicons.dart`](../packages/folio_import/lib/src/catalogue/lexicons.dart), unambiguous Arabic TEI root extraction in [`dictionary.dart`](../packages/folio_import/lib/src/dictionary.dart), `qamus-ar` Arabic RTL body styling in [`entries.dart`](../app/lib/parts/entries.dart), [`historical_dictionary.dart`](../packages/folio_core/lib/src/historical_dictionary.dart), and [`tool/qamus.py`](../tool/qamus.py) / [`tool/qamus_pack.dart`](../tool/qamus_pack.dart)), adding the missing German/French catalogue title & edition strings in [`german_titles.dart`](../app/lib/words/german_titles.dart) and [`french_titles.dart`](../app/lib/words/french_titles.dart).
  - Integrated PR #390 (EEBO-TCP misdeclared `.txt`/TEI XML reader recovery in [`build_dataset_index.py`](../tool/build_dataset_index.py), cached per-field author/title normalization in [`collections.dart`](../packages/folio_import/lib/src/collections.dart), bounded exponential 409/412 backoff & catalogue/receipt read-back verification in [`compact_alto_readings.py`](../tool/compact_alto_readings.py), and [`tool/benchmark_dataset_search.dart`](../tool/benchmark_dataset_search.dart) with the `unnecessary_import` lint fixed).

- **GRAPH-02/05/08 Modular `.tf` feature overlays (`mod=` parity), `GraphOverlayLibrary`, `docs/CORPUS_GRAPH.md`, & Tier A/B MCP gating (PR #396).**
  - Integrated PR #396 (`importTextFabricOverlay` / `importTextFabricOverlayZip`, `GraphOverlayLibrary` on `MemoryLibrary` & `mmap`-backed `FolderLibrary`, `folio overlays` / MCP `list_graph_overlays`, per-overlay licence chips in [`corpus_graph_page.dart`](../app/lib/pages/corpus_graph_page.dart), and [`docs/CORPUS_GRAPH.md`](CORPUS_GRAPH.md)).
  - Hardened Tier A/B store-mode gating across [`overlaysFor`](../packages/folio_tools/lib/src/library.dart), [`graph_commands.dart`](../packages/folio_tools/lib/src/commands/graph_commands.dart), and MCP `resources/list` + `resources/read` in [`mcp.dart`](../packages/folio_tools/lib/src/mcp.dart), marked `list_graph_overlays` `stores: true` (`readOnlyHint: false`), and added store-mode overlay isolation assertions in [`graph_mcp_doc_test.dart`](../packages/folio_tools/test/graph_mcp_doc_test.dart).

- **Crisp Diacritics `Polytonic Gentium 6.110` pin.**
  - Pinned `Polytonic Gentium 6.110` (`390e8b31...` from `CrispStrobe/crisp-diacritics` `ecbff1c7` / `v0.3.4`) in [`diacritics_fonts.dart`](../app/lib/data/diacritics_fonts.dart), bringing `GR-HQ-3` train-verified orthotone `ἔστι(ν)` triggers, exact-boundary relative `ὃ`/`οἳ`/`αἳ` rules, and targeted `Pass 5B-0` space restoration before circumflexes, orthotone `ἔστι(ν)`, and non-chain `σέ`/`σοί` (`97.23%` pitch-only precision across 37 editions, `+163` net bare words on the 10 paired works, `0` regressions on SBLGNT / UD / 40 `ss08` intact editions). Verified in [`diacritics_fonts_test.dart`](../app/test/diacritics_fonts_test.dart).

- **Small Modern Greek–German Wiktionary supplement (`wikt-el-de`, Tier B CC BY-SA 4.0).**
  - Added German Wiktionary kaikki/Wiktextract `Neugriechisch` export (410 records → **245 articles**, raw gzip 100,050 bytes, SHA-256 `bcb39a7c…`) via `tool/dictionaries.dart` pack builder and catalogue entry `wikt-el-de`.
  - Raw gzip mirrored at HF `65d3de722b41d53200ce1cef80ee556297eac646`; pack `packs/wikt-el-de.folio.gz` (39,948 bytes, SHA-256 `878bc1a8…`) at HF `f5e1c9974067329c0d8cc9fdcb8244fcb24332fe`. Modern Greek (`el`), explicitly not Ancient Greek; small supplement to FreeDict `ell-deu`. Updated matrix, source audit and aid test.

- **Automated OCL EEBO-TCP intake, title-excluded remaining batch 3.** Added `ocl-title-excluded-remaining-b03.json` with **200 further CC0 EEBO-TCP works** (46.1 MB) from Other 116, Literature and philosophy 78 and Hymns/poetry 6, all Anglican, including multiple works by James Stanley Derby. `early-modern-thought` now has **8,661 works** (35 Project Gutenberg + 8,626 EEBO-TCP, 3,324.5 MB). Published at `0c809ce` (200 new files, 46.1 MB); citation pins updated to `0c809ce`.

- **Automated OCL EEBO-TCP intake, title-excluded remaining batch 2.** Added `ocl-title-excluded-remaining-b02.json` with **200 further CC0 EEBO-TCP works** (27.3 MB) from Other 125, Literature and philosophy 62 and Hymns/poetry 13: Anglican 101, Presbyterian 51, Reformed 14, Quaker 14, Lutheran 10, Baptist 7 and Congregational 3. Includes works by Johan van Oldenbarnevelt, Johann Heinrich Alsted and John Dury. `early-modern-thought` now has **8,461 works** (35 Project Gutenberg + 8,426 EEBO-TCP, 3,278.4 MB). Published at `bd5350d` (200 new files, 27.3 MB); citation pins updated to `bd5350d`.

- **Automated OCL EEBO-TCP intake, title-excluded remaining batch 1.** Added `ocl-title-excluded-remaining-b01.json` with **200 further CC0 EEBO-TCP works** (98.1 MB) from Other 104, Literature and philosophy 85 and Hymns/poetry 11: Catholic 180 and Reformed 20, including multiple works by John Dryden. `early-modern-thought` now has **8,261 works** (35 Project Gutenberg + 8,226 EEBO-TCP, 3,251.1 MB). Published at `9231600` (200 new files, 98.1 MB); citation pins updated to `9231600`.

- **Strong’s Greek Dictionary (`strongs-greek`, Tier A public domain).**
  - Integrated Open Scriptures Strong Greek XML 1.4 (James Strong, 1890; XML by Ulrik Petersen; commit `0acd2f251c2d35ff8db2dece4e0593979d3ac223`): **5,624 Greek entries G1–G5624** with Greek headword, transliteration, pronunciation, derivation, definition, KJV translation and G/H cross-references rendered as plain text.
  - Added `tool/strongs_greek.py` and `tool/strongs_greek_pack.dart`; raw XML (2,636,209 bytes, SHA-256 `df928f01…`), README and generated TEI mirrored under `lexicons/a/strongs-greek/` at HF `44b0870f50d29c686dc75c73a34021f056344350`; pack `packs/strongs-greek.folio.gz` (743,539 bytes, SHA-256 `8589a709…`) at HF `3b56e8c79e91deccfacc1f45e48b1f78594e13d6`. Added catalogue entry, aid test, audit and matrix updates.

- **Latin WordNet 2.0 (`latin-wordnet`, Tier B CC BY-SA 4.0).**
  - Integrated the ThomasK81/latinwordnet2 CSV export (commit `a5620e46e81821d010ea88e1c778a0717f1a8c4f`): **36,294 Latin headwords** linked to English WordNet-style glosses, generated by `tool/lwn2.py` and packed by `tool/lwn2_pack.dart`.
  - Raw CSV archive (6,323,069 bytes, SHA-256 `eaf63af0…`) and gzip TEI mirrored under `lexicons/b/latin-wordnet/` at HF commit `5dea02478c0e6de3979363cb6ec3456e1b5a3943`; pack `packs/latin-wordnet.folio.gz` (15,354,942 bytes, SHA-256 `983bee49…`) at HF `3de481dcc67dbd9b4d6534153045498ae99a81b6`. Added catalogue entry, aid test, audit and matrix updates. Semantic lexicon, not a historical edition; Tier B download-only.

- **Automated OCL EEBO-TCP intake, title-excluded hymns and poetry batch 1.** Added `ocl-title-excluded-hymns-b01.json` with **200 further CC0 EEBO-TCP hymns and poems** (17.1 MB) from the title-excluded hymns/poetry slice: Anglican 159, Catholic 20, Presbyterian 16, Baptist 4 and Congregational 1, including multiple works by John Dryden (Annus Mirabilis, Absalom and Achitophel and others). `early-modern-thought` now has **8,061 works** (35 Project Gutenberg + 8,026 EEBO-TCP, 3,152.9 MB). Published at `258c5ab` (200 new files, 17.1 MB); citation pins updated to `258c5ab`.

- **Automated OCL EEBO-TCP intake, title-excluded core theological batch 8.** Added `ocl-title-excluded-core-b08.json` with **137 further CC0 EEBO-TCP works** (39.2 MB) from the title-excluded core subjects, all Puritan, including multiple works by Richard Baxter (The Defence of the Nonconformists Plea for Peace, The Nature and Immortality of the Soul Proved and others). Subjects: Christian life and society 65, church history/lives 22, controversy/apologetics 21, devotion/prayer 8, church records/order 6, Bible commentary 5, sermons 5, theology 3 and Bibles/study helps 2. `early-modern-thought` now has **7,861 works** (35 Project Gutenberg + 7,826 EEBO-TCP, 3,135.8 MB). Published at `be08c8a` (137 new files, 39.2 MB); citation pins updated to `be08c8a`.

- **Döderlein French synonymes edition (`doederlein-synonymes-fr`, Tier A).**
  - Added Project Gutenberg #73700, Louis Döderlein’s *Manuel de synonymie latine* (French edition by Th. Leclaire, Paris 1865): **3,311 synonym-headed entries** in Latin with French explanations, extracted by `tool/doederlein_fr.py` and packed by `tool/doederlein_fr_pack.dart` (368,018 bytes, SHA-256 `18cb03c6…`).
  - Raw PG text and generated TEI mirrored at HF `a8e00031f20b32b3e025a56f9e4e2454498e4e0e`; pack pinned at HF `c9dbe69f4446dfaa567e0b4c529900b2c45a5d7b`. Added catalogue entry, aid tests, audit/matrix updates and source-audit row. French target; not a full Latin→French dictionary.

- **German–Latin and English–Latin FreeDict dictionaries (reverse target-Latin pairs, Tier B).**
  - Added `freedict-deu-lat` (11,906 German→Latin headwords, FreeDict+WikDict 2026.12.07, CC BY-SA 4.0) and `freedict-eng-lat` (3,026 English→Latin headwords, Ergane/FreeDict 0.1.2, GPL-2.0-or-later): packs 1,646,994 bytes (SHA-256 `4289db19…`) and 285,160 bytes (SHA-256 `c7811c20…`).
  - Raw `.src.tar.xz`, extracted TEI and metadata mirrored under `lexicons/b/freedict-deu-lat/` and `lexicons/b/freedict-eng-lat/` at HF commit `917629c412e0796f39edfdb781c986ab0a79d47b`; packs at HF commit `26f52e2af4cea1cfdb4feeb8c309e8bdf04f5fc9`. Added specs, catalogue entries, aid tests, audit/matrix updates. Tier B download-only; reverse directions for the Latin target.

- **Automated OCL EEBO-TCP intake, title-excluded core theological batch 7.** Added `ocl-title-excluded-core-b07.json` with **200 further CC0 EEBO-TCP works** (61.0 MB) from the title-excluded core subjects: Puritan 190, Quaker 5, Anglican 4 and Congregational 1. Subjects: Christian life and society 96, controversy/apologetics 38, church history/lives 20, sermons 17, Bible commentary 10, devotion/prayer 7, theology 5, Bibles/study helps 4 and church records/order 3. Includes multiple further works by George Fox. `early-modern-thought` now has **7,724 works** (35 Project Gutenberg + 7,689 EEBO-TCP, 3,096.7 MB). Published at `597dbcc` (200 new files, 61.0 MB); citation pins updated to `597dbcc`.

- **Modern Greek–German and Modern Greek–English FreeDict+WikDict dictionaries (Tier B).**
  - Added `freedict-ell-deu` (18,605 headwords, CC BY-SA 4.0) and `freedict-ell-eng` (43,252 headwords, CC BY-SA 4.0), both generated from Wiktionary via DBnary by Karl Bartel/WikDict, FreeDict 2026.12.07. Pack `packs/freedict-ell-deu.folio.gz` (1,778,240 bytes, SHA-256 `6f3b0c5e…`) and `packs/freedict-ell-eng.folio.gz` (3,915,527 bytes, SHA-256 `63ecfe28…`).
  - Raw `.src.tar.xz`, extracted TEI, README/COPYING/ChangeLog and metadata mirrored under `lexicons/b/freedict-ell-deu/` and `lexicons/b/freedict-ell-eng/` at HF commit `fc692b677d9c3dbaaba62c9635485c661bb25562`; packs pinned at HF commit `c9f9fda8c91905e822dd54057ed633471d3d2431`. Added `tool/freedict_pack.dart` specs, catalogue entries, aid tests, audit and matrix updates. Tier B download-only, omitted from store builds; Modern Greek (el), not Ancient Greek (grc).

- **Automated OCL EEBO-TCP intake, title-excluded core theological batch 6.** Added `ocl-title-excluded-core-b06.json` with **200 further CC0 EEBO-TCP works** (54.4 MB) from the title-excluded core subjects: Anglican 96, Puritan 94, Quaker 7 and Congregational 3. Subjects: Christian life and society 96, church history/lives 42, controversy/apologetics 32, Bible commentary 7, sermons 7, church records/order 6, creeds/catechisms 4, devotion/prayer 3, theology 2 and Bibles/study helps 1. Includes multiple further works by George Fox. `early-modern-thought` now has **7,524 works** (35 Project Gutenberg + 7,489 EEBO-TCP, 3,035.7 MB). Published at `ad4f114` (200 new files, 54.4 MB); citation pins updated to `ad4f114`.

- **Gesenius–Buhl 1915 German–Hebrew/Aramaic reverse index (`gesenius-buhl-index-de`).**
  - Derived 7,071 German-headword entries (7,074 index rows minus section title and empty rows) from the RBT Gesenius–Buhl index section, with page/scan notes; added `tool/gesenius_index.py`, `tool/gesenius_index_pack.dart`, catalogue entry and aid test. Explicitly a reverse index, not a German→Hebrew translation dictionary.
  - Raw parent JSONL, README/LICENSE and generated TEI mirrored under `lexicons/a/gesenius-buhl-index-de/` at HF `6312a1d06dca9fdb9109c90e31ee96a2068b910e`; pack `packs/gesenius-buhl-index-de.folio.gz` (641,083 bytes, SHA-256 `f02a6538…`) at HF `ecdd1dc6ace06a52a62a1608023f1c5c1ef18fcd`.

- **Horae Latinae (1901) OCR candidate dictionary (`horae-latinae`, Tier A).**
  - Added `tool/horae.py` and `tool/horae_pack.dart` for Robert Ogilvie’s *Horae Latinae: Studies in Synonyms and Syntax* (ed. Alexander Souter, 1901; Internet Archive OCR SHA-256 `771e5575…`): **462 English-headword articles** with Latin synonym/syntax explanations and citations, all marked `needs_review`. This is a Latin usage reference, not a Latin→English headword dictionary.
  - Raw OCR and generated TEI mirrored under `lexicons/a/horae-latinae/` at HF commit `73d4881cb145c7f849d42e86bdb9d1295604f9f6`; pack `packs/horae-latinae.folio.gz` (376,834 bytes, SHA-256 `10bf403d…`) at HF commit `94fd2274da6299e91d391a004747b56d4742179c`. Added catalogue entry, aid test and audit/matrix updates.

- **Automated OCL EEBO-TCP intake, title-excluded core theological batch 5.** Added `ocl-title-excluded-core-b05.json` with **200 further CC0 EEBO-TCP works** (50.7 MB) from the title-excluded core subjects: Anglican 190 and Quaker 10. Subjects: Christian life and society 78, controversy/apologetics 46, church history/lives 45, sermons 8, Bibles/study helps 6, devotion/prayer 6, church records/order 5, Bible commentary 3, theology 2 and creeds/catechisms 1. Includes multiple works by George Fox. `early-modern-thought` now has **7,324 works** (35 Project Gutenberg + 7,289 EEBO-TCP, 2,981.3 MB). Published at `37b645d` (200 new files, 50.7 MB); citation pins updated to `37b645d`.

- **Automated OCL EEBO-TCP intake, title-excluded core theological batch 4.** Added `ocl-title-excluded-core-b04.json` with **200 further CC0 EEBO-TCP works** (63.1 MB) from the title-excluded core subjects: Anglican 184, Quaker 10, Presbyterian 4 and Puritan 2. Subjects: Christian life and society 75, controversy/apologetics 54, church history/lives 47, sermons 7, church records/order 6, Bibles/study helps 6, Bible commentary 2, devotion/prayer 2 and theology 1. `early-modern-thought` now has **7,124 works** (35 Project Gutenberg + 7,089 EEBO-TCP, 2,930.6 MB). Published at `ca1d271a46eebc4f6cdd525753da99d5ff0f6bc5` (200 new files, 63.1 MB); citation pins updated to `ca1d271a46eebc4f6cdd525753da99d5ff0f6bc5`.

## 2026-12-31

- **CAT-10 Variant passage researcher (structured retrieval candidates & benchmarks).**
  - Added [`variant_passage_researcher.dart`](../packages/folio_core/lib/src/variant_passage_researcher.dart)
    (`VariantPassageQuery`, `VariantPassageQuery.fromSelection`, `VariantQueryTerm`,
    `VariantPassageCandidate`, `VariantSearchReport`, `searchVariantPassages`,
    `evaluateVariantResearcher`) supporting required/optional term slots, synonym/reading
    alternatives, `surface`/`lemma`/`root` layers with explicit missing-layer warnings, Arabic
    clitic-aware matching, minimum term coverage, token window width, `unordered`/`ordered`
    constraints, and optional cross-passage spans, linking exact `[startToken, endToken)` source
    spans and tagging every hit as an unreviewed retrieval candidate (`QuotationReviewStatus.candidate`)
    with transparent score breakdowns (benchmarked for precision/recall and boundary behavior on
    independent Arabic quotation and historical-translation fixtures in
    [`variant_passage_researcher_test.dart`](../packages/folio_core/test/variant_passage_researcher_test.dart)).
  - Registered `variant-passages` / `research_variant_passages` (supporting `scope:<name|facet-expr>`)
    in [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart)
    (tested in [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart)) and added the
    selection-seeded `Research variants` dialog (`_VariantPassageResearchDialog`) to
    [`passage_details.dart`](../app/lib/parts/details/passage_details.dart) with German/French
    translations and widget tests in
    [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- **Crisp Diacritics `Polytonic Gentium 6.109` pin.**
  - Pinned `Polytonic Gentium 6.109` (`fdbe3e31...` from `CrispStrobe/crisp-diacritics` `c1bdf313` / `v0.3.3`) in [`diacritics_fonts.dart`](../app/lib/data/diacritics_fonts.dart), bringing `GR-HQ-2` obligatory partial-word Ancient Greek phonological rules (`οὔ` before punctuation, orthotone `ἔστι(ν)` after `εἰ`/`καί`/`ὡς`, proclitic acutes before unaccented enclitics, paroxytone + disyllabic `ἐστί(ν)`/`εἰσί(ν)` retention, and circumflex/precomposed-accent `Pass 5B-0` recognition; `95.12%` precision across 37 editions, `0` `ss08` / SBLGNT / UD regressions). Verified in [`diacritics_fonts_test.dart`](../app/test/diacritics_fonts_test.dart).

- **GRAPH-01–08 Annotated corpus graph, Text-Fabric I/O, zero-copy `mmap` runtime, `GraphQuery`, MCP resources/prompts, Doc4CF & Reader UI.**
  - Added native `FOLIO1` `graph.*` sections, stand-off `FOLIOL1` `.folio-layer` overlays (`GraphOverlay`), and binary-indexed `Pack.annotationsInRange` in [`corpus_graph.dart`](../packages/folio_core/lib/src/corpus_graph.dart) and [`pack.dart`](../packages/folio_core/lib/src/pack.dart) (`GRAPH-01`, tested in [`corpus_graph_test.dart`](../packages/folio_core/test/corpus_graph_test.dart)).
  - Added pure-Dart bidirectional `.tf` I/O (`parseTfFile`, `importTextFabric`, `exportTextFabric`, ZIP import/export) and graph-preserving TEI/PAGE ingestion in [`text_fabric.dart`](../packages/folio_import/lib/src/text_fabric.dart) (`GRAPH-02`, tested in [`text_fabric_test.dart`](../packages/folio_import/test/text_fabric_test.dart)).
  - Added POSIX `dart:ffi` read-only `mmapReadOnlyFile` wired into `FolderLibrary` (`mmap_io.dart`, `mmap_test.dart`), `LazyPackReader` LRU section-range pager (`lazy_pack.dart`), and repeatable `tool/graph_benchmark.dart` (`GRAPH-03`).
  - Added pure-Dart structural/topological `GraphQuery` engine (`[[`, `]]`, `&&`, `<>`, `==`, `||`, `<:`, `:>`, `<<`, `>>`, `=:`, `:=`, `::`, directed/valued/bounded-transitive edges, `/without/`, `/with/`, `/or/`, 1D/2D `aggregate()`) in [`graph_query.dart`](../packages/folio_core/lib/src/graph_query.dart) (`GRAPH-04`, tested in [`graph_query_test.dart`](../packages/folio_core/test/graph_query_test.dart)).
  - Added 8 unified CLI/MCP graph commands (`profile`/`describe_corpus`, `features`/`list_features`, `values`/`feature_values`, `graph-search`/`search_graph` with `CAT-07` `scope:` resolution, `node`/`inspect_node`, `traverse`/`traverse_graph`, `graph-aggregate`/`aggregate_graph`, `doc`/`document_corpus`) in [`graph_commands.dart`](../packages/folio_tools/lib/src/commands/graph_commands.dart) and extended [`mcp.dart`](../packages/folio_tools/lib/src/mcp.dart) with `resources/*` and `prompts/*` (`GRAPH-05`).
  - Added offline deterministic `CorpusProfile` (`corpus_profile.dart`, `GRAPH-06`) and opt-in execution-verified Doc4CF enrichment (`corpus_doc.dart`, `GRAPH-07`, enforcing `forbidsAiDocumentation` no-AI guards and tagging AI prose `ai-generated / unreviewed`), tested in [`graph_mcp_doc_test.dart`](../packages/folio_tools/test/graph_mcp_doc_test.dart).
  - Shipped [`corpus_graph_page.dart`](../app/lib/pages/corpus_graph_page.dart) (Schema & Features drill-down, interactive `levUp`/`levDown`/edge node walking, inline `Group by` aggregation, TSV/Markdown export, EN/FR/DE i18n, tested in [`corpus_graph_page_test.dart`](../app/test/corpus_graph_page_test.dart)) and qualified end-to-end against both the Munich BSB Cod. hebr. 106 f. 32v TEI witness (`tool/qualify_graph_stack.dart`) and the full **`CenterBLC/N1904` 1.0.0** Greek NT `.tf` corpus (61 `.tf` files, 84.04 MB → 101.62 MB `FOLIO1`, 137,779 words, 497,525 nodes, 0 warnings; `LazyPackReader` 21,433 / 106,556,860 bytes; `mmap` open 51 ms / ~0 kB RSS delta vs. heap 134 ms / +105,972 kB; `clause <> verse` = 2,628 hits in 181 ms; `discontinuous clause + aorist verb` = 8,247 hits in 134 ms; `indicative verb -parent> wg` = 15,617 hits in 102 ms; `discontinuous phrase` aggregation = 7,299 hits in 31 ms).

- **CAT-09 Guided structured query builder and formula-safe search-result TSV/XLSX export.**
  - Added [`search_export.dart`](../packages/folio_core/lib/src/search_export.dart)
    (`GuidedQuerySpec`, `GuidedQueryTerm`, `expandArabicClitics`, `QueryLayerAudit`,
    `buildSearchResultExport`, `exportSearchResultsTsv`, `exportSearchResultsXlsx`) compiling
    mixed `form`/`exact`/`lemma`/`root` terms, alternatives, wildcards, Arabic clitic-aware
    proclitic expansion, and ordered/unordered proximity onto CrispFolio's `Query` AST, auditing
    missing pack layers, flagging cross-page spans (`crossesPageBoundary`), and exporting
    formula-safe TSV and two-sheet OOXML `.xlsx` (`Results`, `Info`) with explicit row-limit
    truncation disclosure and zero extra data transfer (tested in
    [`search_export_test.dart`](../packages/folio_core/test/search_export_test.dart)).
  - Registered `search-export` / `export_search_results` in
    [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart) (tested
    in [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart)) and added the
    `_GuidedQueryBuilderDialog` + `Export TSV` / `Export XLSX` actions to
    [`search_page.dart`](../app/lib/pages/search_page.dart) with German/French translations and
    widget tests in [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- **CAT-08 Structured Arabic personal-name queries and contradiction evidence.**
  - Added [`arabic_names.dart`](../packages/folio_core/lib/src/arabic_names.dart)
    (`ArabicNameProfile`, `ArabicNameQuery`, `ArabicNameMatch`, `ArabicNameDirectory`,
    `parseArabicPersonalName`) modelling classical `kunya`, `ism`, `nasab`, `laqab`, `nisba`, and
    `shuhra` aliases with `loose` (hamza/transliteration/bounded Arabic rasm OCR tolerance) and
    `strict` matching, death-date bounds applied exclusively against reviewed
    `HistoricalDateKind.death` metadata, and explicit matched vs. incompatible component evidence
    never presented as identity verdicts (tested in
    [`arabic_names_test.dart`](../packages/folio_core/test/arabic_names_test.dart)).
  - Registered `arabic-names` / `search_arabic_names` in
    [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart) (tested
    in [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart)) and added the structured
    Arabic personal-name panel with loose/strict toggle and contradiction highlighting to
    [`names_page.dart`](../app/lib/pages/names_page.dart) with German/French translations and
    widget tests in [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- **Unabridged Brown-Driver-Briggs Hebrew–English Lexicon (`bdb-unabridged`, Tier A).**
  - Integrated the public-domain unabridged BDB transcription from `eliranwong/unabridged-BDB-Hebrew-lexicon` (commit `6e8326c6884f8ef1399c7a365d660da9bb9e2d01`, sourced from Tim Morton/Bible Analyzer): **10,022 entries** with Strong numbers where supplied, separate from and fuller than the existing skeletal OpenScriptures `bdb` entry.
  - Added `tool/bdb_unabridged.py` (pinned CSV SHA-256 `5e865974…`), `tool/bdb_unabridged_pack.dart`; HTML/navigation stripped to plain Unicode. Raw CSV ZIP (6,735,645 bytes, SHA-256 `056276bd…`), README and generated TEI mirrored at HF commit `350d74ffd6d84e2a59fc229e09c1f6c4a0cf4d05`; pack `packs/bdb-unabridged.folio.gz` (3,598,195 bytes, SHA-256 `8a02f4db…`) at HF commit `9d054e63ecc6f6e6da23cf6b3f674e0a1281c4ca`. Added catalogue entry, aid test, audit and matrix updates.

- **Automated OCL EEBO-TCP intake, title-excluded core theological batch 3.** Added `ocl-title-excluded-core-b03.json` with **200 further CC0 EEBO-TCP works** (19.3 MB) from the title-excluded core subjects: Anglican 122, Quaker 61 and Presbyterian 17. Subjects: Christian life and society 104, controversy/apologetics 45, church history/lives 35, sermons 6, church records/order 5, devotion/prayer 2, Bible commentary 2 and theology 1. `early-modern-thought` now has **6,924 works** (35 Project Gutenberg + 6,889 EEBO-TCP, 2,867.4 MB). Published at `37a38e6` (200 new files, 19.3 MB); citation pins updated to `37a38e6`.

- **Full Gesenius–Tregelles 1857 added; Gesenius repositories compared.**
  - Compared RBT, yesudas/bible-dictionary-app, machshev/gesenius-lexicon, CambridgeSemiticsLab/Gesenius_data and Bohooslav/gesenius. RBT had only 7,506 short Gesenius–Tregelles extracts; yesudas contains a **full 8,642-word Tregelles transcription** (one empty פ row; 8,641 nonempty entries) under the repository's MIT licence, underlying print public domain.
  - Added `gesenius-hebrew-en` (yesudas commit `da1cd42f36dc75affa0dae8ff8b43972b1c08c7e`) with HTML paragraphs converted to plain Unicode by `tool/gesenius_full.py`; raw repository subset archive, LICENSE/README and generated TEI mirrored at HF commit `ddb79d5815f20e162d54ea88a3aea4d9eae113ab`; pack `packs/gesenius-hebrew-en.folio.gz` (2,234,932 bytes, SHA-256 `199c7770…`) pinned at HF `1f0eed2ac6a33b25652c2c6de8b9f8f419c1ec9a`. Added catalogue entry, aid tests and audit/matrix/source-audit comparison. Not independently collated against printed page scans.
  - Ruled out for now: machshev has only a 620-entry Robinson 1854 machine-review pilot (not full); CambridgeSemiticsLab is linguistic analysis/BHSA data, not a lexicon; Bohooslav is Gesenius' Hebrew Grammar, not the dictionary.

- **Automated OCL EEBO-TCP intake, title-excluded core theological batch 2.** Added `ocl-title-excluded-core-b02.json` with **200 further CC0 EEBO-TCP works** (28.1 MB) from the title-excluded core subjects: Presbyterian 118, Quaker 42, Congregational 21 and Baptist 19. Subjects: Christian life and society 92, church history/lives 46, controversy/apologetics 36, church records/order 10, sermons 7, Bible commentary 3, devotion/prayer 2, theology 2, creeds/catechisms 1 and Bibles/study helps 1. `early-modern-thought` now has **6,724 works** (35 Project Gutenberg + 6,689 EEBO-TCP, 2,848.2 MB). Published at `e6a561c` (200 new files, 28.1 MB); citation pins updated to `e6a561c`.

- **Automated OCL EEBO-TCP intake, title-excluded core theological batch 1.** Extended `tool/ocl_eebo_intake.py` with `--include-title-excluded` and added `ocl-title-excluded-core-b01.json` with **200 further CC0 EEBO-TCP works** (101.7 MB) from the core theological subjects that the default title filter had excluded: Catholic 126, Reformed 61, Lutheran 10, Puritan 2 and Anglican 1. Subjects: church history/lives 71, Christian life and society 50, controversy/apologetics 45, devotion/prayer 9, Bibles/study helps 6, sermons 5, church records/order 4, Bible commentary 4, creeds/catechisms 3 and theology 3. `early-modern-thought` now has **6,524 works** (35 Project Gutenberg + 6,489 EEBO-TCP, 2,820.0 MB). Published at `1959115` (200 new files, 101.7 MB); citation pins updated to `1959115`.

- **RBT Fürst 1867 and Gesenius–Tregelles 1857 Hebrew–English dictionaries.**
  - Added `fuerst-1867-en` (Julius Fürst, *A Hebrew & Chaldee Lexicon to the Old Testament*, trans. Samuel Davidson, 1867): **12,293 entries** (11,443 Hebrew + 850 Aramaic; 1,094 cross-references), full RBT transcription with page scans and Strong links. Built `tool/rbt_hebrew_extra.py` and `tool/rbt_extra_pack.dart`; pack `packs/fuerst-1867-en.folio.gz` (3,257,135 bytes, SHA-256 `5920053f…`).
  - Added `gesenius-tregelles-en` (Gesenius, *Hebrew and Chaldee Lexicon*, trans. S. P. Tregelles, 1857): **7,506 short extracts**, all marked `needs_review`; pack `packs/gesenius-tregelles-en.folio.gz` (960,787 bytes, SHA-256 `434fe9d3…`). Not full articles; page scans retained in notes.
  - Raw extracted JSONL, README/LICENSE/CITATION and generated TEI for both mirrored under `lexicons/a/fuerst-1867/` and `lexicons/a/gesenius-tregelles-1857/` at HF commit `25af4ef850988021b3ad9e4322e8ea63c4b1d4aa`; packs pinned at HF commit `560ff04527d9c01af7d32f43b4676914f31955e7`. Added catalogue entries, aid tests, audit and matrix updates; release zip already mirrored with Gesenius–Buhl.

- **Döderlein Latin synonymes added (`doederlein-synonymes`, Tier A).**
  - Integrated Project Gutenberg eBook #33197, *Döderlein’s Hand-book of Latin Synonymes* (translated by H. H. Arnold, Andover 1875, public domain in the USA): 1,948 source blocks (594 main articles + 1,354 redirects) expanded to **3,535 synonym-headed entries** pointing at their articles.
  - Added `tool/doederlein.py` (pinned PG text SHA-256 `213e18ea…`), `tool/doederlein_pack.dart` and `tool/test_doederlein.py`; generated TEI `doederlein-1875.xml` (2.2 MB). Raw PG text + TEI mirrored at HF commit `9ad4c34b7268bfb53f52dc4379e454a1f267017c`; pack `packs/doederlein-synonymes.folio.gz` (371,101 bytes, SHA-256 `fb9a4493…`) pinned at HF commit `fa656ad8cb69a178239320b319401f6dee1cda99`. Added catalogue entry and aid tests. Updated the Latin reference audit, matrix and PLAN (Smith & Hall, Horae Latinae, Forcellini, Du Cange scans remain the next public-domain leads; modern editions held).

- **Automated OCL EEBO-TCP intake, final non-excluded extra slice.** Added `ocl-remaining-extra-b01.json` with **133 further CC0 EEBO-TCP works** (31.1 MB) from Other 99 and Literature and philosophy 34: Puritan 121 and Anglican 12, including multiple further works by John Taylor. `early-modern-thought` now has **6,324 works** (35 Project Gutenberg + 6,289 EEBO-TCP, 2,718.4 MB). Published at `19bbb81` (133 new files, 31.1 MB); citation pins updated to `19bbb81`.

- **Ingerslev 1853 Latin–German OCR candidate dictionary (`ingerslev-de`).**
  - Downloaded the pinned ETH PDM OCR of C. F. Ingerslev, *Lateinisch-deutsches Schulwörterbuch* (Braunschweig 1853; ETH Rar 43608; SHA-256 `6a058a2653dbd117254b4e082eecf0096c7034234cac9ad31dc8f64b461b699d`). Added `tool/ingerslev.py` producing **21,169 heuristic candidate entries** marked `needs_review`, retaining OCR line numbers and page markers; added `tool/ingerslev_pack.dart` and a 3,365,949-byte pack (`4f1938f8…`).
  - Raw OCR, candidate JSONL, generated TEI and metadata mirrored under `lexicons/a/ingerslev-1853/` at HF commit `a7c78ea662db43b14bd00db9f385dd3a0be89656`; pack pinned at `cad36a152ffff521d3f88107b316a3bf07a7ef0b`. Added catalogue entry `ingerslev-de`, aid tests, audit/matrix entries and extracted-script tests.
  - Audited the requested Latin titles in `docs/LEXICON_SOURCES.md`: Lewis & Short is already installed; Blaise, Firminus Verris, Souter and the Montepessulanus edition are modern/held; Du Cange's École des chartes XML is CC BY-NC-ND 2.0 France (excluded); Smith & Hall, Döderlein, Horae Latinae and Forcellini remain public-domain scan/reference leads.

- **Automated OCL EEBO-TCP intake, broader early-modern thought batch 6.** Added `ocl-extra-thought-b06.json` with **200 further CC0 EEBO-TCP works** (79.8 MB) from Other 150 and Literature and philosophy 50: Puritan 101 and Anglican 99. Includes multiple further works by John Taylor. `early-modern-thought` now has **6,191 works** (35 Project Gutenberg + 6,156 EEBO-TCP, 2,687.3 MB). Published at `09c47d2` (200 new files, 79.8 MB); citation pins updated to `09c47d2`.

- **Dehkhoda Persian–English lexicon (AI-assisted, Tier B CC BY-SA 4.0).**
  - Integrated `dehkhoda-fa-en` from `Maani/Dehkhoda-Lexicon` (revision `201a7147736f15d8464cbb590f51a7e3449e76c0`): **19,895 rows / 19,529 unique Persian headwords**, each with synonyms/antonyms and AI-assisted English glosses. Preserved all rows and homographs; clearly labelled as AI-assisted synonym/antonym glosses, not a full translation of Dehkhoda’s definitions.
  - Raw JSON (9,913,321 bytes, SHA-256 `530fb457…`), README and generated TEI (9.9 MB) mirrored at HF commit `39b02811ea746be38654e2e1c353e4e90e00f7ec`; pack `packs/dehkhoda-fa-en.folio.gz` (3,570,129 bytes, SHA-256 `aad92799…`) pinned at HF commit `e0b529deaf517059e5255ffe3d4fe0316f17e937`. Added `tool/dehkhoda.py`, `tool/dehkhoda_pack.dart`, catalogue entry and aid test.
  - Corrected the matrix/audit warning for Du Cange: the raw TEI availability states **CC BY-NC-ND 2.0 France**, so it is excluded (ND), not merely Tier B NC-SA. Remaining Persian→German and Latin-target scan gaps are still tracked in the matrix.

- **Automated OCL EEBO-TCP intake, broader early-modern thought batch 5.** Added `ocl-extra-thought-b05.json` with **200 further CC0 EEBO-TCP works** (86.5 MB), all Anglican, from Other 130 and Literature and philosophy 70, including multiple works by John Taylor (A Dog of Vvar, The Great Eater of Kent, The Needles Excellency and others). `early-modern-thought` now has **5,991 works** (35 Project Gutenberg + 5,956 EEBO-TCP, 2,607.5 MB). Published at `2f44efe` (200 new files, 86.5 MB); citation pins updated to `2f44efe`.

- **Six FreeDict Tier B dictionaries (Arabic/Turkish/Modern Greek/Latin pairs, GPL/CC BY-SA).**
  - Added `freedict-ara-eng` (Arabeyes, 52,996 headwords, GPL-2.0-or-later), `freedict-tur-eng` (1,026, GPL-2.0-or-later), `freedict-tur-deu` (941, GPL-2.0-or-later), `freedict-ell-lat` (Modern Greek→Latin, 10,783, CC BY-SA 4.0), `freedict-lat-deu` (Humenda, 5,500, GPL-3.0-or-later) and `freedict-lat-eng` (2,305, GPL-2.0-or-later).
  - Raw `.src.tar.xz` archives, extracted TEI, README/COPYING/AUTHORS/ChangeLog mirrored under `lexicons/b/freedict-*/` at HF commit `7798ec4e88e35051cf5d398cdf4cd18510cc25c9`; packs/index at HF commit `605ea28177cd4fb6723ee2c145f1dd687cb1b327`. Added `tool/freedict_pack.dart`, `tool/mirror_lexicon_sources.py` entries, catalogue entries and aid tests. All are Tier B download-only, omitted from store builds; `freedict-ell-lat` is Modern Greek, not Ancient Greek.

- **Automated OCL EEBO-TCP intake, broader early-modern thought batch 4.** Added `ocl-extra-thought-b04.json` with **200 further CC0 EEBO-TCP works** (117.2 MB) from Other 108 and Literature and philosophy 92: Anglican 198 and Baptist 2. Includes works by Richard Overton and multiple works by John Taylor. `early-modern-thought` now has **5,791 works** (35 Project Gutenberg + 5,756 EEBO-TCP, 2,521.0 MB). Published at `9350ac1` (200 new files, 117.2 MB); citation pins updated to `9350ac1`.

- **Gesenius–Buhl 1915 Hebrew/Aramaic → German and labelled English translation (RBT, CC BY 4.0).**
  - Integrated the Real Bible Translation Project's CC BY 4.0 Gesenius–Buhl dataset (`https://github.com/matt1260/rbt-hebrew-lexicons` release v2.0.0): **9,489 Hebrew + 748 Aramaic = 10,237 lexical entries** with German historical text, page scans, Strong's links and an explicitly labelled AI English translation. Prefatory matter, corrections, abbreviations and the German–Hebrew index are excluded from the Hebrew→target packs.
  - Added `tool/gesenius_buhl.py` (pinned JSONL SHA-256 `ba98505d…`, XML/TEI converter) and `tool/gesenius_buhl_pack.dart`; generated `gesenius-buhl-de.xml` (7,454,681 bytes, SHA-256 `83e44c65…`) and `gesenius-buhl-en.xml` (7,939,492 bytes, SHA-256 `b0a547cc…`). Built packs `packs/gesenius-buhl-de.folio.gz` (2,779,389 bytes, SHA-256 `b4cb3c16…`) and `packs/gesenius-buhl-en.folio.gz` (2,821,836 bytes, SHA-256 `212d43a4…`).
  - Mirrored the raw RBT release ZIP (27,053,943 bytes, SHA-256 `fbe29e9f…`), extracted JSONL (5,821,890 bytes, SHA-256 `ba98505d…`), README/LICENSE/CITATION/manifest and generated TEI under `lexicons/a/gesenius-buhl/` at HF commit `e9a04dd470211d17bfcc739e7ce6cf763453578d`; packs/index pinned at HF commit `436e49e58574ab8a89a611fb3887e177a4f60d12`. Added catalogue entries `gesenius-buhl-de` and `gesenius-buhl-en` (Tier A CC BY 4.0), aid tests and the [six-language × three-target lexicon matrix](LEXICON_MATRIX.md) documenting remaining Persian/Turkish/Greek/Latin gaps and scan leads.

- **Twelve more ancient/medieval Wiktionary dictionaries (Tier B, HF-mirrored).**
  - Added English Wiktionary kaikki/Wiktextract exports with raw gzip mirrors under `lexicons/b/` at HF commit `f8ec9de6a16c57e5f49cb5fc820fc38b08a71cac` and packs/index at HF commit `483c084bc5817e09b434f6fc62d54d456f287e0d`:
    - `wikt-ang` Old English (68,904 records; 16,303 articles; pack 2,367,140 bytes)
    - `wikt-egy` Ancient Egyptian (5,459 records; 4,814 articles; pack 602,964 bytes)
    - `wikt-peo` Old Persian (587 records; 524 articles; pack 83,215 bytes)
    - `wikt-hit` Hittite (515 records; 468 articles; pack 78,636 bytes)
    - `wikt-sga` Old Irish (6,716 records; 3,324 articles; pack 498,701 bytes)
    - `wikt-osx` Old Saxon (2,337 records; 1,808 articles; pack 216,667 bytes)
    - `wikt-cu` Old Church Slavonic (4,635 records; 3,471 articles; pack 473,683 bytes)
    - `wikt-orv` Old East Slavic (901 records; 698 articles; pack 95,980 bytes)
    - `wikt-pro` Old Occitan (695 records; 596 articles; pack 67,539 bytes)
    - `wikt-mga` Middle Irish (794 records; 609 articles; pack 80,739 bytes)
    - `wikt-wlm` Middle Welsh (1,164 records; 492 articles; pack 59,134 bytes)
    - `wikt-nci` Classical Nahuatl (4,697 records; 2,683 articles; pack 354,408 bytes)
  - All are CC BY-SA 4.0, Tier B (download-only, omitted from store builds), with raw SHA-256 digests in `tool/lexicon_sources_audit.json` and sources/metadata mirrored. Added catalogue entries, source URLs, German/French localisations, language names and aid tests for all twelve; the existing seven ancient packs remain available at the new pack revision.

- **Automated OCL EEBO-TCP intake, broader early-modern thought batch 3.** Added `ocl-extra-thought-b03.json` with **200 further CC0 EEBO-TCP works** (71.3 MB) from Literature and philosophy 82 and Other 118: Anglican 40, Catholic 39, Reformed 38, Presbyterian 36, Quaker 18, Lutheran 15, Baptist 10 and Congregational 4. Includes multiple works by Desiderius Erasmus (Moriæ Encomium, Seven New Colloquies, Catonis Disticha and others). `early-modern-thought` now has **5,591 works** (35 Project Gutenberg + 5,556 EEBO-TCP, 2,403.8 MB). Published at `1a86976` (200 new files, 71.3 MB); citation pins updated to `1a86976`.

- **al-Qāmūs al-muḥīṭ ILC4CLARIN sections integrated (qamus-ilc-pilot, Tier B, HF-mirrored).**
  - Synthesized the four individually CC BY-SA 4.0 checked ILC4CLARIN Arabic XML sections (ILC-98 hamza, ILC-110 sīn, ILC-115 wāw, ILC-128 yāʾ) with `tool/qamus.py`: **1,222 + 2,031 + 1,865 + 1,653 = 6,771 articles**; generated TEI `qamus.xml` (4,021,913 bytes, SHA-256 `f0417bf19b20fd15db492b462c5d22f02712d9954fc25e880a9fafbf6a190588`) and pack `packs/qamus-ilc-pilot.folio.gz` (783,929 bytes, SHA-256 `c7fde2a5763260d597b84257ec42ef7aff9b8eb12b13f4655b32ba217059a0f3`) via `tool/qamus_pack.dart`.
  - Raw ZIPs (98, 110, 115, 128), generated TEI and metadata mirrored under `lexicons/b/qamus-ilc-pilot/` at HF commit `20475aec5b1f81647191dc17a0e63e2af8879691`; pack and `packs/index.jsonl` pinned at HF commit `27e90e5c2628a778fc85f3719012f1c5c176fbd5` with read-back verification. Added catalogue entry `qamus-ilc-pilot` (Arabic, Tier B, CC BY-SA 4.0) and aid test. Automatic translation links remain omitted; homographs preserved.

- **Automated OCL EEBO-TCP intake, broader early-modern thought batch 2.** Added `ocl-extra-thought-b02.json` with **200 further CC0 EEBO-TCP works** (138.0 MB), all Catholic, across Literature and philosophy 125 and Other 75, including multiple works by Desiderius Erasmus (Bellum Erasmi, Proverbes or Adagies, Apophthegmes and others). `early-modern-thought` now has **5,391 works** (35 Project Gutenberg + 5,356 EEBO-TCP, 2,332.5 MB). Published at `324b672` (200 new files, 138.0 MB); citation pins updated to `324b672`.

- **Seven smaller ancient/medieval Wiktionary dictionaries (Tier B, HF-mirrored).**
  - Added English Wiktionary kaikki/Wiktextract exports with raw gzip mirrors under `lexicons/b/` at HF commit `01dcb04cae6538266afb4c4967fa0d8663d927a8` and packs/index at HF commit `af24a805e4fafc0a15a140817db45e2e715f6550`:
    - `wikt-got` Gothic (23,034 records; 3,649 articles; pack 570,962 bytes)
    - `wikt-non` Old Norse (11,403 records; 4,800 articles; pack 703,127 bytes)
    - `wikt-fro` Old French (9,280 records; 5,842 articles; pack 772,100 bytes)
    - `wikt-frm` Middle French (4,956 records; 3,836 articles; pack 467,684 bytes)
    - `wikt-akk` Akkadian (1,353 records; 842 articles; pack 138,361 bytes)
    - `wikt-sux` Sumerian (2,503 records; 1,040 articles; pack 94,409 bytes)
    - `wikt-uga` Ugaritic (1,108 records; 1,032 articles; pack 111,710 bytes)
  - All are CC BY-SA 4.0, Tier B (download-only, omitted from store builds), with raw SHA-256 digests recorded in `tool/lexicon_sources_audit.json` and sources/metadata mirrored. Added catalogue entries, source URLs, German/French localisations and aid tests for all seven.

- **Automated OCL EEBO-TCP intake, broader early-modern thought batch.** Extended `tool/ocl_eebo_intake.py` subject filters to `Literature and philosophy` and `Other`; added `ocl-extra-thought-b01.json` with **200 further CC0 EEBO-TCP works** (96.1 MB) across moral philosophy, political thought, logic, natural philosophy, essays and religion: Anglican 129, Catholic 43, Presbyterian 11, Reformed 8, Lutheran 7 and Quaker 2; subjects Literature and philosophy 107 and Other 93. Includes Antoine Le Grand, Guillaume Du Vair, Marin Cureau de La Chambre, Robert Boyle, Mary Astell, John Donne, Henry Ainsworth and others. `early-modern-thought` now has **5,191 works** (35 Project Gutenberg + 5,156 EEBO-TCP, 2,194.5 MB). Published at `48f46c8` (200 new files, 96.1 MB); citation pins updated to `48f46c8`.

- **Pali Wiktionary dictionary (wikt-pi, Tier B, HF-mirrored).**
  - Added the English Wiktionary Pali→English kaikki/Wiktextract export: 10,706 JSONL records, 3,372,700 bytes gzip, SHA-256 `4bbc9a54511c1fa81361dd816dd6b956540630a3a5481d4556445cfeb273cb35`; pack `packs/wikt-pi.folio.gz` has **4,014 articles**, 484,046 bytes, SHA-256 `3167a45af08dffe557a08ab4976b248e7d5c8c90e2df6329f3b17aeac01518c4`.
  - CC BY-SA 4.0, Tier B (download-only, omitted from store builds). Raw gzip and metadata are mirrored under `lexicons/b/wikt-pi/` at HF commit `bdd110e0502910a6191bb7d7d8308d4977ecd4ff`; pack and `packs/index.jsonl` are pinned at HF commit `8b9bc02a6ac5f99d6dd4a46478b3a68c3d11394a` with read-back verification. Added catalogue entry `wikt-pi`, source URL, German/French localisations and aid test.

- **Modern Greek Wiktionary dictionary (wikt-el, Tier B, HF-mirrored).**
  - Added the English Wiktionary Modern Greek→English kaikki/Wiktextract export: 85,425 JSONL records, 25,208,708 bytes gzip, SHA-256 `cbf73c15005e143c496dc46c155a593e8d59880ef2059761d26e89fe2f96ff25`; pack `packs/wikt-el.folio.gz` has **29,684 articles**, 4,943,734 bytes, SHA-256 `c3fd6a68ab2da440c9c3c39fe37f407cae3b531503abf9e1321678945cd0d759`.
  - CC BY-SA 4.0, Tier B (download-only, omitted from store builds). Raw gzip and metadata are mirrored under `lexicons/b/wikt-el/` at HF commit `287a8288524739af5f68121946dec61506a00078`; pack and `packs/index.jsonl` are pinned at HF commit `27c62e943b6bffad605adef6b19dd52ed32c5d65` with read-back verification. Added catalogue entry `wikt-el`, source URL, German/French localisations and aid test.

- **Automated OCL EEBO-TCP intake, final remaining eligible batch.** Added `ocl-remaining-eebo-b01.json` with **238 CC0 EEBO-TCP works** (54.3 MB) completing the currently eligible named-author OCL EEBO slice under the subject/tradition/date filters: Anglican 141, Puritan 96 and Catholic 1. Includes all 214 remaining hymns/poems, plus 10 controversy, 5 devotion/prayer, 4 theology, 3 Christian life/society, 1 Bible commentary and 1 church history/lives work; includes multiple works by Robert Sempill and John Taylor. `early-modern-thought` now has **4,991 works** (35 Project Gutenberg + 4,956 EEBO-TCP, 2,098.4 MB). Published at `9260519` (238 new files, 54.3 MB); citation pins updated to `9260519`.

- **Middle English and Middle Dutch Wiktionary dictionaries (wikt-enm, wikt-dum, Tier B, HF-mirrored).**
  - Added the English Wiktionary Middle English→English kaikki/Wiktextract export: 56,687 JSONL records, 8,320,451 bytes gzip, SHA-256 `e01228e2232a73f3f36e01272abd3a50a35507cc784e6a7be6c3d0b01360eed4`; pack `packs/wikt-enm.folio.gz` has **10,494 articles**, 1,716,225 bytes, SHA-256 `a5edc3fababe5a1ae924a0c7cd0a645d8034cb9860de80b24a811068bd1d280c`.
  - Added the English Wiktionary Middle Dutch→English export: 2,342 records, 705,874 bytes gzip, SHA-256 `850dedc9390db3914524e56fb060345ec14a5885a96161ea2a221ba2c8d8ad72`; pack `packs/wikt-dum.folio.gz` has **1,648 articles**, 223,674 bytes, SHA-256 `6491749b12c039d8177e93d43b3b9084a7a5e5fd4bd3500b1751e0f477aeab1f`.
  - Both are CC BY-SA 4.0, Tier B (download-only, omitted from store builds). Raw gzip files and metadata are mirrored under `lexicons/b/wikt-enm/` and `lexicons/b/wikt-dum/` at HF commit `47ba2523e56aa05e5d89e2be203bcb78af5c8715`; packs and `packs/index.jsonl` are pinned at HF commit `c5e7491905d3d4a9678f50dbef803775514912aa` with read-back checks. Added catalogue entries, source URLs, German/French localisations and aid tests.

- **Automated OCL EEBO-TCP intake, fourth hymns and poetry batch.** Added `ocl-hymns-b04.json` with **200 further CC0 EEBO-TCP hymns and poems** (41.8 MB) by already-cleared named authors, up to ten works per author: Anglican 127, Catholic 46, Presbyterian 13, Baptist 7, Reformed 5 and Quaker 2. Includes multiple works by Robert Sempill. `early-modern-thought` now has **4,753 works** (35 Project Gutenberg + 4,718 EEBO-TCP, 2,044.1 MB). Published at `896284e` (200 new files, 41.8 MB); citation pins updated to `896284e`.

- **Automated OCL EEBO-TCP intake, final core repeat-author batch b12.** Added `ocl-repeat-authors-b12.json` with **115 further CC0 EEBO-TCP works** (87.9 MB) by already-cleared named authors, up to fifty works per author: Puritan 84, Quaker 18 and Anglican 13. Subjects: controversy/apologetics 30, devotion/prayer 22, theology 18, Christian life and society 16, sermons 14, church history/lives 11, Bible commentary 3 and church records/order 1; includes multiple works by George Fox. `early-modern-thought` now has **4,553 works** (35 Project Gutenberg + 4,518 EEBO-TCP, 2,002.3 MB). Published at `aabb2d4` (115 new files, 87.9 MB); citation pins updated to `aabb2d4`.

- **Sanskrit Wiktionary dictionary intake (wikt-sa, Tier B, HF-mirrored).**
  - Added the English Wiktionary Sanskrit→English kaikki/Wiktextract export: 15,065 JSONL records compressed to 16,250,755 bytes (SHA-256 `4b3c033ca581e199c47018d0db9e1c4490a368e2763ded22065c25d0879bdd86`), CC BY-SA 4.0, Tier B download-only. Raw gzip and metadata are mirrored under `lexicons/b/wikt-sa/` at HF commit `71cebcef742b11df9207b0f65bca0c2ce8f9021a`; pack `packs/wikt-sa.folio.gz` (2,290,488 bytes, SHA-256 `4de1eaa6ad2abc6ef785e99abf717a3b2d924a37b9d2c1d9a55efe0f5c1c280d`, 12,138 articles) is pinned at HF commit `5e409fb493a72bdc6d8edce1dea3ca29c50fd7cc` with index read-back verification. Added catalogue entry `wikt-sa`, source URL in `packages/folio_tools/tool/dictionaries.dart`, German/French title localisations and audit registration. `dart analyze` and targeted dictionary tests pass.

- **Automated OCL EEBO-TCP intake, multi-work repeat-author batch b11.** Added `ocl-repeat-authors-b11.json` with **200 further CC0 EEBO-TCP works** (78.8 MB) by already-cleared named authors, up to twenty works per author: Puritan 127, Quaker 40, Anglican 32 and Baptist 1. Subjects: Christian life and society 51, controversy/apologetics 43, theology 29, devotion/prayer 26, sermons 26, Bible commentary 11, church records/order 6, church history/lives 5 and creeds/catechisms 3; includes Benjamin Keach and George Fox. `early-modern-thought` now has **4,438 works** (35 Project Gutenberg + 4,403 EEBO-TCP, 1,914.4 MB). Published at `6fb1f0b` (200 new files, 78.8 MB); citation pins updated to `6fb1f0b`.

- **Automated OCL EEBO-TCP intake, multi-work repeat-author batch b10.** Added `ocl-repeat-authors-b10.json` with **200 further CC0 EEBO-TCP works** (82.5 MB) by already-cleared named authors, up to six works per author: Puritan 149, Anglican 25, Quaker 13, Baptist 6, Reformed 5, Congregational 1 and Presbyterian 1. Subjects: sermons 52, controversy/apologetics 46, devotion/prayer 30, Christian life and society 22, theology 19, church history/lives 16, Bible commentary 10, creeds/catechisms 2, church records/order 2 and Bibles/study helps 1. `early-modern-thought` now has **4,238 works** (35 Project Gutenberg + 4,203 EEBO-TCP, 1,835.5 MB). Published at `57b0a39` (200 new files, 82.5 MB); citation pins updated to `57b0a39`.

- **DICT-10: Thayer OCR sample review, duplicate merge and scan diagnostic (Tier A, still needs_review).**
  - **Merged defective split/duplicate rows.** The source has 6,134 rows for 5,916 unique ids; the importer now groups rows by id and lemma, merges continuation rows in order, collapses overlapping/duplicate rows and keeps differing lemma readings separate, producing **5,927 articles** while retaining every source page and the `needs_review` layer. Three rows with empty text (`G792`, `T0307`, `T0317`) recover their text from the grammar field; G792 (`ἀστήρ`, pp. 81–82) is now one article containing `fr. Hom.` + `down]; a star...` instead of a head-only fragment plus an orphan continuation.
  - **Scan diagnostic.** Added `tool/thayer_review.py` and `tool/thayer_review.json`: a deterministic 25-entry sample compared with Internet Archive `greekenglishlexi00grimuoft` (1889) normalized text found at least one 4-word shingle for **23/25** entries (92%); this is a diagnostic recovery check, not an accuracy claim. The complete extraction remains `needs_review`.
  - **Mirror and tests.** Mirrored `thayer_review.json` and updated metadata alongside the raw source under `lexicons/a/thayer-grc/` at HF commit `cf9d32464c977006ba808a75b92080b92fc83ca0` (review file first at `be1cb9d329b20a7787964170ab6299ef19a519d2`) with read-back verification; updated `tool/lexicon_sources_audit.json`, `tool/mirror_lexicon_sources.py` and receipt. `scripture_dictionaries_test.dart` (13 tests including full 5,927-article build and G792 page/text checks) and the other targeted dictionary/aids tests pass; `dart analyze` clean. `PLAN.md` narrowed to the remaining dictionary lanes.

- **Automated OCL EEBO-TCP intake, multi-work repeat-author batch b09.** Extended `tool/ocl_eebo_intake.py` with `--works-per-author`; added `ocl-repeat-authors-b09.json` with **200 further CC0 EEBO-TCP works** (175.5 MB) by already-cleared named authors, up to three works per author: Puritan 137, Anglican 35, Quaker 13, Reformed 8, Congregational 3, Baptist 3 and Presbyterian 1. Subjects: sermons 46, controversy/apologetics 41, devotion/prayer 29, Christian life and society 26, church history/lives 17, theology 16, Bible commentary 15, church records/order 4, creeds/catechisms 4 and Bibles/study helps 2. `early-modern-thought` now has **4,038 works** (35 Project Gutenberg + 4,003 EEBO-TCP, 1,753.1 MB). Published at `5f64ed2` (200 new files, 175.5 MB); citation pins updated to `5f64ed2`.

- **Sophocles Greek Lexicon OCR intake (DICT-11 delivered part, HF-mirrored).**
  - **Source and rights.** Added E. A. Sophocles, *A Greek Lexicon of the Roman and Byzantine Periods (from B.C. 146 to A.D. 1100)* (New York: Charles Scribner’s Sons, 1887; memorial edition 1914), public domain. Used the PatristicTextArchive compilation `PatristicTextArchive/pta_lexika@7697f2df412ddd5386fc4902b13f50e702b34cba` `Sophocles.json` (9,631,282 bytes, SHA-256 `b920350c59ed427e393c8bd40b5902e95e6f3fe72c52e5bc417bc4071363a9f8`, 46,916 entries), compiled from the Ionian University Sophocles Lexicon OCR/TEI via `open-greek/dilemma@6e56044`; PTA has no standalone LICENSE file, and the PTA README/sources README record the public-domain status and OCR provenance. Machine OCR errors remain (e.g. `ΤΙ` for `II` in references).
  - **HF mirror.** Published `lexicons/a/sophocles/Sophocles.json`, `README.md`, `SOURCES_README.md` and `metadata.json` at HF commit `f9a556d7cf5f14362ed8abddcf1bb18b718fc3ef` (parent `454ddede3ed41108e05168ff7a8b7583824e3345`), with byte/SHA-256 read-back verification; extended `tool/mirror_lexicon_sources.py` source registry.
  - **Reader integration.** Added `importSophoclesJson` (`packages/folio_import/lib/src/sophocles.dart`) handling `<b>`/`<br>` HTML and `&gt;` entities, preserving Greek headwords, first-line glosses and a `needs_review` layer on every entry. Added catalogue entry `sophocles` (ancient Greek, Tier A, `needs_review` note, byte/SHA-256/article verification) plus German/French title and edition localisations.
  - **Verification.** Synthetic and full local source tests (`sophocles_test.dart`, 46,916-article build, λόγος/θεός lookups and `needs_review`) plus `scripture_dictionaries_test.dart`, `jastrow_test.dart`, `dictionaries_test.dart`, `addresses_test.dart` and `aids_test.dart` pass **47 tests**; `dart analyze packages/folio_import packages/folio_tools` clean. Updated `docs/SOURCES.md`, `tool/lexicon_sources_audit.json` and `PLAN.md`.


- **DICT-06: Jastrow 1903 collated, mirrored and packed (Tier A).**
  - **Source and converter.** Used the audited Sefaria small-dump snapshot (generation `1798681000843629`; sorted UTF-8 JSONL SHA-256 `c5279f64eda1f7fd6bf68c6d4f75a3a193b06dea34f403d4e3872913e4cc2622`, 32,512 ordered entries) and restored `tool/jastrow/convert.py`, `snapshot.py`, `test_convert.py` and `README.md` from `origin/main`. The unchanged TEI conversion has SHA-256 `055800054db19571724b0ab17f2069bb1be919237374f95ddf82d1b5fb98bf2b` (22,927,222 bytes). The old copyrighted merged XML files and unlicensed Jastrow-Book consolidation were not used.
  - **Print collation.** Added `tool/jastrow/collate.py`, `tool/jastrow/collation.json` and `test_collate.py`; checked six entries against Internet Archive scans `dictionaryoftarg01jastuoft` and `dictionaryoftarg02jastuoft`. `A01175` (p. 45) and `A01345` (p. 51) equivalences verified; `H00049` (p. 418) definition recovered (`Hăbay. Yeb. 115ᵇ bot. ...`); `Q00078` (pp. 774–775) definition and citations recovered (`(μέλαν, τό) black pigment, ink...`); `P01112` (p. 1102) and `U00622` (p. 1545) are bare printed headword pairs, so the source-gap marker is retained with a collation note and no manufactured gloss. Print-collated TEI: 32,512 entries, 22,927,862 bytes, SHA-256 `9c12ece49ea8f8d7754721e13d7ba24df76615d19f71c5af393fc4a04a6b2afe`.
  - **HF mirror and pack.** Published `Jastrow-1903.xml`, `Jastrow-1903-collated.xml`, `collation.json`, `README.md` and `metadata.json` under `lexicons/a/jastrow/` at HF commit `d5084d8bd7ddd7f82379a8c7ffdc660d5ed21438` (parent `47e070be35fcfdcfca9d9e620a63d005b53a6ce5`), with read-back verification; extended `tool/mirror_lexicon_sources.py` for local source staging. Built `packs/jastrow.folio.gz` with `packages/folio_tools/tool/jastrow_pack.dart`: 8,232,187 bytes, SHA-256 `06a32c034a8b6a086a66f12f719941a467308ed9068cb2b7018f4923f2dc53a9`, 32,512 articles, 135,115 tokens, 0 warnings; published it and updated `packs/index.jsonl` at HF commit `c34d9f86ab40ed8ec1d6628bf33da81d39034cd4`, then read back the pack and index by byte/SHA-256. Added catalogue entry `jastrow` (language `he`, public-domain Tier A) plus German/French title localisations.
  - **Verification.** `tool/jastrow` unit tests 9/9 pass; `FOLIO_LEXICON_SOURCES="$PWD/build/hf-crispfolio-sources" dart test packages/folio_import/test/jastrow_test.dart packages/folio_import/test/scripture_dictionaries_test.dart packages/folio_import/test/dictionaries_test.dart packages/folio_import/test/addresses_test.dart packages/folio_tools/test/aids_test.dart` passes 44 tests (including full 32,512-article build, headword lookup counts 9/3/4/1 for א/ברא/אבא/תתנא, and collated definitions/citations); `dart analyze packages/folio_import packages/folio_tools` clean; updated `docs/SOURCES.md`, `tool/lexicon_sources_audit.json`, `PLAN.md` (DICT-06 closed).


- **DICT-07: Georges 1843 full scan-provenance extraction mirrored (Tier A candidate corpus).**
  - **Source and tooling.** Restored the newer-main Georges 1843 extraction, TEI export, audit and tests from `origin/main` (`tool/georges1843.py`, `tool/georges_tei.py`, `tool/audit_georges1843.py`, `tool/test_georges1843.py`, `tool/GEORGES.md`, `tool/georges1843/`, `tool/data/georges1843_reviews.json`, `tool/data/georges1843_second_sample.json`, `app/assets/georges-1843-sample.xml`). ETH-Bibliothek Zürich scans remain PDM 1.0 (`Rar 45845`, DOI `10.3931/e-rara-102286`); no UZH/Zeno/BSB material was used.
  - **Full extraction and separation.** Reproduced both ETH volumes across 33,688 candidate articles (18,339 + 15,349), 63,646 sense rows and 54,454 snippets; 67 senses in 12 articles carry independent scan-excerpt corrections, while all remaining OCR senses stay unreviewed. TEI exports 33,595 articles with nonempty lemma and sense, sample TEI has 12 articles. Candidate JSONL/SHA-256 `2b580738ad4f900dcc148db6ff35e97a05db4355b2b1e683f5f247afe4649f33`, full TEI `b5930964fc46ef9eafc16c729fa3b96a516f6c33eb5402d43474864c3fc9f4b4`, reviewed sample TEI `149b89b5e336924579be2403ebc5379d41ee06f59445ee4cad5f2b67f2776d24`.
  - **HF mirror.** Published `lexicons/a/georges-1843/entries.jsonl` (42,432,174 bytes), `Georges-1843-OCR.xml` (25,760,612 bytes), `Georges-1843.xml` (27,496 bytes) and `metadata.json` (1,596 bytes) at HF commit `579ba337866a387d1685fefef0b2ab0a2c3464ab` (parent `2ba999cb6610516cbc99192b3662ecd527bc0864`), with read-back verification and receipt `tool/georges1843_published.json`; added repeatable publisher `tool/mirror_georges1843.py`. No app catalogue entry was added, preserving the reviewed/unreviewed separation and warning that OCR candidates are not gold labels.
  - **Verification.** `python3 -m unittest discover -s tool -p test_georges1843.py` passes 9/9; `audit_georges1843.py` records the diagnostic baseline (sample recovery before correction: 36/67 German excerpts, 54/212 snippets); regenerated TEI files match the audited hashes above; `py_compile` passes. Updated `docs/SOURCES.md`, `tool/lexicon_sources_audit.json`, `tool/GEORGES.md` and `PLAN.md`; also recorded PTA/Chaerephon Pape as CC BY-NC-ND 4.0 and held.

- **Autenrieth Homeric Dictionary intake (DICT-11 delivered part, HF-mirrored).** Added the Perseus/Alpheios TEI of Georg Autenrieth's *A Homeric Dictionary for Schools and Colleges* (1891) as Tier B catalogue entry `autenrieth`.
  - Pinned `alpheios-project/aut` at `7c6322e1f7a9cca9c40f9ac9c12c844893744d79`, file `db/lexica/grc/aut/uautenrieth.xml` (4,286,227 bytes, SHA-256 `c08cd0fc2880328ae82bf04c9f62d7bec4cc39b63f7c2ec26a4bb0ef3c27e960`), mirrored with metadata at HF commit `be07fef1976cf25d31b996ddce7e3a37e78b8322` under `lexicons/b/autenrieth/`. The repository has no standalone LICENSE file; Perseus's CC BY-SA 4.0 terms are recorded with attribution.
  - Added `importAutenrieth` (9,824 entries; preserves Greek headwords, glosses and Homer citations), catalogue entry with byte/SHA-256/article-count verification, German/French title/error localisations.
  - Verified with synthetic coverage plus full local source build; `scripture_dictionaries_test.dart` and `aids_test.dart` pass (33 tests) and `dart analyze` is clean. Updated `docs/SOURCES.md`, `tool/lexicon_sources_audit.json` and the receipt.

- **Ramminger Neulateinische Wortliste intake (DICT-11 delivered part) and local Dictan converter.** Added the LiLa RDF Neulateinische Wortliste as Tier B `ramminger-nlw` with full HF mirroring.
  - **Source and rights.** Pinned `CIRCSE/NeulateinischeWortliste` at `b71eea21453af951dc0d91db6d4adbd08c8bff21`; RDF `dct:license` is Wikidata Q42553662 = **CC BY-NC-SA 4.0** while the README contains conflicting BY-NC-SA 3.0 badge and BY-SA 4.0 links, so the stricter CC BY-NC-SA 4.0 was recorded. Mirrored raw `ttl/NLW.ttl` (45,793,720 bytes, SHA-256 `e9a6eff5…`), README (996 bytes) and metadata under `lexicons/b/ramminger-nlw/`, plus generated `nlw.jsonl` (4,639,845 bytes, SHA-256 `ea572975…`) at HF commit `ee82bef287753a81997c68a6169063fea4e14077` (parent verified; readback receipt `tool/lexicon_sources_published.json`, 18 files total).
  - **Conversion and reader.** Added `tool/import_ramminger.py`, which parses the pinned Turtle into compact JSON Lines: **21,396 entries / 24,335 senses** preserving ordered German definitions, citation abbreviations and attestation quotations. Added `importRammingerJsonl`, catalogue entry `ramminger-nlw` (byte/SHA-256/article checks), German/French title and error localisations. Tier B remains download-only and omitted from store builds.
  - **Local UZH Dictan files.** Brought back the local `tool/import_dictan.py` + `tool/dictionary_tei.py` converter (from newer main) with its synthetic tests so a user-supplied UZH `.fdb` can be converted to TEI for personal reading like the Georges workflow; public redistribution stays pending written UZH clarification and Gaffiot 2016 remains excluded (CC BY-NC-ND 4.0).
  - **Verification.** `scripture_dictionaries_test.dart` (full local source build for 21,396 entries plus synthetic Ramminger/Elyot checks) and `aids_test` pass; `dart analyze` clean; Dictan converter unit tests 3/3 pass; remote HF tree confirmed `NLW.ttl`, `nlw.jsonl`, README and metadata at `ee82bef`.

- **Dictionary intake DICT-05: Elementary Lewis and Elyot 1538 (HF-mirrored).** Added both Latin–English dictionaries with raw source mirroring and tests.
  - **Elementary Lewis (Tier B, CC BY-SA 4.0).** Mirrored the pinned Perseus XML `PerseusDL/lexica@1c34cdf/.../viaf2845558.viaf001.xml` (14,537,285 bytes, SHA-256 `f6087b2f…`) together with README and metadata under `lexicons/b/elementary-lewis/` at HF commit `c78bed43603876d1235f41653f00049239d7472f`. Extended `PerseusLexicon` to read `<entry>` files as well as `<entryFree>` (17,582 articles, no warnings) and generated `packs/elementary-lewis.folio.gz` (4,169,473 bytes, SHA-256 `5f054854…`) via `packages/folio_tools/tool/dictionaries.dart`, published at HF commit `8861e76040cf889538339bcda318fb93ed56313c`. Updated `_perseusPacks` to that revision and added the distinct `elementary-lewis` catalogue entry (size 4 MB) and German/French title localisations.
  - **Elyot 1538 (Tier A, CC0 1.0).** Mirrored EEBO-TCP `A21313.xml` (`textcreationpartnership/A21313@689a8012`, 4,289,921 bytes, SHA-256 `b2b6b3ee…`) with metadata under `lexicons/a/elyot-1538/` at HF commit `c78bed43`. Added `importElyot` reading the `dictionary` and `addition` divisions (26,338 articles; preserves early modern spelling/long s and keeps a section layer), catalogue entry `elyot-1538` with byte/hash/article checks, and German/French title/error localisations.
  - **Verification.** Extended `scripture_dictionaries_test.dart` with synthetic Elyot coverage and full local source builds (counts 8,674 / 5,896 / 6,134 / 26,338 plus 17,582 for Elementary Lewis) and all 8 tests pass; `aids_test` updated for the new Latin dictionary order and passes; `dart analyze` clean on changed files; remote HEAD checks confirmed both raw files and the packed text at the pinned HF revisions. Remaining dictionary lanes DICT-06–10 are in `PLAN.md`; DICT-06 was updated with the recovered Jastrow snapshot details from the newer main commits.

- **Dictionary intake DICT-01–04 and Dodson (HF-mirrored).** Added structured dictionaries with every source mirrored in `cstr/crispfolio-sources`.
  - **DICT-01 Wiktionary Turkish and Arabic German packs.** Added `wikt-tr` (Turkish→English), `wikt-tr-de` (Turkish→German) and `wikt-ar-de` (Arabic→German) sources/entries and German/French titles. Built packs with `packages/folio_tools/tool/dictionaries.dart` (peak ~840 MB for `wikt-tr`; smaller packs tiny): `packs/wikt-tr.folio.gz` 28,259 articles/4,551,809 bytes/SHA-256 `7d813e75…`, `packs/wikt-tr-de.folio.gz` 682 articles/84,860 bytes, `packs/wikt-ar-de.folio.gz` 335 articles/52,173 bytes. Published via `tool/publish_assets.py` at HF commit `31f83ebec7f959656216eeb7b14fe757b373f994` and pinned `CatalogueEntry.ourFiles` to that revision; `packs/index.jsonl` remote verified to contain all three.
  - **DICT-02/03/04 and source mirroring.** Added `tool/mirror_lexicon_sources.py`, staged and published verified raw dictionary bytes, READMEs and metadata under `lexicons/a/` at HF commit `cf170f2493686efdfe02f245b162a1cc0039f515` (parent `adf20730`, receipt `tool/lexicon_sources_published.json`): Abbott-Smith TEI (`abbott-smith.tei.xml`, 5,698,817 bytes, SHA-256 `99821bee…`, 5,896 body articles / 6,153 entry tags; public domain, Tier A); Open Scriptures HebrewStrong (`HebrewStrong.xml`, 2,749,042 bytes, SHA-256 `a628f4f8…`, 8,674 entries H0001–H8674; CC BY 4.0, Tier A); Thayer JSONL (`thayer_lexicon.jsonl`, 15,789,792 bytes, SHA-256 `837eceef…`, 6,134 entries; CC0, Tier A). Added `importAbbottSmith`, `importHebrewStrong`, `importThayerJsonl`, catalogue entries `abbott-smith`, `hebrew-strong`, `thayer-grc` fetching from the pinned HF revision with byte/SHA-256/article-count verification, and German/French title and error localisations. Thayer remains explicitly flagged `needs_review` with source pages and Strong links; independent scan sampling is the remaining DICT-10 lane. Also ported CC0 Dodson (`74f70358`, 5,410 entries) from the newer main catalogue, reading the already-mirrored HF source at `b7d73c0e/learning/tier-a/dodson-greek-lexicon/dodson.xml`. Added importer tests (`scripture_dictionaries_test.dart`) and updated `aids_test` order; full local source builds passed for all 4 counts (8,674 / 5,896 / 6,134 / 5,410), with `dictionaries_test`, `addresses_test`, `aids_test` and `scripture_dictionaries_test` passing. At that stage the remaining dictionary lanes were DICT-05 (Elementary Lewis/Elyot, completed later the same day — see above), DICT-06 Jastrow, DICT-07–09 scan and Persian sources and DICT-10 Thayer review; heavy OCR stays on Kaggle/Colab.

- **Automated OCL EEBO-TCP intake, repeat-author eighth batch.** Added `ocl-repeat-authors-b08.json` with **198 further CC0 EEBO-TCP works** (126.9 MB) by already-cleared named authors, reusing author IDs: Puritan 165, Anglican 17, Reformed 5, Quaker 5, Presbyterian 2, Baptist 2, Catholic 1 and Congregational 1. Subjects: Christian life and society 45, controversy/apologetics 39, sermons 38, devotion/prayer 34, theology 13, Bible commentary 12, church history/lives 11, church records/order 3, creeds/catechisms 2 and Bibles/study helps 1. `early-modern-thought` now has **3,838 works** (35 Project Gutenberg + 3,803 EEBO-TCP, 1,577.6 MB). Published at `5529f65` (198 new files, 126.9 MB); citation pins updated to `5529f65`.

- **Open Greek and Latin German translations ingested (HF-mirrored Tier B, 127 works).** Added **127 German TEI translation works** (143.1 MB) from `OpenGreekAndLatin/german_trans-dev` at `b05197ce93d5db522d6d85709362374c0d1d191d`. Every admitted file carries an explicit **CC BY-SA 4.0** header; optional Tier B/share-alike. Covers German translations of Greek and Latin works including Aeschylus, Aristophanes, Aristotle, Pliny the Younger, Tacitus, Appian, Epictetus, Marcus Aurelius, Theophrastus, Lucian and many others. Raw TEI mirrored under `ogl-german-translations/`; all 127 files and `audit/ogl_german_translations_works.json` verified at HF commit `47074038ccd2d4aaca0da18a5a2ebc1d0974b9c9`. Collection `ogl-german-translations` and generator mapping added; `dart analyze` clean.
- **Open Greek and Latin English translations ingested (HF-mirrored Tier B, 20 works).** Added **20 English TEI translation works** (20.5 MB) from `OpenGreekAndLatin/english_trans-dev` at `c43ec2f6c11b5173be8205c86bd892a5765ba090`: Apuleius, Plutarch, Ammianus Marcellinus, Apollonius Rhodius, Aristophanes (8 volumes), Aeschylus (3 volumes), Anacreon and Alciphron. All 20 files carry explicit **CC BY-SA 4.0** headers; optional Tier B/share-alike. Raw TEI mirrored under `ogl-english-translations/`; all 20 files and `audit/ogl_english_translations_works.json` verified at HF commit `8febda4d55450aca813eebd437ba10c3e84734f9`. Collection `ogl-english-translations` and generator mapping added; `dart analyze` clean.
- **Open Greek and Latin French/Italian translations ingested (HF-mirrored Tier B, 186 works).** Added **186 TEI translation works** (200.3 MB) from `OpenGreekAndLatin/french_trans-dev` (123 valid files) and `italian_trans-dev` (63 valid files), all carrying explicit **CC BY-SA 4.0** headers: French translations of Aeschylus, Aristophanes, Aristotle, Arrian, Babrius, Cicero, Demosthenes, Euripides, Herodotus and many others; Italian translations including Xenophon and other Greek/Latin works. Ten malformed French XML files were held out and recorded in the snapshot. Pinned commits `943ef0c35d30d01c152439c90acaee1f85bd13f6` and `876835a54fa498cf29b89fe0f1dfa95b9c9719c0`. Raw TEI mirrored under `ogl-translations/`; all 186 files and `audit/ogl_translations_works.json` verified at HF commit `82c9eb1d5e4a0957244dcebd394bd39ecf04b78e`. Collection `ogl-translations` and generator mapping added; `dart analyze` clean.
- **Perseus Renaissance and early modern intake (HF-mirrored Tier B, 11 works).** Added **11 TEI works** (1.5 MB) from `PerseusDL/canonical-engLit` at `f73fc156828cbf97b7a06f1eefa320b0af7b5a2b`: nine political works of James I and Philip Sidney’s *Defence of Poesie*. Every source TEI file carries an explicit **CC BY-SA 4.0** licence grant; optional Tier B/share-alike. Raw TEI and README mirrored under `perseus-renaissance/canonical-engLit/`; all 11 files, README and `audit/perseus_renaissance_works.json` verified at HF commit `b95bce364724b8edf660e581daef7e60a6d66b16`. Collection `perseus-renaissance` and generator mapping added; `dart analyze` clean.
- **Perseus canonical Persian intake (HF-mirrored Tier B).** Added **3 TEI works** (4.1 MB) from `PerseusDL/canonical-farsiLit` at `1ce632ece8a2af0646195a0531f5e8f39b161f72`: Hafez’s *Divan* in Persian, German and English. Repository README states CC BY-SA 3.0 United States; optional Tier B/share-alike. Raw TEI and README mirrored under `perseus-other/canonical-farsiLit/`; `perseus-other` now has **49 works** (17.7 MB), verified with `audit/perseus_other_works.json` at HF commit `6bae5cf7530ac9ef13c9182825bf891e67f5e643`. `dart analyze` clean.
- **Perseus canonical non-Greek/Latin intake (HF-mirrored Tier B, 46 works).** Added **46 TEI works** (13.6 MB) from PerseusDL repositories not covered by Greek/Latin: **canonical-norseLit** (38 files: 36 Old Norse sagas plus 2 English translations), **canonical-itaLit** (Dante’s *Divine Comedy* in German and English), **canonical-pdlpsci** (Bodin’s *République* in Latin, French and English) and **canonical-angLit** (Beowulf Old English, Garnett translation and commentary; machine translations and glossary excluded). Repository READMEs state **CC BY-SA 3.0 United States**; optional Tier B/share-alike. Raw TEI and repository READMEs are mirrored under `perseus-other/`; all 46 files, READMEs and `audit/perseus_other_works.json` verified at HF commit `af24a805e4fafc0a15a140817db45e2e715f6550`. New collection `perseus-other` and generator mapping added; `dart analyze` clean.
- **Lasciva Roma Additional Texts ingested (HF-mirrored Tier B, 134 works).** Added the pinned **Lasciva Roma Additional Texts** TEI corpus (`lascivaroma/additional-texts` at `f1717ff5a6f2cb093363dcfade3c3b74965cdb02`) as a new optional Tier B collection: **134 TEI works**, 46.2 MB, under **CC BY-NC-SA 4.0** (non-commercial/share-alike). Includes **Rhetorica ad Herennium** from Marx’s 1923 Teubner edition via Corpus Corporum, plus additional Latin texts across classical, late-antique, medieval and early modern sources. Raw TEI files and `LICENSE.md`/`README.md`/`CITATION.CFF` are mirrored under `lasciva-roma/` at HF commit `4c956a4494c5cdfb9d2553248eacc3f6d16e4c8e`; `audit/lasciva_roma_works.json` matches and all 134 files verified by size/SHA-256. This addresses the Rhetorica gap without using the unlicensed Harsch/IntraText transcription or the Lyceum PDF. `dart analyze` clean.
- **Ancient-near-east expanded to 52 works (HF-mirrored Tier A).** Added **7 more public-domain e-texts** (6.1 MB) from Project Gutenberg: Max Duncker’s *History of Antiquity* vols. 1–6 (tr. Evelyn Abbott) and A. H. L. Heeren’s *Manual of Ancient History* (tr. D. A. Talboys). All 52 files and `audit/ancient_near_east_works.json` verified at HF commit `aaa5c7c4a29179f9beeb26d676a42c4226836408`. `dart analyze` clean.
- **Classical-history expanded to 295 works (HF-mirrored Tier A).** Added **21 more public-domain e-texts** (25.1 MB) from Project Gutenberg: George Grote’s *History of Greece* vols. 1–12, B. G. Niebuhr’s *Lectures on Roman History* vols. 1–3 (tr. H. L. Chepmell) and *Lectures on Ancient Ethnography and Geography* vols. 1–2 (tr. Leonard Schmitz), Augustine’s *City of God* vols. 1–2 (tr. Marcus Dods), Dionysius of Halicarnassus *On Literary Composition* (ed./tr. W. Rhys Roberts) and A. H. Beesly’s *The Gracchi Marius and Sulla*. All 295 files and `audit/classical_history_works.json` verified at HF commit `aaa5c7c4a29179f9beeb26d676a42c4226836408`. `dart analyze` clean.
- **Ancient-near-east expanded to 45 works (HF-mirrored Tier A).** Added **15 more public-domain e-texts** (7.7 MB) from Project Gutenberg: Ragozin’s *Chaldea*, Pinches’s and Jastrow’s *Religion of Babylonia and Assyria*, Mackenzie’s *Myths of Babylonia and Assyria*, four A. H. Sayce works (*Early Israel*, *Patriarchal Palestine*, *Fresh Light from the Ancient Monuments*, *Religions of Ancient Egypt and Babylonia*), Maspero’s *Manual of Egyptian Archaeology* (tr. Amelia B. Edwards) and *Egyptian Art* (tr. Elizabeth Lee), four Petrie works (*Ten Years’ Digging*, *Arts and Crafts*, *Methods & Aims*, *Egyptian Decorative Art*) and Baikie’s *Peeps at Many Lands: Ancient Egypt*. All 45 files and `audit/ancient_near_east_works.json` verified at HF commit `47124a87f79b7928761e914c7e15a7ede869796e`. `dart analyze` clean.
- **New collection `ancient-near-east` (HF-mirrored Tier A, 30 works).** Added **30 public-domain e-texts** (17.2 MB) from Project Gutenberg covering ancient Egypt, Babylonia, Assyria, Sumer, Phoenicia, the Hittites and Crete: G. Maspero’s *History of Egypt, Chaldæa, Syria, Babylonia, and Assyria* vols. 1–9 (tr. M. L. McClure, ed. A. H. Sayce), A. S. Rappoport’s continuation vols. 10–12, George Rawlinson’s *Seven Great Monarchies* vols. 1–7, *History of Phoenicia* and *Ancient Egypt* (with Arthur Gilman), L. W. King and H. R. Hall’s *History of Egypt ... in the Light of Recent Discovery*, L. W. King’s *History of Sumer and Akkad*, A. H. Sayce’s *Babylonians and Assyrians* and *The Hittites*, James Baikie’s *Sea-Kings of Crete*, Epiphanius Wilson’s *Babylonian and Assyrian Literature*, Arthur Weigall’s *Treasury of Ancient Egypt*, Budge’s *Rosetta Stone* and Petrie’s *Religion of Ancient Egypt*. New `ancient-near-east` collection, generator mapping and audit snapshot `tool/ancient_near_east_works.json` added; all 30 files and `audit/ancient_near_east_works.json` verified at HF commit `f7ab948f36170ece8294e650158a7d1879b320dd`. `dart analyze` clean.
- **World-literature expanded to 194 works (HF-mirrored Tier A).** Added **10 more public-domain e-texts** (4.5 MB) from Project Gutenberg: *Korean Folk Tales* (tr. James Scarth Gale), Horace Newton Allen’s *Korean Tales*, R. H. Charles’s *Book of Enoch*, William Wake’s *Suppressed Gospels and Epistles*, Leonard Arthur Lyall’s *Sayings of Confucius*, the *Mahabharata* Sabha Parva and Vana Parva parts 1–2 (Ganguli), Tegnér’s *Frithiof Saga* (tr. Schmidt/Upton), and Sturla Þórðarson’s *Account of Haco’s Expedition* (tr. James Johnstone). All 194 files and `audit/world_literature_works.json` verified at HF commit `3de481dcc67dbd9b4d6534153045498ae99a81b6`. `dart analyze` clean.
- **Classical-history expanded to 274 works (HF-mirrored Tier A).** Added **1 more public-domain e-text** (1.3 MB) from Project Gutenberg: *The Greek Romances of Heliodorus, Longus and Achilles Tatius* (tr. Rowland Smith, 1805/6–1895). All 274 files and `audit/classical_history_works.json` verified at HF commit `3de481dcc67dbd9b4d6534153045498ae99a81b6`. `dart analyze` clean.
- **World-literature expanded to 184 works (HF-mirrored Tier A).** Added **19 more public-domain e-texts** (9.3 MB) from Project Gutenberg: Pu Songling’s *Strange Stories from a Chinese Studio* (tr. Herbert Allen Giles), Egyptian works by Petrie and Budge (*Egyptian Tales* first and second series, *Legends of the Gods*, *Egyptian Ideas of the Future Life*, *The Literature of the Ancient Egyptians*, and *The Egyptian Book of the Dead* by Renouf/Naville), *Moorish Literature* (ed. René Basset), *Arabian Wisdom* (John Wortabet), Ibn Tufayl’s *Improvement of Human Reason* (tr. Simon Ockley), Horatio Hale’s *Iroquois Book of Rites*, Daniel G. Brinton’s *Lenâpé and Their Legends*, *Annals of the Cakchiquels*, *Books of Chilan Balam* and *Myths of the New World*, George Bird Grinnell’s *Blackfoot Lodge Tales*, James Mooney’s *Myths of the Cherokee* and *Sacred Formulas of the Cherokees*, and the Eastmans’ *Wigwam Evenings*. All 184 files and `audit/world_literature_works.json` verified at HF commit `4af15873d5646d1093431b56dfda829e19f9a361`. `dart analyze` clean.
- **Classical-history expanded to 273 works (HF-mirrored Tier A).** Added **1 more public-domain e-text** (0.6 MB) from Project Gutenberg: *The Library of Photius* (tr. John Henry Freese, 1852–1930). All 273 files and `audit/classical_history_works.json` verified at HF commit `4af15873d5646d1093431b56dfda829e19f9a361`. `dart analyze` clean.
- **World-literature expanded to 165 works (HF-mirrored Tier A).** Added **20 more public-domain e-texts** (10.4 MB) from Project Gutenberg: John Payne’s *Book of the Thousand Nights and One Night* vols. I–IV and *Alaeddin and the Enchanted Lamp*; Cao Xueqin’s *Dream of the Red Chamber* books I–II (tr. H. Bencraft Joly); the *Vishnupuranam* (tr. Manmatha Nath Dutt); Woodward’s *Dhammapada*; *Apu Ollantay* (tr. Clements R. Markham); four Daniel G. Brinton editions of Maya/Nahuatl texts; Dasent’s *Popular Tales from the Norse*; Lady Gregory’s *Kiltartan Poetry Book* and *Kiltartan History Book*; Cranmer-Byng’s *A Lute of Jade*; Paul Carus’s *Gospel of Buddha*; and DeCosta’s *Pre-Columbian Discovery of America by the Northmen*. All 165 files and `audit/world_literature_works.json` verified at HF commit `5adaaa275d5aa4e721a831fbf0b1331f71cc2ed5`. `dart analyze` clean.
- **Classical-history expanded to 272 works (HF-mirrored Tier A).** Added **2 more public-domain e-texts** (1.7 MB) from Project Gutenberg: William of Malmesbury’s *Chronicle of the Kings of England* (tr. John Sharpe, ed. J. A. Giles) and Villehardouin’s *Chronicle of the Fourth Crusade* (tr. Frank T. Marzials). All 272 files and `audit/classical_history_works.json` verified at HF commit `5adaaa275d5aa4e721a831fbf0b1331f71cc2ed5`. `dart analyze` clean.
- **World-literature expanded to 145 works (HF-mirrored Tier A).** Added **21 more public-domain e-texts** (12.0 MB) from Project Gutenberg: Valmiki’s *Ramayana* and Kalidasa’s *The Birth of the War-God* (tr. Ralph T. H. Griffith), *Chuang Tzu* (tr. Herbert Allen Giles), *The Shih King* (tr. James Legge), *Master Wace’s Chronicle of the Norman Conquest* (tr. Edgar Taylor), *The Paston Letters* vols. 1–6, part 1 (ed. James Gairdner), *Game and Playe of the Chesse* (Caxton; ed. W. E. A. Axon), *The Elene of Cynewulf* (tr. Lucius Hudson Holt), *Elene; Judith; Athelstan; Maldon; and the Dream of the Rood* (tr. James Mercer Garnett), *Genesis A* (tr. Lawrence Mason; ed. A. S. Cook), *Andreas* (tr. Robert K. Root), *The Story of Genesis and Exodus* (ed. Richard Morris), Chaucer’s *Troilus and Criseyde*, *The History of the Seven Wise Masters* (ed. Gomme and Wheatley), and the Wilson anthologies *Japanese Literature* and *Chinese Literature*. Translator/editor dates checked; all 145 files and `audit/world_literature_works.json` verified at HF commit `e84026faf6cd5d8aa601e3db2f523ab4a7c09b16`. `dart analyze` clean.
- **Classical-history expanded to 270 works (HF-mirrored Tier A).** Added **2 more public-domain e-texts** (0.5 MB) from Project Gutenberg: *The Commerce and Navigation of the Erythræan Sea* (the *Periplus*, tr. John Watson McCrindle, 1825–1913) and Bliss Carman’s *Sappho: One Hundred Lyrics* (1861–1929). All 270 files and `audit/classical_history_works.json` verified at HF commit `e84026faf6cd5d8aa601e3db2f523ab4a7c09b16`. `dart analyze` clean.
- **World-literature expanded to 124 works (HF-mirrored Tier A).** Added **12 more public-domain e-texts** (5.1 MB) from Project Gutenberg: Wolfram von Eschenbach’s *Parzival* vols. 1–2 (tr. Jessie L. Weston, 1850–1928), Camões’s *The Lusiads* vols. 1–2 (tr. Richard Francis Burton, 1821–1890; ed. Isabel Burton, 1831–1896), Howard Pyle’s *The Story of Sir Launcelot and His Companions* (1853–1911), *The Cattle-Raid of Cualnge* (tr. Lucy Winifred Faraday, 1872–1948), *The Vision and Creed of Piers Ploughman* vols. 1–2 (William Langland; ed. Thomas Wright, 1810–1877), Boiardo’s *Orlando Innamorato* (tr. William Stewart Rose, 1775–1843), *The Travels of Sir John Mandeville* (ed. A. W. Pollard, 1859–1944), *Eirik the Red’s Saga* (tr. John Sephton, 1837–1915) and *The Confessions of Al Ghazzali* (tr. Claud Field, 1863–1941). Translator/editor dates checked; all 124 files and `audit/world_literature_works.json` verified at HF commit `70c804a4f853016102d7caee9e352e960bf3b7f2`. `dart analyze` clean.
- **Classical-history expanded to 268 works (HF-mirrored Tier A).** Added **19 more public-domain e-texts** (9.8 MB) from Project Gutenberg: twelve Jowett translations of Plato (*Republic*, *Laches*, *Cratylus*, *Ion*, *Phaedrus*, *Euthyphro*, *Meno*, *Crito*, *Gorgias*, *Theaetetus*, *Sophist* and *Philebus*), Plutarch’s *Essays and Miscellanies* vols. 1–5 (ed. William Watson Goodwin, 1831–1912), *Sappho: A New Rendering* (tr. H. De Vere Stacpoole, 1863–1951) and *The Anglo-Saxon Chronicle* (tr. James Ingram, 1774–1850; ed. J. A. Giles, 1808–1884). All 268 files and `audit/classical_history_works.json` verified at HF commit `70c804a4f853016102d7caee9e352e960bf3b7f2`. `dart analyze` clean.
- **World-literature expanded to 112 works (HF-mirrored Tier A).** Added **9 more public-domain e-texts** (4.8 MB) from Project Gutenberg: *The Ancient Irish Epic Tale Táin Bó Cúalnge* (Joseph Dunn, 1872–1951), Eleanor Hull’s *Cuchulain, the Hound of Ulster* (1860–1935), Lady Gregory’s *Gods and Fighting Men* (1852–1932), T. W. Rolleston’s *The High Deeds of Finn* (1857–1920), Standish James O’Grady’s *Early Bardic Literature, Ireland* (1846–1928), *Gudrun: A Mediaeval Epic* (tr. Mary Pickering Nichols, 1829–1915), *Lancelot of the Laik* (ed. W. W. Skeat, 1835–1912), Howard Pyle’s *The Story of the Champions of the Round Table* (1853–1911) and William Morris’s *The Story of Sigurd the Volsung* (1834–1896; intro. J. W. Mackail, 1859–1945). Translator/editor dates checked individually; all 112 files and `audit/world_literature_works.json` verified at HF commit `cd8dbb7c9de346290005ab494146d365d247cd12`. `dart analyze` clean.
- **Classical-history expanded to 249 works (HF-mirrored Tier A).** Added **8 public-domain e-texts** (3.4 MB) from Project Gutenberg: Lucan’s *Pharsalia* (tr. Sir Edward Ridley, 1843–1928), Procopius’s *Secret History of the Court of Justinian* (anonymous Athenian Society translation, 1896), Aristophanes’s *Eleven Comedies* vols. 1–2 (anonymous Athenian Society translation, 1912), Aristotle’s *Nicomachean Ethics* (tr. D. P. Chase, 1820–1902; intro. J. A. Smith, 1863–1939), Apuleius’s *Apologia and Florida* (tr. H. E. Butler, 1878–1951) and *Sappho* editions by H. T. Wharton (1846–1895) and John Myers O’Hara (1870–1944). Aristotle’s *Poetics*, *Politics* and *Athenian Constitution* were already mirrored in `philosophy-translations`, so duplicates were removed from the classical snapshot. All 249 files and `audit/classical_history_works.json` verified at HF commit `cd8dbb7c9de346290005ab494146d365d247cd12`. `dart analyze` clean.
- **World-literature expanded to 103 works (HF-mirrored Tier A).** Added **3 more public-domain e-texts** (1.9 MB) from Project Gutenberg: *The Nibelungenlied* (Daniel Bussier Shumway, 1868–1940), *Laxdæla Saga* (Muriel A. C. Press, 1867–1937) and *The Orkneyinga Saga* (Jón A. Hjaltalín 1840–1908, Gilbert Goudie 1843–1918, ed. Joseph Anderson 1832–1916). Translator/editor death dates verified; all 103 files and `audit/world_literature_works.json` verified at HF commit `260d3d975b7f8282cf7057f2392f24cded504bc3`. `dart analyze` clean.
- **World-literature expanded to 100 works (HF-mirrored Tier A).** Added **8 more public-domain e-texts** (4.7 MB) from Project Gutenberg: John Gower’s *Confessio Amantis* (Macaulay ed.), *Everyman and Other Interludes* (Rhys ed.), *Chronicle of the Cid* (Southey), *The Story of Grettir the Strong* (Magnússon/Morris), W. F. Kirby’s *Kalevala* vols. 1–2, Howard Pyle’s *The Story of the Grail and the Passing of Arthur*, and William Henry Frost’s *The Knights of the Round Table*. All editors/translators date-checked, no PDFs/scans ingested; all 100 files and `audit/world_literature_works.json` verified at HF commit `f858ad756d98a8dbe2a59b61c83ed5e312cdd53e`. `dart analyze` clean.
- **World-literature expanded to 92 works (HF-mirrored Tier A).** Added **12 more public-domain English e-texts** (5.8 MB) from Project Gutenberg: Hafiz’s *Divan* (Gertrude Bell), *Popol Vuh* (Lewis Spence), Malory’s *Le Morte d’Arthur* vols. 1–2 (Caxton text), *The Romance of Tristan and Iseult* (Belloc/Bédier), Chaucer’s *Canterbury Tales* (Purves edition), *The Pearl* (Sophie Jewett), *Sir Gawain and the Green Knight* and *Sir Gawain and the Lady of Lys* (Jessie L. Weston), *Nala and Damayanti* (Milman), Rumi’s *Mesnevi* (Redhouse) and *Festival of Spring* (Hastie). All translators/editors were date-checked, no PDFs/scans ingested; raw texts mirrored under `authors/.../project-gutenberg/`; all 92 files and `audit/world_literature_works.json` verified at HF commit `c50c353aa40fe4fd29c0cc79946b63a8006973a4`. `dart analyze` clean.
- **World-literature expanded to 80 works (HF-mirrored Tier A).** Added **21 more public-domain English e-texts** (16.5 MB) from Project Gutenberg: all 16 volumes of Richard Francis Burton's *Book of the Thousand Nights and a Night* (10 volumes) and *Supplemental Nights* (6 volumes); Charles Swan's *Tales from the Gesta Romanorum*; *Hindu Literature* (Arnold/Griffith/Monier-Williams/Wilson); Marie de France's *Four Lais* (Jessie L. Weston); Francis William Bourdillon's *Aucassin and Nicolette*; and Faxian's *Record of Buddhistic Kingdoms* (James Legge). Translators were date-checked, no PDFs/scans were ingested, and all 80 world-literature files plus the audit snapshot were verified at HF commit `21c6a4f6c7e94c19b7cb9f78a64f607a0c858589`. `dart analyze` and `git diff --check` clean.
- **World-literature expanded to 59 works (HF-mirrored Tier A).** Added **31 more public-domain English e-texts** (33.5 MB) from Project Gutenberg: the complete Ganguli *Mahabharata* in 4 volumes; Gilgamesh (Jastrow/Clay); Babylonian deluge/creation texts (Budge); Babylonian and Assyrian laws/contracts (Johns); the *Upanishads* (Paramananda); the *Dhammapada* (Müller); two *Koran* translations (Rodwell; Sale); Persian literature vols. 1–2 (Atkinson/Bicknell/FitzGerald; Ross); the *Eddas* (Blackwell/Thorpe; Anderson); *Heimskringla* (Laing); *Burnt Njal* (Dasent); *Kalevala* (Crawford); Boccaccio's *Decameron* vols. 1–2 (Rigg); *Twenty-Two Goblins* and Kalidasa's *Shakuntala* (Ryder); *Jataka Tales* (Davids/Childers/Fausbøll); *Indian Poetry* (Arnold); *Vikram and the Vampire* (Burton); *Egyptian Literature* (Wilson); Lane's *Thousand and One Nights* vol. 1; and alternate *Beowulf* and *Nibelungenlied* translations (Hall; Morris/Wyatt; Lettsom). All translators were date-checked, no PDFs/scans were ingested, and all 59 world-literature files plus the audit snapshot were verified at HF commit `91fe0b3d2e31892585734db8e7d01dc83f34129b`. Collection definition and generator mapping added; `dart analyze` and `git diff --check` clean.
- **World-literature e-text collection added (HF-mirrored Tier A).** Added a new `world-literature` collection with **28 public-domain English e-texts** (24.9 MB) from Project Gutenberg: *Beowulf* (Gummere), *The Song of Roland* (Scott-Moncrieff), *The High History of the Holy Graal* (Evans), *Four Arthurian Romances* (Comfort), *Aucassin and Nicolete* (Lang), *The Story of the Volsungs* (Magnússon/Morris), *The Fall of the Nibelungs* (Armour), *The Mabinogion* (Schreiber), Dante's *Divine Comedy* (Longfellow; Cary), Tasso's *Jerusalem Delivered* (Fairfax), Ariosto's *Orlando Furioso* (Rose), Cervantes's *Don Quixote* (Ormsby), *The Arabian Nights Entertainments* (Scott), *Tales from the Arabic* (Payne), the Code of Hammurabi (Johns), Confucius's *Analects* (Legge), Laozi's *Tao Teh King* (Legge), the *Bhagavad Gita* (Arnold), *The Wisdom of Confucius* (Jennings), *The Book of War* (Calthrop), Somadeva's *Kathá Sarit Ságara* (Tawney), Dandin's *Hindoo Tales* (Jacob), Benjamin of Tudela's *Itinerary* (Adler), Omar Khayyam's *Rubaiyat* (FitzGerald), Marco Polo's *Travels* vols. 1–2 (Yule/Cordier) and the Egyptian *Book of the Dead* (Budge). All translators were date-checked, no PDFs/scans were ingested, and all 28 files plus `audit/world_literature_works.json` were mirrored and verified at HF commit `8b6cd629762bc85131c59b8f9bdfb5d91ecb37eb`; snapshot `tool/world_literature_works.json`, mirror script `tool/mirror_world_literature.py`. `dart analyze` and `git diff --check` clean.
- **Ancient Library public-domain print transcription ingested (HF-mirrored Tier A, 145 declamations).** Added **Pseudo-Quintilian’s Declamationes Minores** as 145 reader works from the Ancient Library transcription of **C. Ritter’s 1884 Teubner edition** (`M. Fabii Quintiliani Declamationes quae supersunt CXLV`). Ancient Library work metadata declares **Public Domain Mark 1.0**; the underlying edition and Latin text are public domain. Reconstructed TEI and a raw JSON source archive are mirrored under `ancient-library-prints/`; all 145 files, raw JSON archive and `audit/ancient_library_prints_works.json` verified at HF commit `b0cf97cb0bea4776ab32f303e6242ec9df9dd4f5`. Collection `ancient-library-prints` and generator mapping added; `dart analyze` clean.
- **Classical-history expanded to 241 works (HF-mirrored Tier A).** Added four public-domain e-texts from Project Gutenberg: Suetonius’s *Lives of the Twelve Caesars* (Thomson/Forester translation), A. H. J. Greenidge’s *History of Rome During the Later Republic and Early Principate*, and Edward Gibbon’s *Private Letters* vols. 1–2 (ed. Rowland E. Prothero). Collection now **241 works** (170.2 MB); raw texts mirrored, and all 241 files and `audit/classical_history_works.json` verified at HF commit `9b5ee4fa894966ed592d49334866730d808ef834`. `dart analyze` clean.
- **Classical-history expanded to 237 works with Gibbon and Mommsen (HF-mirrored Tier A).** Added **13 public-domain Project Gutenberg histories**: Edward Gibbon’s *Decline and Fall of the Roman Empire* vols. 1–6 (ed. Henry Hart Milman), Theodor Mommsen’s *History of Rome* Books I–V and *Provinces of the Roman Empire* vols. 1–2 (tr. William Purdie Dickson). Collection now **237 works** (165.4 MB); raw texts mirrored under `authors/.../project-gutenberg/`; all 237 files and `audit/classical_history_works.json` verified at HF commit `5c69f52bcc3f3c6a5dc8be0129828b48effd79c0`. `dart analyze` clean.
- **Classical-history e-text intake extended to 224 works (HF-mirrored Tier A).** Added public-domain Project Gutenberg e-texts in batches to `classical-history`, reaching **224 works** (147.1 MB). The latest 29 additions include Arrian's *Anabasis of Alexander* (Chinnock) and *On Coursing* (Dansey); Theophrastus's *Characters* (Bennett/Hammond); Celsus's *Of Medicine* (Greive); Longinus's *On the Sublime* (Havell); Justinian's *Institutes* (Moyle); *Select Epigrams from the Greek Anthology* (Mackail); *Specimens of Greek Tragedy* (Goldwin Smith); Petronius's *Satyricon* (Burnaby); Augustine's *Confessions* (Pusey) and *Donatist Controversy* (King); Dionysius of Alexandria's *Letters and Treatises* (Feltoe); John of Damascus's *On Holy Images* and John Chrysostom's *Leaves* (Mary Allies); Hippolytus's *Apostolic Tradition* (Easton) and *Philosophumena* vols. 1–2 (Legge); Paulus Aegineta's *Seven Books* vols. 1–3, Origen's *Writings* vols. 1–2, Clement of Alexandria's *Writings* vols. 1–2 and Hippocrates's *Genuine Works* vol. 1 (Francis Adams/William Wilson/Frederick Crombie); Horace's *Art of Poetry* (Colman); Gregory of Tours's *History of the Franks* (Brehaut); *Early Lives of Charlemagne* (Grant); and *The Writings of the Apostolic Fathers* (Roberts/Donaldson/Crombie). All 224 raw e-texts and `audit/classical_history_works.json` are mirrored in `cstr/crispfolio-sources` at HF commit `03a33ab5e5992528bb486abc1169ea474763e070` and verified by size/SHA-256; no PDFs or scans were ingested. `tool/classical_history_works.json` is the audit snapshot and `tool/mirror_classical_history.py` refreshes it.

- **CAT-12 Research workflow polish (scroll sync, side-by-side search reading, typography, RTL footnotes, availability, MCP policy).**
  - Enforced permitted scope and citation metadata exposure over MCP in [`mcp.dart`](../packages/folio_tools/lib/src/mcp.dart) and [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart) (`forStore` pack filtering on `format_citation` and `search_scopes`, redaction of local `file://`/filesystem `source` paths over MCP, and blocking private local search history actions over MCP by default; tested in [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart)).
  - Added persisted `resultTextSize` and `panelWidth` preferences in [`shelf.dart`](../app/lib/data/shelf.dart), a separate `Result text size` slider in [`settings_page.dart`](../app/lib/pages/settings_page.dart), a live accessible `Online`/`Offline-only` status indicator in [`status_bar.dart`](../app/lib/parts/status_bar.dart), temporary independent scroll (`Independent scroll` chip + `Alt+L`/`Alt+P`) in [`parallel_panes.dart`](../app/lib/pages/reader/parallel_panes.dart), a draggable/keyboard-adjustable (`Alt+[`/`Alt+]`) reader side-panel resizer in [`body.dart`](../app/lib/pages/reader/body.dart), a wide-screen docked side-by-side reader retained across query switches in [`search_all_page.dart`](../app/lib/pages/search_all_page.dart), RTL-aligned `HitTile` using `resultTextSize` in [`hits.dart`](../app/lib/parts/hits.dart), and Unicode LRI/PDI BiDi-isolated RTL footnote and gap markers (`isolateBidiMarker`) in [`passage_text.dart`](../app/lib/parts/passage_text.dart), with DE/FR strings and widget tests in [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- Added [contextual Georges checks](../tool/GEORGES.md#corroborating-sparse-senses) for supported readings previously blocked by single citations. Sentence glosses can use an aligned syntax tag to disambiguate a lemma. Readers can choose it manually when the form remains ambiguous.

- **CAT-06 Typed base-work ↔ derivative navigation and related research scope.**
  - Extended [`reception_links.dart`](../packages/folio_core/lib/src/reception_links.dart) with
    `gloss`, `verseAdaptation`, and `continuation` relation kinds, external work title fields for
    unresolved external base works, directional `WorkRelationView` (`baseWorks`, `derivatives`,
    and `translations` kept under their established work grouping), and `toSearchScope()` exporting
    matched installed editions into a CAT-07 `SearchScope` with an explicit non-assertion
    disclaimer (tested in
    [`reception_links_test.dart`](../packages/folio_core/test/reception_links_test.dart)).
  - Extended `reception` / `trace_reception` in
    [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart) with
    `direction`, `relation`, directional `relations` JSON, and `save_scope` (tested in
    [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart)).
  - Upgraded `_ReceptionLinksSection` in
    [`authors_page.dart`](../app/lib/pages/authors_page.dart) and added `initialScopeId` handoff in
    [`search_all_page.dart`](../app/lib/pages/search_all_page.dart) with German/French translations
    and widget tests in [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- Tested [24 genuine verb uses and four forms of *lex*](../tool/GEORGES.md#verb-challenge) alongside the original 42 passages. The helper correctly withheld all four false matches. Neither ranking method justified a default change.
- **CAT-07 Reusable search scopes and local query history.**
  - Added [`search_scopes.dart`](../packages/folio_core/lib/src/search_scopes.dart) (`SearchScope`,
    `SearchScopeFacets`, `ResolvedSearchScope`, `SearchQueryEntry`, `SearchScopeStore`) supporting
    named sets of stable edition IDs and declarative metadata facets with missing/offered pack and
    revision-drift detection, plus local-only recent/starred query history with pause/resume logging
    and deleted-scope safety (tested in
    [`search_scopes_test.dart`](../packages/folio_core/test/search_scopes_test.dart)).
  - Added `SearchScopeLibrary` (`search_scopes.json` in `FolderLibrary` and `Shelf`, separate from
    reading workspaces), registered `scopes` / `search_scopes` in
    [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart), and
    enabled `text="scope:<name|facet-expr>"` in
    [`reading.dart`](../packages/folio_tools/lib/src/commands/reading.dart) and
    [`concordance.dart`](../packages/folio_tools/lib/src/commands/concordance.dart) (tested in
    [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart)).
  - Wired scope chips, live-preview scope dialog, missing/changed pack warning banner, starred
    queries, and pause/clear recent history controls into
    [`search_all_page.dart`](../app/lib/pages/search_all_page.dart) with German/French translations
    and widget tests in [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- **SCH-03–SCH-10 Scholarly Infrastructure & 11-Language Philosophical Terminology Registry.**
  - Expanded [`term_concordance_terms.dart`](../packages/folio_core/lib/src/term_concordance_terms.dart) and [`term_concordance.dart`](../packages/folio_core/lib/src/term_concordance.dart) (`SCH-03`) to 220 cross-tradition philosophical concepts across 11 languages/scripts (`ar`, `ar/Hebr`, `he`, `grc`, `la`, `fa`, `syc`, `sa`, `en`, `de`, `fr`) with 220/220 concepts carrying primary-source `loci` resolved to `SCH-04` works (`resolveLocusWorkId`, covering 205+ concepts) and `SCH-10` reception chains (`ReceptionGraph.linksForConcept`), Semitic proclitic-aware matching, lemma fallback, TSV/JSON glossary I/O, cross-edition audit (`compareTerminology`), whole-work profiling with co-occurring concept clusters (`profileWork`, `conceptCoOccurrences`, `exportWorkProfileTsv`), binned conceptual progression (`conceptProgression`, `exportConceptProgressionTsv`, `folio terms --progression=yes --bins=<n>`), GraphML/DOT concept co-occurrence network exports (`exportConceptNetworkGraphMl`, `exportConceptNetworkDot`, `folio terms --format=graphml|dot`), cross-work multilingual profile comparison (`compareWorkProfiles`, `exportWorkComparisonTsv`, `folio terms --profile_with`), cross-corpus subcorpus profiling integrated with `CAT-07` `SearchScope` (`profileCorpus`, `exportCorpusProfileTsv`, `folio terms --text=scope:<name|facet-expr>|all|id1,id2`), 11-language flashcards + Anki TSV export, opt-in inline dotted underlines in `ReaderPage` / `PassageText` (`Shelf.showTerms`), and clickable loci, reception chips, saved `SearchScope` filter chips, Work & Subcorpus Concept Index (`All` / saved scopes with edition drill-down, inline progression bars, Copy TSV, and one-tap GraphML copy), and cross-work Compare fallback in [`terminology_page.dart`](../app/lib/pages/terminology_page.dart).
  - Expanded [`scholarly_identity.dart`](../packages/folio_core/lib/src/scholarly_identity.dart) (`SCH-04`) to 68 canonical cross-script authors and 101 canonical works spanning Greek, Syriac, Arabic, Judaeo-Arabic, Hebrew, Persian, Sanskrit, Latin, Danish, English, German, and French with shared short-name collision guards.
  - Extended [`quotation_candidates.dart`](../packages/folio_core/lib/src/quotation_candidates.dart) (`SCH-05`) with optional Semitic proclitic normalization and a 6-panel multi-tradition held-out commentary benchmark with pure negative controls.
  - Expanded [`shelfmark_reconcile.dart`](../packages/folio_core/lib/src/shelfmark_reconcile.dart) (`SCH-06`) across Islamic, Geniza (`CUL T-S`), Oriental, and European repositories, `ESTC`/`STC`/`CSEL`/`CCSL`/`CCCM`/`MGH` bibliographies, and `exportReconciliationTsv` (`folio shelfmarks --format=tsv`).
  - Added reviewed early-print & medieval Latin abbreviation registers, `verifyDiplomaticOffsets`, and `summarizeDiplomaticSync` in [`diplomatic_sync.dart`](../packages/folio_core/lib/src/diplomatic_sync.dart) (`SCH-07`, `folio diplomatic --rules --summary`).
  - Expanded [`historical_dictionary.dart`](../packages/folio_core/lib/src/historical_dictionary.dart) (`SCH-08` × `SCH-04`) to 25 canonical historical dictionaries with language filtering (`lookupHistoricalDictionaries`), inline prose citation extraction (`extractInlineDictionaryCitations`), unified canonical work-ID resolution (`resolveCitationWorkId` with LSJ/Lewis & Short abbreviations + `resolveLocusWorkId` fallback across all 101 `SCH-04` works), and `folio historical-dict --language --target_language --citations`.
  - Added critical-edition formatter, TSV/Markdown apparatus exporters, and pairwise `witnessAgreementMatrix` to [`manuscript_apparatus.dart`](../packages/folio_core/lib/src/manuscript_apparatus.dart) (`SCH-09`).
  - Expanded [`reception_links.dart`](../packages/folio_core/lib/src/reception_links.dart) (`SCH-10`) to 72 reviewed citable links (including Porphyry’s *Isagoge* `grc → syc → ar → he → la`, Aristotle’s *Poetics*/*Rhetoric*/*De caelo*/*De generatione et corruptione*, Plato’s *Sophist* → Plotinus, Avicenna → Bar Hebraeus, Suhrawardī → Mullā Ṣadrā, Maimonides’s *Guide* & *Millot ha-Higgayon* → Moses ibn Tibbon / Gersonides → Crescas → Spinoza, Anselm → Descartes → Leibniz’s *Théodicée* → Kant → Hegel’s *Wissenschaft der Logik*, and Nāgārjuna → Śaṅkara), added `ReceptionGraph.traceTerminology` (`folio reception --terms` + clickable bridge chips in [`authors_page.dart`](../app/lib/pages/authors_page.dart)), and published [`docs/SCHOLARLY_TOOLS.md`](SCHOLARLY_TOOLS.md).

- **Crisp Diacritics `Polytonic Gentium 6.108` & `FOLIO-LATIN-031`.**
  - Pinned `Polytonic Gentium 6.108` (`31dcf62c...` from `CrispStrobe/crisp-diacritics` `e8c1b9d7`) alongside `Niqqud Noto 2.008`, `Crisp Tashkeel Prose 0.200`, and `Crisp Arud 1.001` in [`diacritics_fonts.dart`](../app/lib/data/diacritics_fonts.dart) with SHA-256 verification and corrupted-cache recovery (tested in [`diacritics_fonts_test.dart`](../app/test/diacritics_fonts_test.dart)).
  - Completed **`FOLIO-LATIN-031`**: guarded [`latinQuantityForm`](../packages/folio_core/lib/src/latin_quantity.dart) against vowels followed by Unicode combining marks (e.g. NFD `vita\u0304`, `vita\u0301`, `vita\u0306`, `a\u0304`, `a\u0301`) and added reversible-edit contract tests in [`latin_pipeline_test.dart`](../packages/folio_core/test/latin_pipeline_test.dart) matching `crisp_diacritics.latinMarkChanges` / `reverseLatinMarkChanges` (706/706 `folio_core` tests passing).

- **CAT-05 Citation styles and explicit page evidence.**
  - Extended [`edition_citation.dart`](../packages/folio_core/lib/src/edition_citation.dart) with
    `CitationStyle` (`chicagoNote`, `chicagoBibliography`, `mlaInText`, `mlaWorksCited`),
    `CitationLocationKind`, and `CitationPageEvidence` distinguishing `editionPrintPage`,
    `scanImage`, `canonicalPassage`, and `syntheticSegment`, preserving non-numeric volume/folio
    labels, omitting unverified printed pagination with an explicit `omissionReason`, and including
    stable `editionId`, `sourceVersion`, licence, and attribution in structured JSON export (tested
    in [`edition_citation_test.dart`](../packages/folio_core/test/edition_citation_test.dart)).
  - Wired `citation` / `format_citation` into
    [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart) (tested
    in [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart)) and added the reader
    `Cite passage` dialog with one-tap style/JSON copy and explicit page-evidence badge to
    [`passage_details.dart`](../app/lib/parts/details/passage_details.dart) with German/French
    translations and widget tests in
    [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- **BIB-10 / MED-33 / EVD-03 CLI/MCP + reader UI wiring and `crisp_language` format CI fix.**
  - Formatted all 11 unformatted Dart files in `packages/crisp_language/` to restore green
    `dart format --output=none --set-exit-if-changed -l 100 .` on `main`.
  - Wired `lxx` / `septuagint_correspondences` (`BIB-10`), `dependence` / `search_dependence`
    (`MED-33`), and `marks-evidence` / `diacritic_evidence` (`EVD-03`) into
    [`study_commands.dart`](../packages/folio_tools/lib/src/commands/study_commands.dart)
    (tested in [`tools_test.dart`](../packages/folio_tools/test/tools_test.dart)).
  - Surfaced the `BIB-10` MT ↔ LXX structural divergence card in
    [`passage_details.dart`](../app/lib/parts/details/passage_details.dart) with German/French
    translations and widget tests in
    [`scholarly_ui_wiring_test.dart`](../app/test/scholarly_ui_wiring_test.dart).

- Enabled both Ancient Greek CrispNLP models in the browser model catalogue, passage picker and analysis worker. Added [Luke 24:32 worker checks](../tool/check_greek_worker.mjs) for both downloads.
- Measured the Georges predictor on [42 Clementine passages](../tool/GEORGES.md#real-passage-checks). Three of 24 singly labelled targets received correct suggestions, all for *creo*. The other 21 received none. Kept the existing scope and threshold.
- Added [Abbott-Smith and HebrewStrong downloads](LEXICON_SOURCES.md#installing-the-two-biblical-dictionaries). Verified all 5,896 Greek and 8,674 Hebrew and Aramaic articles through import and reopening, plus word and Strong number lookups and first-tap reader tests.
- Verified the [Jastrow 1903 local import](../tool/jastrow/README.md) against the publisher’s database metadata and all 32,512 linked records. Kept printed homograph labels separate from lookup keys. Recorded two equivalences and four gaps.
- Added [offline sentence dictionary choices](LATIN_WORDS.md#choosing-a-definition-in-a-sentence) for Georges and private Latin lexicons. Imported TEI definitions and translations can be selected per occurrence. Readers can inspect examples and notes alongside them. The optional model skips manually glossed targets and edition glosses remain protected.
- Added WORDS-assisted citation recovery across both Georges volumes. Recovery on the original 212 selected snippets increased from 54 to 71. A second opt-in selection covers four more articles with 25 Latin snippets. [Reproduction and limitations](../tool/GEORGES.md).
- Compared the shared Georges ranker with and without paradigm and infinitive checks on 35 development sentences and 21 new sentences. On the second set each version suggested four correct senses and abstained on 17. These authored cases do not establish accuracy on real editions.

- Kept private dictionary readers independent of the manuscript and edition registries after an offline browser test exposed a failed asset fetch.
- Added [Georges 1843 article and sense extraction](../tool/GEORGES.md), a local citation index, candidate links to Lewis & Short and opt-in German suggestions. The [line index](../tool/georges1843/README.md#search-both-ocr-volumes-locally) is a separate tool for checking OCR and locating source lines.

- Indexed [both ETH Georges volumes](../tool/georges1843/README.md#search-both-ocr-volumes-locally) for local review. Verified 1,944 page IDs, 275,018 OCR lines and 22 separate source anchors. The uncorrected search matched 19 sample keys at their exact lines.

- Added 22 [Georges 1843 entries](../tool/georges1843/README.md) from both ETH volumes to the Latin dictionary menu. Verified the German reading of *creavit* in the word pane. Kept the later edition external after checking the [available grants](LEXICON_SOURCES.md).
- Added direct, private import of Dictan FDB v3 and DictUnifier Body.data files and zipped Mac dictionary bundles. Checked the full UZH file through the Dart pack builder and all three Mac dictionaries through the record parser.

- Restored the external Georges article link and verified the deployed Genesis lookup for *creavit*. Added [local dictionary converters](LEXICON_SOURCES.md#bring-your-own-file) for Dictan and DictUnifier. Converted 54,743 and 54,815 records respectively in private tests and verified that the two Zürich *creo* entries survive packing.
- Recorded [dictionary rights and edition evidence](LEXICON_SOURCES.md), including two Georges 1843 homographs and three Hebrew–Greek concordance links checked against the scans.

- Restored external Georges article links and withdrew the four-file download pending documentation of the digital edition’s provenance. Existing local dictionaries remain on the device.
- Distinguished the 1843 ETH Georges and the 1913–18 print edition in the bibliographic register. Recorded the separate Lewis elementary edition and corrected the digital Lane attribution.
- Moved raw syntax JSON into the syntax information dialog, combined the Latin sentence controls and removed duplicate grammar labels.

- Added the [asset manager](LEARNING-SPEECH.md#asset-manager) for CrispASR and GGUF downloads, with verified file sizes and digests, shared playback files and searchable language filters in both catalogues.
- Added German voice choices and French and Spanish voices to web playback.

### Archived language analysis milestones

- [x] **NLP-10** Audit competing Latin candidates by feature and lemma. Expose compatible additional readings in word study while preserving the original first choice and supplied grammar. Measure added coverage, ambiguity and first-choice changes on the six development corpora. Test on the VM and in Chromium.

- [x] **NLP-11** Validate the remaining 261 lemma, 75 word class and 119 inflection cases on independent sentences before changing the preferred reading.

  - Freeze the reader at af6e6709. Use the screened Querolus, Sabellicus and two Ennius samples. Measure recurrence of the development discrepancies and compare shared-first ranking with a restricted alternative that requires a model word class unsupported by the reader and one matching shared lemma. Report strict gains, losses and unresolved cases separately. Keep the existing first choice unless a policy improves every sample without losing any correct first readings.

- [x] **NLP-13** Compare WORDS noun entries against the edition or unambiguous reading gender. Keep compatible alternatives, offer a resettable meaning choice per occurrence in sentence study and protect edition glosses. Evaluate with the pinned dictionary and Vulgate, unit tests and Chromium. Keep the WORDS pack adapter and selection state in Folio.

- [x] **NLP-14** Evaluate contextual sense ranking on the pinned Lewis and Short binary citation set. Compare Latin BERT with frequency and surface baselines using disjoint normalized contexts. Add a reusable local CrispNLP inference tool with exact occurrence selection. Connect Folio to optional installed Lewis and Short sections, keep source identifiers distinct from WORDS and Georges, preserve editorial and manual choices, and abstain on ambiguous mappings. Test actual weights, dictionary, native and browser behavior.
  - [Local helper setup and evaluation](https://github.com/CrispStrobe/CrispEmbed/blob/135e1325691138ce07f0128dc84cfef556d6718e/tools/nlp/LATIN_WSD.md). With Lewis & Short installed, open **Study this sentence → Glosses** and explicitly send the sentence to the loopback helper. The numbers in parentheses are word positions. Suggestions are temporary.
  - Five grouped folds scored 6,407 of 8,347 correctly. At the 0.02 cosine margin, 5,106 of 6,093 returned suggestions were correct. The installed dictionary resolved 154 of 201 keys under strict article checks. No Vulgate accuracy claim or automatic gloss replacement.


- [x] **NLP-01** Version the shared Dart analysis contract and publish a reproducible dependency for both clients. Represent source spans in UTF-8 bytes and UTF-16 units, candidate identity, evidence, uncertainty, selected readings and resource versions.
- [x] **NLP-02** Move general Latin analysis into the shared engine. Generate licensed WORDS paradigms from pinned sources. Exercise ambiguous readings, compounds, pronouns, contractions, spelling and unknown words.
- [x] **NLP-03** Share case, gender and number agreement and sentence ranking. Keep conflicting evidence and alternatives. Continue the LAT-10 case audit on development corpora.
- [x] **NLP-04** Bridge native and browser predictions to the same analysis. Require exact surface and range alignment. Run live parity checks with and without model predictions.
- [x] **NLP-05** Resolve dictionary headwords and alternatives through the shared API. Keep article rights, downloads, edition selection and sense display in consumers.
- [x] **NLP-06** Expose conservative and optional predicted vowel lengths, syllables, stress and meter evidence separately. Apply reversible Unicode edits through crisp-diacritics with no automatic document mutation.
- [x] **NLP-07** Wire CrispOffice inspection, inflection, proofreading suggestions, preview and explicit application with undo. Test the actual CLI and editor.
- [x] **NLP-08** Wire CrispFolio word and sentence views and CLI. Compare shared and previous behavior before retiring duplicate paths. Keep Bible references, commentary, alignment, edition overrides and reading history local.
- [x] **NLP-09** Exercise the shared contract with Greek, Hebrew, Arabic and Persian, preserving script-specific analyses and model capabilities. Document pinned sources and test outcomes, including unavailable capabilities.

- [x] **LAT-07d Morphology transfer.** [Two further works](LATIN_AUTHORS.md) with 13,910 tagged words, screened against prior samples and the 87 listed expansion sources. Keep these and LAT-07b outside rule selection. Earlier syntax and teacher training exposure remains unverified.
- [x] **LAT-08 Candidate coverage.** [Gap audit and pronoun paradigms](LATIN_CANDIDATES.md) raised strict candidate coverage from 47,318 to 49,556 of 71,261. Ennius regression results were unchanged. The Sabellicus replay gained 276 complete candidates.
- [x] **LAT-09 Gender and agreement.** [Gender audit and sentence hints](LATIN_GENDER.md) distinguish missing gender, compatible common forms and explicit conflicts. Offline hints matched 800 of 882 scored genders and 43 of 46 in the reserved Ennius sample. Hints stay outside strict scores.

## 2026-12-30

- Connected passage playback to system voices on Apple platforms, Android and Linux. Each completed utterance advances the queue. Stop cancels pending segments.
- Verified 266 Gutenberg commentary and sermon paths, sizes, licences and SHA-256 values against the published catalogue at dcc42264.

- Added passage and range playback for aligned editions on the web. The reader offers local system voices and optional English and German CrispASR voices.
- Integrated catalogue TSV export, author lookup, Arabic construct chains and a build-pinned dataset index.
- **LAT-01 Morphology.** Generate paradigms from stems and principal parts. Extend the frequency range and support irregulars, compounds, enclitics, historical variants and medieval spellings. Keep hypothetical analyses of unseen words identifiable and separate from attested dictionary records. Check candidate recall, false positives and index size.
- **LAT-02 Evaluation.** Report strict and convention-aware results by corpus and word class. Separate missing candidates, ranking errors and annotation differences on 71,261 tagged words. Record input hashes, lexical and feature matches, dependency, quantity and runtime measurements.
- **LAT-03 Lexicography.** Generate a multilingual name and dictionary index with spelling variants, paradigm, gender where known, entity class, article identifiers, sources and licensing. Keep homonyms distinct. Share lemma and article resolution across dictionaries. Keep historical entity identification separate from inflection. Test forms and names absent from the source fixtures.
- **LAT-04 Context.** Train a compact ranker over compatible analyses using reviewed training splits. Combine local government, agreement, address, clause and verb evidence with optional aligned CrispNLP morphology and dependencies. Compare lexical, contextual and model-assisted order on identical candidates. Retain alternatives and measure regressions by genre before changing defaults.
- **LAT-05 Quantity.** Integrate lexical stems, inflectional quantities, contextual predictions and metrical evidence with the crisp-diacritics workflow. Offer original, shared and predicted vowels with explicit uncertainty. Measure vowel precision and coverage on held-out material. Keep the font responsible only for rendering.
- **LAT-06 Reader.** Connect the shared analysis to web and native word and sentence views. Verify that tapping *creavit* leads to the same analysis, dictionary choices and quantity evidence in both. Respect editorial precedence, manual selection, offline fallback, model availability and UTF-8 alignment. Check ambiguous, unseen and repeated forms, source preservation and reader performance.
- **LAT-07a Spelling and case audit.** [Documentary Latin](LATIN_HYPOTHESES.md) and [all 15 strict regressions](LATIN_CASE_AUDIT.md) reviewed. Retain the ambiguous *cum* cue pending independent evidence.
- **LAT-07b Additional works.** [Overlap-screened evaluation](LATIN_HOLDOUT.md) covers offline morphology on two additional Seneca plays and CrispNLP syntax on four sixth-century authors. The learned case component cost one strict match on the plays.
- **LAT-07c Predicted macrons.** [Paired evaluation](LATIN_MACRONS.md) on Kirtland’s reader and three new verse books. Count shared and additional marks separately, including gains and losses from CrispNLP.
- Add [name hints](LATIN_WORDS.md#biblical-names) for *Emath*, *Esther*, *Helcias*, *Merari* and *Nun*. Distinguish Hebrew acrostic headings in Psalms and Lamentations.
- Expand [biblical name hints](LATIN_WORDS.md#biblical-names) to 160 entries. Distinguish *Satana* in direct address and after a preposition, and connect PROIEL *Antiochea* to *Antiochia*.
- Recheck *maria* after adding nautical and direct address cues. Allow a [sentence reading](LATIN_WORDS.md#sentence-study) to be selected and reset for one occurrence.
- Recheck [*maria* in poetry](LATIN_WORDS.md#seas-in-poetry) with edition vocabulary. Verified the nine CIRCSE lemmas, separate Virgil and Lucan samples, coordinated names and the 54 Vulgate readings.
- Compare [neuter plural case ranking](LATIN_WORDS.md#neuter-plural-case) across all 15 UD Latin r2.14 files. Check nominative and accusative matches separately.
- Restore the three lost nominatives in ITTB and PROIEL and recheck all 5,359 neuter plurals.
- Compare [Latin phrase readings](LATIN_WORDS.md#homographs-in-word-study) with isolated lookup. Across five UD treebanks, all 378 matches for *creatura*, *creaturae* and *creaturam* are nouns. Keep the participle available in the reader.
- First UI slice: catalogue facet dialog, counts conditioned on other filters, hierarchical subject and literary form selection, unknown versus verified absence, author/source views and filtered TSV export. Pilot bare factual tags on canonical works only; edition/work detail views show classification scope, evidence, revision and separate licence. Tradition and region remain unclassified pending reviewed evidence. Broader coverage, provisional controls and shareable filters remain open.
- Chronology foundation: typed source-backed event claims, original eras and year limits, conservative approximate Hijri search bounds, inclusive overlap, independent metadata licence gate, unknown-date separation and deterministic chronology ordering. Populate reviewed dates and wire UI ranges and sorting in subsequent slices; legacy floruit strings are not parsed as life events.
- **IND-PG-01/02 — historical English reading editions:** published and independently verified 24 source files (28,640,316 UTF-8 bytes) in `cstr/crispfolio-sources`. [Batch 1 registry](../tool/indic_pg_b01.json): eight editions including Dhammapada, Bhagavad Gītā, Jātaka and Rāmāyaṇa. [Batch 2 registry](../tool/indic_pg_b02.json): sixteen editions including remaining Ganguli Mahābhārata books 2–18, remaining Dutt Rāmāyaṇa volumes 2–4, Harivaṃśa, Viṣṇu Purāṇa, Śaṅkara/Thibaut Part I, Kālidāsa and Śūdraka. All sixteen files match size and original cleaned Git blob at [HF revision f4bcf4c](https://huggingface.co/datasets/cstr/crispfolio-sources/commit/f4bcf4cee9501836b6bd468117ec9c31445e4079). Batch 1 public-domain licence metadata correction succeeded. The existing [importer](../tool/mirror_indic_pg.py) retains provenance, edition scope, credits and immutable readback; app-specific reader navigation and local import smoke tests remain separate and unverified.
- **IND-BATCH-03 — published and verified:** [six PG editions](../tool/indic_pg_b03.json) (2,782,701 bytes) and [four original-language SARIT TEI witnesses](../tool/indic_sarit_b03.json) (1,078,372 bytes) passed upstream Git-blob deduplication and checksum verification: Rāmānuja/Thibaut Śrībhāṣya (PG 7297, recovered Latin-1), Woodward Dhammapada, historical Buddhist catechism/compilations and Bühler's Jain study; Pātañjalayogaśāstra, Pravarasena's Māhārāṣṭrī Prakrit Setubandha, Jain Yogapradīpa manuscript witness, Sarvadarśanasaṃgraha. Preserve SARIT CC BY-SA 3.0/4.0 as Tier B, never claim critical collation; Yogapradīpa catalogue says 142 verses, TEI 139 groups/141 labels; source Setubandha declares sa-Latn despite Prakrit. PG 3283 still fails original blob check. Neumann three volumes and Johnston Yoga Sūtras already in HF; skipped duplicates. Workflow [52831113783](https://github.com/CrispStrobe/CrispFolio/actions/runs/52831113783) completed successfully; all ten HF paths independently match exact byte size and Git blob (PG revision d371d33, SARIT revision dda3c46); reader smoke tests remain unverified.
- **IND-BATCH-04 — published and verified:** [PG registry](../tool/indic_pg_b04.json), [SARIT registry](../tool/indic_sarit_b04.json), [workflow 52833751992](https://github.com/CrispStrobe/CrispFolio/actions/runs/52833751992). eight independent historical English PG editions (5,878,153 UTF-8 bytes) and two SARIT original-language scholarly witnesses (2,072,481 bytes). PG: Dasgupta History of Indian Philosophy vol. I, Eliot Hinduism and Buddhism vols. I–III, Shinran Buddhist Psalms (Yamabe/Beck), Arnold Indian Poetry, Tagore/Underhill Songs of Kabir, and Monier-Williams Buddhism. Record comparative historical scholarship as such, not scripture; poetry anthologies/selection scope explicit. SARIT: Āryadeva Caryāmelāpakapradīpa (editor/copyright holder Wedemeyer explicitly distributes CC BY-SA 3.0; retain critical apparatus and multilingual glossaries) and Vṛnda Siddhayoga (1894 base, CC BY-SA 4.0, commentary omitted, duplicate/missing chapter labels preserved, historical medical scholarship only). Skip existing SARIT Buddhacarita and Padārthadharmasaṅgraha; hold rough OCR, PG 57380 (Moore introduction author died 1961), PG 3283 (both plain text variants fail exact upstream blob check). Local Python TEI validation passed on both exact full files; all eight PG source and cleaned Git blob pins verified. HF path check confirmed all ten destinations were absent before publication. Workflow 52833751992 succeeded; independent HF stat checks verified all ten paths, exact sizes and blobs (PG revision 6843454; SARIT revision 5b4e55d). App reader smoke tests remain separate.
- **IND-BATCH-05 — published and independently verified:** [registry](../tool/indic_pg_b05.json), [workflow 52835471160](https://github.com/CrispStrobe/CrispFolio/actions/runs/52835471160). 18 PG English files (13,970,065 UTF-8 bytes), including all seven parts of the four-volume Vihari-Lala Mitra Yoga Vāsiṣṭha (1891–1899 historical translation, photographic reprint source and transcriber corrections preserved; translator death date not asserted), all eighteen books/124 chapters of Tawney Kathāsaritsāgara (1880–1884), Dasgupta Yoga as Philosophy and Religion, Vivekananda Jñāna Yoga part II, Olcott Life of Buddha, Tagore Gitanjali (existing German work ID reused) and Sadhana, Müller India lectures, Hearn Gleanings, Mackenzie Indian Myth and Legend, Macdonell History of Sanskrit Literature, and Oman Great Indian Epics. Mark studies, adaptations and selections distinctly from full original translations. PG 41563 recovered via ASCII witness rather than mismatched Latin-1; PG 8390, 5173, 4278 and 22782 held for source blob/marker issues. No SuttaCentral. Exact source and cleaned Git blob checks completed for all 18; all 18 destination files absent at preflight; local Python validated BOM-bearing modern PG files (74250, 72368, 73417) and all catalogue records. Workflow 52835471160 succeeded; all 18 paths independently match exact byte size and cleaned Git blob at [HF revision e48f1ba](https://huggingface.co/datasets/cstr/crispfolio-sources/commit/e48f1ba4fcff1f5f52e49a4edfb870ad5c5bb121). Reader QA remains pending.

- Moved sentence methods and the raw dependency trace behind the information controls. Latin syntax distinguishes model labels from rule-based readings. In the short genealogy pattern *Isaac autem genuit Jacob*, a second subject label on the final name is displayed as an object with a rule marker. The original dependency and head index remain available for comparison.

- Web Settings now shows the running build and a Hard reset button. A [direct recovery link](https://crispstrobe.github.io/CrispFolio/readings/update/index.html?reset=1) also works for readers installed before the button existed. Reset activates a new copy of the app shell while leaving user data in place.

- Activated 17 Middle Dutch readings from 16 sources after [checking their grants and published files](https://github.com/CrispStrobe/CrispFolio/actions/runs/52809045852). Their 116,945 passages include two transitional prints and two historical critical transcriptions.

- Bundled the glyphs used by the simplified Chinese, traditional Chinese, Japanese and Korean edition titles in two small font subsets. The reader smoke test reopens both edition menus offline and checks for missing fallback requests.
- Added contextual readings for Arabic adverbials and genitive complements, with [examples and counterexamples](crispnlp.md).

- Activated [76 manuscript readings](https://github.com/CrispStrobe/CrispFolio/actions/runs/52785601148) and [20 further Middle English editions](https://github.com/CrispStrobe/CrispFolio/actions/runs/52798405208) after independent checks of the published files. The manuscript batch contains 337,699 passages and 4,842,567 tokens.

- Audited 66 additional Middle English catalogue leads and tested 45 readings from 44 sources in the reader, covering 86,962 passages and 2,050,471 tokens. Verified the [publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52779955583) against source files, catalogue, manifest and receipt. Added all 45 to the reader. The [audit](../tool/scholarly_etext_cme-history_audit.json) lists 22 holds.

- Added 40 Middle English editions from the [CME publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52765230032), after excluding eight overlaps with earlier witnesses.
- Added eight Latin editions and [17 further CroALa witnesses](https://github.com/CrispStrobe/CrispFolio/actions/runs/52778731573), including four attributed historical translations from Greek. Reopened all 25 from verified snapshots with `tool/verify_additional_etext_packs.dart --scholarly PIN_FILE SNAPSHOT_DIR` and checked 20,601 passage references and 244,118 tokens.
- Added [57 commentary variants](OTZAR_COMMENTARY_FOLLOWUP.md) after [publication and read-back](https://github.com/CrispStrobe/CrispFolio/actions/runs/52778544391). These include 22 complete plain and pointed pairs, two partial pairs and nine edition-specific transcriptions.

- [Latin word study](LATIN_WORDS.md#homographs-in-word-study) separates
  unambiguous forms from spellings that match several lemmas. The concordance
  follows the chosen group. Arabic reading selection now ranks construct
  chains, prepositions and the opening invocation using local context.
- Word study shows two example passages before expansion. The reader labels
  machine translations once and opens attribution and usage information on
  demand, including for additional visible columns.

- Word, passage and concordance views now use the same grammatical labels.
  Word study counts each attested reading of a spelling across all matching
  occurrences. Texts without a lemma layer can be studied by spelling.
  Greek dialect tags, Hebrew and Aramaic compounds, Coptic pronouns and
  additional Universal Dependencies features have regression fixtures.
- The model selector lists installed, downloadable and helper-dependent
  variants for the language. Word and passage study also offer eligible
  whole-text analysis without applying it automatically.
- Integrated [2,503 edition-specific Arabic–Latin ranges](ARI06_CITED_READER_RANGES.md)
  and contextual Arabic subject and case ranking. Added the reviewed
  CroALa and Middle English publication recipes. Only verified publications
  enter the reader catalogue.

- **MED-SCHOLARLY-04 (wave 3)** — 27 individually cleared original-language selections (15 Middle English CME, 11 Middle Dutch DBNL, one Latin RBT; 26 public domain, one CC BY 4.0). Independently re-read all 2,646,524 compressed bytes from immutable HF revision `8e45b8afaef6474a904a29775c839bf718222163`, checked the exact publication receipt, staged selections, catalogue and nested manifest, and generated pins; preserve 97 prior rows. Continue other independent-edition searches and mixed-track work. [Edition review](../tool/scholarly_etext_wave3_audit.json).
- **HALL-MIXED** Four additional explicitly licensed modern translations (one Tier A CC BY 4.0, three Tier B including NC/SA). Independently checked both original and translation grants, exact archive/receipt hashes, immutable HF read-back at `c6459f543b665bd194b032e5097f57e5444a57a6`, catalogue/manifest, and prepared reader and source-mark pins. Six unclear or ND/reserved original-rights cases remain held. All 148 missing translation-grant cases remain held after exact colophon review (147 design-only CC BY, one design reserved). See [review](hallberg-mixed-translation-review.md).

- Pages published [`d752009b`](https://github.com/CrispStrobe/CrispFolio/commit/d752009b8b74596c602e4bcfdd31218a8d8f1675)
  with the build time 2026-12-30 13:38:33 UTC. Chromium opened both edition
  menus in Genesis 1:1, displayed the parse of *creavit* in both views and
  showed the root و س ع and verb features of يتسع in al-Munqidh 1.8.
  The live manifest check verified 262 files and a catalogue of 86 models.
  The archived `9c1721fe` worker waited for the open editor and returned to
  the paired Genesis link. Hard reload preserved IndexedDB. Live tests also
  covered the passive jussive in both study views at al-Munqidh 27.23,
  word lookup on desktop and mobile viewports, and saving a reading.

- Both edition titles in a paired reader are tested by clicking their text.
  The word pane puts learning and customization beside the word and groups
  usage, search, study and editing on one line. Passage and translation
  controls share their headings.
- Latin word study now shows the selected parse and grammatical readings
  beside attested forms. Editions without a lemma layer use a separate
  on-demand index of possible forms. Selecting a word does not annotate
  the edition. The full concordance exports the method used.
- Compatible CAMeL readings take priority over Arabic prefix guesses.
  New exports retain person and aspect. Information buttons explain the
  vowel review threshold, alignment overrides and counterpart counts.
- Added a network recovery page for readers still controlled by the
  static-heading build, plus a hard reload and UTC build time in About.
  The browser replay keeps an editing tab open and checks saved data.
- Integrated the [cited range audit](ARI06_CITED_RANGE_CORROBORATION.md)
  across 34 witnesses and the [reciprocal alignment audit](alcorpus-extended-audit.md).
  The reader keeps its existing semantic defaults.
- The [DCGAS readback](dcgas-full-expansion.md#independent-readback-and-reader-activation-2026-12-30)
  verified 308 additional objects, preserving the existing 22 pins. The reader
  now lists 330 editions and reads text inside TEI page and column breaks.
  The Arabic catalogue adds 92 coverage rows at revision
  `c6459f543b665bd194b032e5097f57e5444a57a6`.

- **Early Modern Philosophy & Theology TCP Wave 3, Reformation/Anglican Creeds (+92 Tier A works) and Latin/Arabic/Hebrew Wikisource expansions (+16 Tier B works).** Published 92 Tier A `CC0-1.0` TEI witnesses (8,635,342 words, 56.0 MB TEI) atomically to `cstr/crispfolio-sources` at `2b064abb0c55dd8a24050381d8820dae0f63b276` (run `#52703871691`, independently read back and pinned in `tool/early_modern_tcp_revision.json`, Dart pack smoke 92/92 works, 16,439 passages, 8,575,490 tokens): expanded `early-modern-tcp` from 187 to 271 pure `CC0-1.0` classics (+84: 77 `en` + 7 `la` incl. Bradwardine *De Causa Dei*, Ockham *Disputatio* Latin & English, Julian of Norwich 1670, Walter Hilton *Scala Perfectionis* 1494, Richard Rolle, Nicholas Love *Speculum Vite Cristi* 1494, Thomas More *Dialogue of Comfort*, Galileo *Systema Cosmicum* & *Sidereus Nuncius* with Kepler *Dioptrice*, Hobbes *Problemata Physica*, Selden *Fleta*, Hooker complete 8 books, Tyndale/Frith/Barnes *Whole Workes*, Ridley & Latimer, Lancelot Andrewes *XCVI Sermons*, John Donne *LXXX* & *Fifty Sermons*, *Devotions*, *Biathanatos*, *Pseudo-Martyr*, *Poems*, George Herbert *The Temple* & *Country Parson*, Thomas Traherne *Christian Ethicks*, Joseph Hall *Contemplations* 1–4, Johann Gerhard *Meditations*, Spenser *Faerie Queene*, Hooke *Of Spring*, Boyle, Cudworth, More, Milton, Gibbon *Decline and Fall* Vols. 1–6 & *Vindication*, Hume *History of England* Vols. 1–4, Berkeley *The Analyst*, Boswell *Life of Johnson* 1–2, Samuel Johnson *The Rambler* 1–6 & *Rasselas*, Addison, Robertson, Wesley and William Law), and expanded `creeds-and-councils` from 4 to 12 (+8: *Harmony of the Confessions* 1586, Melanchthon *Augsburg Confession & Apology* 1536, Zwingli *Fidei Ratio* 1548, 1549 *Book of Common Prayer*, 1571 *Thirty-Nine Articles*, First & Second *Books of Homilies* 1547/1571, and 1640 *Constitutions and Canons*). Expanded Wikisource Parquet collections (`CC-BY-SA-4.0`, Tier B; Dart smoke 16/16 works, 94,549 passages, 7,284,486 tokens): `latin-wikisource` 106 → 115 (+9 worldwide-PD editions: Abelard *Theologia scholarium*, Aquinas *Compendium theologiae*, Descartes *Meditationes* Adam & Tannery, Kepler *Somnium*, Pomponazzi *De immortalitate animae*, Oresme *De monetis*, Justinian *Codex* & *Institutiones*, Pope Gregory IX *Decretales*; excluded copyrighted Geyer/CCCM Abelard & St. Bonaventure Scotus editions), `arabic-wikisource` 253 → 259 (+6: al-Šāfiʿī *Kitāb al-Umm*, al-Ḏahabī *Siyar aʿlām al-nubalāʾ*, Ibn Taymiyya *al-Fatāwā l-kubrā*, Ibn Ḥaǧar *Hady al-sārī* & *Taqrīb al-Tahḏīb*, Ṣiddīq Ḥasan Ḫān *al-Rawḍa al-nadiyya*), and `hebrew-wikisource` 58 → 59 (+1: Nathan of Breslov *Likkutei Halakhot*, 36.4 MB, 2.80M tokens).

- The [Pages run for `dd37ee2c`](https://github.com/CrispStrobe/CrispFolio/actions/runs/52717592965)
  passed 726 package and 377 Flutter tests with ten skips. The public
  deployment passed all 259 asset checks and the model catalogue check.
  Chromium confirmed both edition selectors after reload, independent
  passage positions, first-click Lane and offline profile migration.

- **EVD-03** Added separate measures for case endings and visible final marks,
  mark provenance and combined filters for century, genre, author and transcription.
- **MED-digilibLT** Reviewed 375 editions, [published 349 proofread originals](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/f14d37c63e2f708c6c9b3349f694fa6ad03d94a1)
  and retained the exact Italian licence per file. Nineteen were already
  represented and seven were held. The [Textor review](../tool/medieval_textor_queue243_screen.json)
  screened another 243 records and compared 89 directly with digilibLT.
- **MED-SCHOLARLY-01/02** Verified [54 Latin, Middle Dutch and Middle English selections](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/4fa3ce10726e381c222b4ddebb894890ea8136b7)
  and [43 further Latin selections](../tool/scholarly_etext_wave2_audit.json).
  The two imports produced 136,401 and 44,049 passages respectively.
- **OTZ-05/06** Activated 77 [Otzar editions](OTZAR_LICENSED.md), including
  12 Malbim lexical editions with 1,590 direct verse links.
- **OTZ-02/04/08** All eight [Tosefta editions](OTZAR_TOSEFTA.md) passed
  reader conversion across 35 chapters and 1,065 passages. Verified the
  [published revision](../tool/otzar_tosefta_revision.json) independently
  against all eight pins and 582,918 bytes. Be'eri layout groups and
  Zuckermandel print sections retain their own numbering. Vilna derivatives
  with uncertain provenance remain excluded.
- **HALL-01–03 and SCTA-DATA** Compared 1,745 metadata records, measured
  source marks and verified [1,449 Arabic and nine SCTA editions](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/63167d63524d9b3913e9d940604723d6752b368c).
  Five research assets include 76,960 citations, 3,026,573 ancestor observations
  and 132 question titles linked to verified texts.
- **DCGAS-ALL** The [source review](dcgas-full-expansion.md) cleared 216 Greek
  and 92 Arabic editions, identified two split duplicates and held one
  edition with a missing grant.

- **BIB-10 & MED-33 · Septuagint MT ↔ LXX correspondences, combined lemma/quotation/paraphrase search, and Hallberg licence-check validators.**
  Added [`septuagint_correspondence.dart`](../packages/folio_core/lib/src/septuagint_correspondence.dart)
  (`septuagintDivergences`, `septuagintDivergencesForRef`, and `extractSeptuagintCorrespondences`
  supporting Strong's/lemma/surface bidirectional MT ↔ LXX lookup across LXX numbering shifts with
  strict `editorialAligned` / `automaticAligned` / `verseCooccurrence` provenance), tested in
  [`septuagint_correspondence_test.dart`](../packages/folio_core/test/septuagint_correspondence_test.dart).
  Added [`edition_search.dart`](../packages/folio_core/lib/src/edition_search.dart)
  (`searchLemmaConcordance`, `extractParaphraseCandidates` with IDF-weighted content-lemma overlap
  and language stop-lemma filtering, and `searchLemmaQuotationsAndParaphrases`), tested in
  [`edition_search_test.dart`](../packages/folio_core/test/edition_search_test.dart).
  Extended [`tool/licence_check.dart`](../tool/licence_check.dart) with strict metadata validators
  for `tool/hallberg_reader_coverage.jsonl` and `tool/hallberg_scta_reader.json`, and formatted
  `hq_etext.dart` / `hq_etext_test.dart`.

- The [Pages build at `04adf578`](https://github.com/CrispStrobe/CrispFolio/actions/runs/52707595669)
  passed 716 Dart and 376 Flutter tests with ten skips. Checked 259 assets
  and 86 models on the live site. Chromium verified first-click Lane, study
  section order, both Genesis menus, independent session positions and an
  offline profile upgrade from `f7fc18c1`.
- Restored the historical review tool alongside the separate dual-evidence
  experiment. Installed both missing dependencies in the existing Python
  test environment. The isolated suite passed 1,136 checks with 16 skips.

- Checked all 1,071 expanded Arabic pins and nine new SCTA witnesses across
  the generated catalogues. Opened three Arabic samples and all nine
  commentaries with the app importer, totalling 5,417 passages.
- Expanded the Arabic mood check to 21 further verb contexts. The reader
  requires both a preceding preposition and subjunctive evidence before
  replacing a guessed name in this construction.
- The [lexical review tool](ARI06_LEXICAL_HISTORICAL.md) gained six correct
  matches on 54 independent scenarios without losing correct matches or
  adding wrong ones. All four [pooled retrieval](ARI06_POOLED_NULL_RETRIEVAL.md)
  profiles failed qualification. The citation map covers 25 Latin paragraphs
  in 17 intervals. Automatic reader defaults remain unchanged.

- Added Arabic particle and verb mood explanations to the reader and CLI.
  Existing marks and manual choices take priority over automatic readings.
- [Hierarchical witness retrieval](ARI06_HIERARCHICAL_RETRIEVAL.md) preserved
  56 structural decisions and 12,784 anchor observations in streaming replay.
  In qualification, wrong choices fell from eight to two but correct full-work
  matches fell from four to zero. Reader defaults remain unchanged.

- **EVD-03 & BIB-09 · Separate case-ending vs. visible final-mark metrics, catalogue filters, and reader cross-edition concordance shortcut.**
  Added [`measureDiacriticEvidence`](../packages/folio_core/lib/src/mark_evidence.dart) (separating
  grammatical Arabic case endings from visible lexical final marks such as final sukūn or invariant
  particle vowels), [`markOriginOf`](../packages/folio_core/lib/src/mark_evidence.dart)
  (`editorial`/`generated`/`reviewed`), and [`CatalogueEvidenceFilter`](../packages/folio_core/lib/src/mark_evidence.dart)
  (century, genre, author, transcription provenance, language), tested in
  [`mark_evidence_test.dart`](../packages/folio_core/test/mark_evidence_test.dart).
  Added a one-tap **Cross-edition concordance** shortcut from word concordances
  ([`concordance.dart`](../app/lib/parts/details/concordance.dart)) to
  [`LibraryConcordancePage`](../app/lib/pages/bilingual_concordance_page.dart) with prefilled
  lexical query, automatic target-language selection, German/French translations, and widget tests
  in [`bilingual_concordance_shortcut_test.dart`](../app/test/bilingual_concordance_shortcut_test.dart).

- Checked the [119 early modern and conciliar editions](../tool/early_modern_tcp_wave2_release.json)
  against the release registry and read them back from revision
  `a06b41115199ae97a6176890d811d475a18bc0e2`. All 63,535,186 bytes
  matched the recorded file lengths and SHA-256 digests.

- The [Pages deployment](https://github.com/CrispStrobe/CrispFolio/actions/runs/52699478655)
  at `f7fc18c1` passed 693 package tests and 364 Flutter tests with six
  skips. Checked 249 web assets and the 86-model catalogue. Chromium
  reopened both Genesis selectors after reload, restored separate passage
  positions, displayed Lane on first click and kept review settings and
  three synthetic editions through a cold offline restart.
- **ARI-06** Full-window support raised correct matches from 136 to 156
  of 183 in the Greek evaluation. Some missing and cross-work cases
  regressed. The split experiment introduced two incorrect links across
  omissions. Both experiments remain outside reader defaults.

- **ARI-06** Added [overlapping-window and group-balanced pair-centred
  comparability diagnostics](ALIGNMENT_BENCHMARKS.md). Development
  genuine work accepts improved 5→7/8 with two wrong accepts unchanged;
  the frozen fresh panel remained 3/4 genuine and increased false
  accepts 3→4/12. All 70 structural replay decisions unchanged. Failed
  qualification; no reader promotion. Source/receipt pins and exact
  Dart/Python parity on 120 matrices. Also corrected the stale DCGAS
  catalogue test to include the seven verified supplement readers.

- **REL-04** The [on-disk upgrade test](../app/tool/reader_profile_test.dart)
  created a named learner on `1f317a12` and reopened the same files on
  `0d74f6e5` with HTTP disabled by the test binding. All 3,945 passages
  matched across three Hebrew grammars, Kaufmann Berakhot and ReF F004.
  Syntax practice and the eight-word review limit survived the upgrade.

- **Early Modern Philosophy TCP Wave 2, Creeds & Denzinger 1911 (119 Tier A works) and Hebrew/Greek/Arabic Wikisource expansions (+36 Tier B works).** Published 119 Tier A TEI witnesses (9,403,483 words, 63.5 MB TEI) atomically to `cstr/crispfolio-sources` at `a06b41115199ae97a6176890d811d475a18bc0e2` (run `#52698019049`, independently read back and pinned in `tool/early_modern_tcp_revision.json`, Dart pack smoke 119/119 works, 18,158 passages, 9,404,116 tokens): expanded `early-modern-tcp` from 72 to 187 pure `CC0-1.0` classics (+115 incl. first-edition TEI upgrades for Hobbes *Leviathan* 1651, Adam Smith *Theory of Moral Sentiments* 1759 & *Wealth of Nations* 1776, Wollstonecraft 1792, plus Hooke, Harvey, Boyle, Ray, Wilkins, Sprat, Grew, Digby, Charleton, Browne, Bacon *De Augmentis*, Locke–Stillingfleet–Burnet debate, Bentley, Glanvill, More, Norris, Cavendish, Herbert *De Causis Errorum* Latin, Chillingworth, Hales, Jeremy Taylor, Barrow, Tillotson, Sanderson, Selden, Erasmus, Grotius, Pufendorf, Milton, Burke, Kames, Samuel Johnson CT, Price, Priestley, Paine, *The Federalist* 1788, Bentham and Pope), and added Tier A `creeds-and-councils` (4 works: worldwide-PD 1911 Denzinger–Bannwart *Enchiridion Symbolorum* from Internet Archive `enchiridionsymbo00denz` excluding post-1963 DS copyright, Council of Trent *Roman Catechism* 1687, Paolo Sarpi *Historie of the Councel of Trent* 1629, and Synod of Dort *Collegiat Suffrage* 1629). Expanded Wikisource Parquet collections (`CC-BY-SA-4.0`, Tier B; Dart smoke 36/36 works, 219,310 passages, 8,400,875 tokens): `hebrew-wikisource` 52 → 58 (+6: *Torah Or*, *Noam Elimelech*, *Likkutei Etzot*, *Responsa Radvaz*, *Yefeh Toar*, vocalized *Zohar Chadash*), `greek-wikisource` 47 → 62 (+15: 8 Modern Greek `el` incl. Venizelos *Thucydides*, Pallis *Iliad*, *Erotokritos*, *Chronicle of the Morea*, Machairas, 3 Penelope Delta novels; plus 7 Patristic/Byzantine `grc` in clean polytonic Unicode: Skylitzes, Psellos, Symeon the New Theologian, St. Isaac the Syrian *Ascetica*, Maximus *Quaestiones ad Thalassium*, Cosmas Indicopleustes, Theodoret *Psalms*), and `arabic-wikisource` 238 → 253 (+15: al-Ġazālī *al-Wasīṭ*, Ibn ʿAbd al-Barr *al-Tamhīd*, al-Ḥumaydī, ʿAbd al-Razzāq al-Ṣanʿānī *al-Muṣannaf*, Ibn Taymiyya, al-Ḫaṭṭābī *Maʿālim al-Sunan*, Ibn al-Qayyim *Badāʾiʿ* & *al-Ṣawāʿiq*, al-Hayṯamī *Maǧmaʿ al-zawāʾid*, Isḥāq ibn Rāhawayh *al-Musnad*, Ibn Kaṯīr *Qiṣaṣ al-anbiyāʾ*, al-Zabīdī).
- Added 41 more verified Textor witnesses. The Bible edition browser now
  identifies canon, book order and Psalm numbering traditions (BIB-07).
  Word links distinguish reviewed, editorial and automatic evidence. Readers
  can follow a rendering to its occurrences and edit multiword links in
  either direction (PAR-02).
- Added local ALCorpus monitoring for changes to editions, file digests and
  rights (ALC-15). The Quran witness browser includes calendar conversion,
  uncertain-date and preservation filters, a timeline and regional counts.

- **BIB-07, ALC-15, and main CI fixes.**
  Added [`BibleCanon`](../packages/folio_core/lib/src/bible_canon.dart), `BibleSection`,
  `PsalmNumberingTradition`, `canonBookOrder`, `classifyBibleBooks`, and `classifyBiblePack`
  covering Tanakh, Protestant, Catholic, Eastern Orthodox/Septuagint, and Syriac Peshitta canons
  with Psalm 9+10 merge and Psalm 151 detection, wired into [`bible_editions.dart`](../app/lib/data/bible_editions.dart)
  and tested in [`bible_canon_test.dart`](../packages/folio_core/test/bible_canon_test.dart).
  Shipped deterministic local catalogue/archive release and rights-drift monitoring in
  [`alcorpus_release_monitor.py`](../tool/alcorpus_release_monitor.py) and
  [`test_alcorpus_release_monitor.py`](../tool/test_alcorpus_release_monitor.py) (additions,
  deletions, SHA-256/URL/metadata rename tracking, field diffs, and Tier A/B/excluded licence drift
  without auto-publishing). Also repaired `dart analyze --fatal-infos` lints and formatting diffs on `main`.
- Added bidirectional Bible navigation for [30 Radak and Rashi editions](OTZAR_BIBLE_LINKS.md)
  and activated [34 historical Otzar witnesses](OTZAR_HISTORICAL.md). Checked
  all 34 catalogue identifiers, paths and digests against the registry and
  independently verified 49,517,887 bytes at the published revision.
- Arabic sentence study now displays ranked vocalizations alongside the original
  words and explains supported preposition and pronoun combinations.
- The [partial boundary evaluation](ALIGNMENT_BENCHMARKS.md) improved matches
  for *Plants* II.6–7 on the development set. The held-out panel gained no new
  boundary links, so the reader retains its existing alignment defaults.

- Added a direct path from edition menus to independent panes, links with
  two references, and session controls to save, reopen and update each pair.
  The study pane can restore one hidden tool, retain its place and announce
  the new position of a reordered section.
- Registered the 21 [Radak witnesses](OTZAR_RADAK.md), 60 additional Textor
  readings and seven DCGAS editions. Fixed the importer for the shorter
  Aristotle and Galen source paths. Checked the seven files against their
  SHA-256 digests and opened all 1,615 Greek and Arabic passages through
  the catalogue importer and pack reader.
- Added per-file licence checks for original digilibLT TEI. The reader
  keeps Italian noncommercial, share-alike editions out of store builds.
- **Scholarly tools and navigation.** Added identity strips and cross-script
  lookup for 18 reviewed authors and 29 works, a four-tradition quotation
  benchmark and review badges, and provenance for 15 historical dictionaries.
  Added portable attributed links, narrow-screen navigation checks and
  regression tests for network requests in offline-only mode.
- **[Alignment evaluations](ALIGNMENT_BENCHMARKS.md).** Added the word-span
  evaluation tools, historical stress panels, a bounded-memory Dart CSLS
  implementation and XLM-R metadata fixes. Length-aware voting improved
  agreement from 36 to 44 of 46 references on the held-out Avicenna panel.
  The new boundary rule recovered both parts of the known *Liber de causis*
  split but abstained on fresh qualification data. Reader defaults stayed
  unchanged.

- **[ARI-06 distributed fine-window rescue](ALIGNMENT_BENCHMARKS.md#distributed-fine-window-rescue-and-catalogue-relative-retrieval-dec-30).** 432 new local E5 windows, fresh Arabic–Latin identity 3/5 versus 2/5 genuine accepted, unchanged 1/20 false; old replay 4/4 versus 2/4 with zero false. Catalogue ranking still fails missing-candidate controls. No production changes. Resolve #277 CI failures: preserve the concurrent exact-digest receipt licence fix, install the pinned benchmark NumPy dependency only inside the existing tool test step, format two inherited collection files.

- Greek and English alignment diagnostics improved some full-window matches but increased false matches on disjoint texts. The excerpt veto rejected two of four genuine same-work Arabic and Latin pairs. Both evaluations remain experimental. See [benchmark results](ALIGNMENT_BENCHMARKS.md).

- **[ARI-06 excerpt comparability veto](ALIGNMENT_BENCHMARKS.md#whole-excerpt-comparability-veto-dec-30).** Development keeps 342 correct links and removes 24 false links; independent Suetonius structural qualification retains 119 baseline correct and gains eight via split extension (127/129, one wrong). Fresh Arabic–Latin identity controls accept 2/4 genuine and 0/12 different-work pairs: overall qualification fails. Bounded-memory Dart veto and real matrix parity; no defaults changed.

## 2026-12-29

- **[Pages update 1f317a12](https://github.com/CrispStrobe/CrispFolio/actions/runs/52606290520).**
  Published the expanded source indexes, Latin biblical names, alignment exchange,
  dictionary provenance and exact author aliases. Verified 249 asset digests and
  86 catalogue models. The runner passed 657 Dart and 349 Flutter tests with six
  optional fixture or model tests skipped. Browser checks opened both edition
  menus at Genesis 1.1 and Lane on the first click, restored study preferences
  after restart and recovered from interrupted downloads and updates.
  The [earlier update](https://github.com/CrispStrobe/CrispFolio/actions/runs/52601975684)
  and this one both passed offline upgrades from their immediate predecessors.
- Pages refresh now compares the live artifact marker with the exact branch
  revision. A queued job no longer counts as a successful deployment. The
  publication test covers an older build arriving after a reading-only update.

- **EVD-02 · Alignment-exchange UI, Shelf conflict/reinstall persistence, and main CI fixes.**
  Added [`AlignmentExchangeDocument.toLinkChanges`](../packages/folio_core/lib/src/alignment_exchange.dart)
  for stale-safe `withLinks` updates, wired [`Shelf.exportAlignmentExchange`](../app/lib/data/shelf.dart)
  and `Shelf.importAlignmentExchange` (preserving reader edits on conflict and restoring them cleanly
  across edition reinstalls), and exposed JSON alignment export/import controls with a conflict-policy
  toggle in [`ExportPage`](../app/lib/pages/export_page.dart) (with German/French translations).
  Verified end-to-end export, reinstall recovery, and conflict-policy switching in
  [`alignment_exchange_ui_test.dart`](../app/test/alignment_exchange_ui_test.dart) and
  [`alignment_exchange_test.dart`](../packages/folio_core/test/alignment_exchange_test.dart).
  Also fixed the `curly_braces_in_flow_control_structures` lint in [`sessions_page.dart`](../app/lib/pages/sessions_page.dart)
  and Dart formatting in `view_bar.dart` and `german_messages.dart`.

- **Early Modern Philosophy & Natural Philosophy (`early-modern-tcp`, 72 Tier A works) and Persian, Latin & Arabic Wikisource expansions (+47 Tier B works).**
  Published 72 individually `CC0-1.0`-verified EEBO/ECCO-TCP classics (70 English + 2 Latin: Newton’s 1687 *Principia* and Herbert of Cherbury’s 1633 *De Veritate*; 5,581,298 words, 36,854,979 TEI bytes; Dart smoke 72/72 works, 9,671 passages, 5,580,932 tokens) to `cstr/crispfolio-sources` at immutable commit `5b47dcd1b1deb92f644a53892b78012b34d8dacd` via [early-modern-tcp-publish.yml #52600380533](https://github.com/CrispStrobe/CrispFolio/actions/runs/52600380533), independently pinned in [`tool/early_modern_tcp_revision.json`](../tool/early_modern_tcp_revision.json), and registered as store-eligible Tier A collection `early-modern-tcp` (Bacon, Locke, Berkeley, Hume, Hobbes, Cudworth, More, Whichcote, John Smith, Culverwel, Anne Conway, Mary Astell, Margaret Cavendish, Descartes, Malebranche, Boyle, Newton, Herbert of Cherbury, Pufendorf, Cumberland, Harrington, Filmer, Sidney, Browne, Burton, Shaftesbury, Toland, Kames, Ferguson, Burke, Paley). Expanded Wikimedia Wikisource Parquet indexes (CC BY-SA 4.0, Tier B) without altering any existing digests: `persian-wikisource` 3 → 13 works (+3.6 MB: ʿAṭṭār’s *Tadhkirat al-Awliyāʾ*, Naṣrullāh Munshī’s *Kalīla wa Dimna*, *Tafsīr-i Qurʾān-i Pāk*, Narshakhī’s *Tārīkh-i Bukhārā*, Kātib Çelebi, Astarābādī, al-Aḥsāʾī’s *Ḥayāt al-Nafs*, Bībī Khānum, al-Bayḍāwī, Nasafī’s *Insān-i Kāmil*), `latin-wikisource` 95 → 106 works (+6.9 MB: Descartes’ *Principia philosophiae*, Abelard’s *Ethica*, Grosseteste & Valla’s *De libero arbitrio*, Dante’s *De monarchia*, Erasmus’ *Moriae encomium*, Melanchthon’s *Confessio Augustana*, Luther’s *Catechismus minor*, Castellio’s 1551 27-book Latin NT, Bridget’s *Revelationes*, Polydore Vergil’s *Anglica Historia*), and `arabic-wikisource` 212 → 238 works (+43 MB: Ibn Sīnā’s *al-Naǧāt*, al-Ġazālī’s *al-Iqtiṣād*, Ibn Ḥazm’s *al-Faṣl*, al-Bāqillānī’s *al-Intiṣār*, Ibn Taymiyya’s *Darʾ taʿāruḍ*, *al-Ǧawāb al-ṣaḥīḥ*, *Bayān talbīs*, *al-Ṣafadiyya*, Ibn Abī l-ʿIzz’s *Šarḥ al-Ṭaḥāwiyya*, Ibn al-Qayyim’s *Madāriǧ al-sālikīn*, *Šifāʾ al-ʿalīl*, *Ṭarīq al-hiǧratayn*, *Iʿlām al-muwaqqiʿīn*, al-Šawkānī’s *Iršād al-fuḥūl*, Ibn al-Ǧazarī’s *al-Našr*, al-Yaʿqūbī’s *Tārīḫ*, and 10 more classical *kalām*/*tawḥīd* treatises). Verified with `test_early_modern_tcp.py`, `verify_catalog.py`, `dart analyze`, `collections_test.dart`, `hebrew_wikisource_test.dart`, `words_test.dart`, `licence_check.dart`, and 47/47 Wikisource Dart smoke (104,379 passages, 5,919,343 tokens).

- Added searchable reading workspaces to Sessions. Reopening a saved layout keeps
  it separate from the last active session. Edition selectors support keyboard
  traversal, touch scrolling and enlarged text.
- Browse keeps available sources and authors visible when a deferred index fails.
  Retry loads only the missing lists. The offline reader now includes Arabic
  typing suggestions, the metre font and query-aware scan and OCR loaders.
- Integrated the Arabic sentence view and reuse of the last requested passage
  analysis, along with historical alignment stress tests and snapshot checks.

- **ARI-07, COR-01 & main CI health · TEI P5 validation, verified-only TMX, correction review, and HF readback.**
  Fixed TEI P5 schema edge cases in [`tei.dart`](../packages/folio_tools/lib/src/export/tei.dart)
  (declaring all edition languages in `<langUsage>`, omitting empty `<standOff>`, and emitting
  `<gap reason="omitted"/>` rather than empty `<body>`), added [`validateTeiExport`](../packages/folio_tools/lib/src/export/tei_validate.dart),
  strengthened TMX verified-only guards in [`export.dart`](../packages/folio_tools/lib/src/export.dart)
  (`estimatedAlignments`, `excludeEstimated`, and row-level estimated-alignment filtering), and added
  [`reviewCorrections`](../packages/folio_tools/lib/src/corrections.dart) / `summarizeCorrections`
  for automated `misreadLayer` and editorial `proofread-revision` audits. Wired live Hugging Face
  HTTP/SHA-256 readback (`--verify-hf`, `--hf-sample`, `--hf-timeout`) into
  [`check_inventory_drift.py`](../tool/check_inventory_drift.py) with offline mock-fetcher tests in
  [`test_inventory_drift.py`](../tool/test_inventory_drift.py). Also repaired `dart analyze --fatal-infos`
  issues and formatting diffs on `main`.

- **Reformed & Puritan Library Wave 4 (Tier A, +46 works -> 350 Tier A / 357 total).**
  Published 46 final individually `CC0-1.0`-verified EEBO/Evans-TCP classics (45 English + Robert Baron's Latin *Metaphysica Generalis*) to `cstr/crispfolio-sources` at immutable commit `2d5a8c19930caaaa9268c130a98b60339abf7fb9` via [reformed-library-wave4-publish.yml #52547865526](https://github.com/CrispStrobe/CrispFolio/actions/runs/52547865526) (7,607,431 words, 47,412,278 TEI bytes; Dart pack smoke 46/46 works, 12,818 passages, 7,624,159 tokens), bringing the combined Reformed & Puritan Library to 357 works (350 Tier A + 7 Tier B) and 62,107,001 words. Independently pinned SHA-256 digests in [`tool/reformed_library_revision.json`](../tool/reformed_library_revision.json), regenerated `reformed_library_a.g.dart`, and verified with `test_reformed_library.py`, `verify_catalog.py`, `collections_test.dart`, `words_test.dart`, and `licence_check.dart`.

- **REL-03 · [CrispFolio v0.3.0](https://github.com/CrispStrobe/CrispFolio/releases/tag/v0.3.0).**
  Published 12 downloads from tag `59e0f4cf` and [SHA256SUMS.txt](https://github.com/CrispStrobe/CrispFolio/releases/download/v0.3.0/SHA256SUMS.txt).
  Downloaded each archive independently, verified its contents and compared all digests with GitHub.
  The [tag workflow](https://github.com/CrispStrobe/CrispFolio/actions/runs/52555801347) completed web, Android, Linux and Windows before the Apple job exhausted its runner retries.
  An [Intel Mac](https://github.com/CrispStrobe/CrispFolio/actions/runs/52575857303) built both universal macOS editions, the unsigned iOS package and the Intel CLI.
  An [Apple Silicon Mac](https://github.com/CrispStrobe/CrispFolio/actions/runs/52582794193) built the native ARM64 CLI. Both reported the tagged version.
  Future releases can build the universal apps independently of the ARM64 CLI. Android uses a development key and the macOS downloads lack notarization.
- **[Pages update 866fc46e](https://github.com/CrispStrobe/CrispFolio/actions/runs/52577632757).** Published the Castellano edition and checked the Vulgate and Luther selectors, dictionary lookup, persistence and offline upgrade. Passed 639 Dart tests and 339 Flutter tests with six skipped Dart tests. Verified all 247 web assets and the 86-model catalogue.

- **[Pages update ab2e9cfc](https://github.com/CrispStrobe/CrispFolio/actions/runs/52568329947).** Added screen reader labels to Arabic word and passage predictions and published the Latin analysis changes. The expanded checks passed 639 Dart tests and 339 Flutter tests, with six skipped Dart tests. Both Genesis menus, Lane, interrupted downloads and an offline upgrade from v0.3.0 passed in Chromium. Verified the deployed catalogue and 247 assets.
- **Linux release verification.** Checked the two published archive digests on a clean CPU VM. The desktop process launched under Xvfb. The CLI ran the Hebrew model with the bundled helper and returned both Latin and German readings for Genesis 1:1.

- **[v0.3.0 Pages deployment](https://github.com/CrispStrobe/CrispFolio/actions/runs/52555801347/job/162609781935).** The release checks passed 602 Dart tests and 319 Flutter tests, with six skipped Dart tests. Chromium installed both editions from the [Genesis link](https://crispstrobe.github.io/CrispFolio/#/read/vulgata,luther/GEN.1.1), opened each heading menu and restored the comparison after reload. The upgrade from d6f82819 retained the saved study layout and reopened the Arabic reading offline. Verified all 247 web assets and the 86-model catalogue for 59e0f4cf.
- **Latin after v0.3.0.** Checked [ambiguous verbs](LATIN_WORDS.md#clause-markers-and-ambiguous-verbs) across PROIEL, Index Thomisticus and Perseus, including *procurare vis* and *Legesne?*. Expanded impersonal verb and name lookup, corrected *stercora* and linked *mistum* to *misceo*. Recognized joined ordinals in both orders and kept competing readings for *hæres*, *reperit* and *zelatus*. [Vulgate coverage](LATIN_WORDS.md#measuring-coverage) reached 604,100 of 612,221 tokens.

- **Arabic in the browser.** Enabled three Arabic CrispNLP models for in-browser syntax and word analysis. Marked possible dictionary lemmas from CAMeL Morph and deferred fallback fonts while keeping offline access.
- **Parallel editions.** Both edition menus stay visible in columns, lines and word-by-word reading. Shared comparisons offer a combined download for compatible editions. Swapping the base preserves the passage and reading layout.
- **Release packaging.** Added per-platform publication, archive validation and a final checksum check before promotion. Matched the Linux CrispNLP helper and browser runtime to the pointed Hebrew release.
- Separated *velle* from *volāre* and checked [four verb homographs on 91 Perseus tokens](LATIN_WORDS.md#checking-homographs-in-perseus), including the alternatives retained after syntax ranking.

- **PARITY-08 & PARITY-06 · Offline-only network audit, portable attributed links, and PR #261 integration.**
  Audited all outbound network paths in `app/lib/` and closed remaining `offlineOnly` bypasses across
  [`CompactDictionaries`](../app/lib/data/compact_dictionaries.dart), remote `TranslationService`
  in [`shelf.dart`](../app/lib/data/shelf.dart) (`machinesFor`/`translateInto`),
  [`FolioScanView`](../app/lib/parts/folio_scan.dart), [`MedievalSourcesPage`](../app/lib/pages/medieval_sources_page.dart),
  [`DafPage`](../app/lib/pages/daf_page.dart)/`dafWord`, [`ProofreadPage`](../app/lib/pages/proofread_page.dart)/`ScanProofView`,
  [`ContributePage`](../app/lib/pages/contribute_page.dart), and [`BatchOcrPage`](../app/lib/pages/batch_ocr_page.dart);
  added [`EditionCitation.portableLink`](../packages/folio_core/lib/src/edition_citation.dart),
  `attributedLink`, and `parsePortableLink`; and verified zero-HTTP-request offline compliance and
  zoomed narrow-phone link navigation in [`offline_privacy_and_navigation_test.dart`](../app/test/offline_privacy_and_navigation_test.dart)
  and [`reading_parity_test.dart`](../packages/folio_core/test/reading_parity_test.dart). Also
  compacted `docs/benchmarks/xenophon-gap-path.json` (564 KB → 372 KB) to pass `licence_check.dart`'s
  512 KB guard.

- **[ARI-06 contrastive member-window support](ALIGNMENT_BENCHMARKS.md#absolute-and-contrastive-member-window-support-dec-29).** Preserved the rich exact gap solver and added block-size-aware raw cosine and outside-competitor evidence. 351 Caesar development and 307 Tacitus qualification windows verified; six expanded development policies qualify, frozen qualification 103/103 correct, no absent-unit links or disjoint false edges, versus prior 94/94. One empty overlap still disqualifies; no new default or publisher.

- **[Pages release d6f82819](https://github.com/CrispStrobe/CrispFolio/actions/runs/52538416006).**
  Passed 601 Dart tests and 309 Flutter tests with six skips. Chromium opened
  Lane at the headword on the first click and restored the saved section
  order after reloading. The upgrade from a5581b06 recovered an interrupted
  download, rejected stale HTML and reopened the Arabic text offline after
  restarting Chromium. Word details opened in 75 ms on desktop and 88 ms
  in mobile emulation in one run per viewport.
- **[Latin dictionaries and Vulgate analysis](LATIN_WORDS.md#checking-dictionary-articles).**
  Checked four dictionaries and the nine German lookup misses against
  Georges. Added article links and multilingual hints, tested homographs
  and adjective agreement, and checked all 30 Clementine uses of *Setim*.
  Expanded names, measures, intensive pronouns, degrees and spelling variants.
  Reviewed 30 frequent outstanding forms, including *superhumeralis*,
  *rugiet* and *pertransit*. Added optional [sentence glosses](LATIN_WORDS.md#sentence-glosses)
  from the installed WORDS pack and measured first-reading coverage.
- **Study sources and offline controls.** Added reviewed and candidate
  quotation labels, historical dictionary metadata, topic links and a saved
  offline-only preference. The latter blocks remote downloads and lookups.

- **[ARI-06 forced-unit omission margins](ALIGNMENT_BENCHMARKS.md#forced-unit-omission-margins-on-independent-works-dec-29).** Exact prefix/suffix omission counterfactuals share block scoring with the consolidated path solver. New Plutarch development and Lysias qualification panels (775 untruncated real E5 windows) include 33 scenarios each. Frozen margin .01 avoids all false links on qualification (64/64), but recall 15.8% and 15/27 empty overlapping scenarios fail coverage. No reader defaults changed.

- **[ARI-06 gap-aware ordered blocks](ALIGNMENT_BENCHMARKS.md#xenophon-gap-aware-ordered-blocks-dec-29).** Exact bounded DP supports skips and 1:1, 1:2, 2:1, 2:2 links; tested against exhaustive paths and three disjoint Xenophon panels. Frozen development policy yields 62/65 correct qualification edges versus 51/54 reciprocal, but two absent-unit errors fail omission safety. No reader defaults changed.

- **[ARI-06 gap-aware Xenophon paths](ALIGNMENT_BENCHMARKS.md#monotone-gap-aware-section-paths-on-held-out-xenophon-dec-29).**
  Reused 47 examined development sections, encoded 575 real E5 inputs
  on 39 new sections (chapters 4 and 7). Explicit gaps, 1:1/1:2/2:1
  moves, exact optimal-path intersection and forbidden-move score loss
  via diagonal cuts. Local zero-floor intact merged recovery 31/39
  correct, zero false edges, versus reciprocal 18/39. Omission false
  links remain; none of 1,344 development policies met all safety and
  coverage limits. Exact previous and new aggregate receipts reproduce;
  no reader default or publication change.

- **PARITY-02 · Reading-plan continuity, large-type layout, and cancellation safety.**
  Hardened [`ReadingPlanDialog`](../app/lib/pages/reading_plan_dialog.dart) with `AlertDialog(scrollable: true)`,
  expanded duration picker, and `PopScope(canPop: !_loading)` mid-save cancellation protection,
  and verified narrow-phone large-type (1.8×, EN/DE) ↔ desktop export/import round trips,
  interrupted saves, corrupt JSON recovery, replacement-edition SHA-256 rejection, and cancellation
  safety in [`reading_plan_test.dart`](../app/test/reading_plan_test.dart).

- **[Reformed & Puritan Library Wave 3](REFORMED_SOURCES.md#wave-3-tier-a-expansion-reformed-library-a-120-works---304-tier-a-total).** Added 120 individually CC0-verified EEBO-TCP and Evans-TCP commentaries and classics (Matthew Poole *Annotations* Vols. 1–2, John Trapp 5 vols., Thomas Manton *190 Sermons on Psalm 119* and Vols. 2 & 4, Robert Leighton *1 Peter* Vols. 1–2, John Owen 8 more, Richard Baxter 8 more, John Calvin 1561 Norton *Institution*, John Foxe *Actes and Monuments* 1583, William Perkins 6 more, Anthony Burgess 5, Jonathan Edwards 4 more, Philip Doddridge *Rise and Progress*, Thomas Halyburton *Memoirs*, Henry Scougal, John Brown of Wamphray, Patrick Gillespie, and more). Published and independently SHA-256 readback-verified all 120 Tier A TEI witnesses (134,946,277 bytes, 21,030,579 words) at HF revision `08f88beae6f8849b2289a966dd4a6acaf74f10c4` ([run #52516121084](https://github.com/CrispStrobe/CrispFolio/actions/runs/52516121084)); Dart smoke passed 120/120 packs (43,689 passages, 21,081,613 tokens), bringing the combined Reformed library to 311 works (304 Tier A + 7 Tier B, 54.5M words).
- **[Latin vowel preview](LATIN_WORDS.md#checking-the-preview).** Added 628 D’Ooge vocabulary prefixes, separated genitive endings from stems and measured precision and recall on independent verse and prose samples.

- **Manuscript citations and reception.** Linked apparatus citations to regions of IIIF scans, added 14 reviewed work relationships to the reception panel, and exposed quotations, shelfmarks and reception through the command line and MCP.

- **[ARI-06 completed Cicero local windows](ALIGNMENT_BENCHMARKS.md#completed-cicero-late-interaction-retrieval-dec-29).** Completed all 18 real E5 batches, with exact prior baseline and mean-pooling metric reproduction; local-window retrieval 67/104 forward and 88/104 reverse, no truncation, with slight reciprocal coverage loss. No default changes.

- **[ARI-06 single-pass evidence](ALIGNMENT_BENCHMARKS.md#exact-single-pass-global-evidence-dec-29).** Exact one-pass whole-bead and reciprocal-anchor scoring reproduced all four previous region metrics. 16,168 comparisons versus 24,409 for the previous whole-bead check alone; added linear auxiliary storage and explicit fail-closed comparison budget.

- **PARITY-01 & PARITY-04 · Provider permission grants, compliance reporting, and cached/offline passage requests.**
  Implemented edition-specific reviewed [`ProviderGrant`](../packages/folio_core/lib/src/passage_provider.dart),
  `ProviderPermissionRegistry` (expiry, immediate revocation, and soon-expiring compliance reports),
  fail-closed `AuthorizedPassageProvider`, strict response validation (`validatePassageResponse`),
  and TTL/grant-expiry-bounded `CachedPassageProvider` enforcing offline-only mode and immediate
  invalidation on revocation; extended `folio usage` with optional `--provider` fail-closed grant
  screening and surfaced provider-access requirements in [`offers.dart`](../app/lib/parts/offers.dart)
  (EN/DE/FR); verified missing/unreviewed/expired/revoked permissions, incomplete responses,
  cross-chapter gaps, offline policy, expired caches, and server-side-credential HTTP fixture tests
  in [`reading_parity_test.dart`](../packages/folio_core/test/reading_parity_test.dart) and
  [`passage_provider_http_test.dart`](../packages/folio_tools/test/passage_provider_http_test.dart).

- **[Latin long vowels](LATIN_WORDS.md#vowel-length).** Added a shared-macron sentence preview and per-analysis spellings, keeping the original text and prediction offsets intact. Measured agreement and recall in verse and prose.

- **[ARI-06 global reciprocal anchors](ALIGNMENT_BENCHMARKS.md#global-alternatives-and-reciprocal-anchors-dec-29).** Replayed four prior Balex vector caches; recovered supported fragments in otherwise rejected beads, reducing 12 wrongly linked omitted tokens to zero with comparable or higher recall. Added a unit-tested local-window scorer with restartable cache prototype; real Cicero re-encoding remains blocked by memory. No production default changes.

- **[ARI-06 Greek prose and unequal boundaries](ALIGNMENT_BENCHMARKS.md#independent-greek-prose-and-unequal-section-boundaries-dec-29).**
  Verified 1,469 paired Xenophon Anabasis editorial addresses and 205
  book-one reading pairs (Marchant/Brownson; CC BY-SA 4.0). Scored a
  predeclared resource-bounded panel of 47 sections, 682 actual E5
  vectors. Local windows eliminate seven whole-input truncations and
  improve equal intact reciprocal CSLS from 28/31 to 30/32 correct/accepted;
  merged intact remains 16/17 with either. Reciprocal top-two recovers
  28 or 26 of 47 merged reference edges but adds false proposals.
  Guarded vector-cache resume, gap/partial-unit diagnostics and source
  audit; no default, upload, or reader asset change.

- **SCH-04 · Four-level scholarly identity, script/title variants, and short-name guards.**
  Implemented deterministic four-level IDs (`author:` → `work:` → `translation:` → `edition:`) in
  [`scholarly_identity.dart`](../packages/folio_core/lib/src/scholarly_identity.dart) with 18
  reviewed cross-tradition authors and 29 works across Arabic, Judaeo-Arabic, Hebrew, Greek, Latin,
  Sanskrit, Persian, German, and French; added `ambiguousShortAuthorNames` guards and automated
  `authors.dart` alias auditing against bare shared short names; added `folio identity` CLI/MCP
  command; and integrated canonical IDs, script/title variant strips, and cross-script title search
  into [`AuthorPage`](../app/lib/pages/authors_page.dart) and `WorkPage` (with DE/FR localization).

- **[Latin sentence roles](LATIN_WORDS.md#reading-uncertain-dependencies).** Measured tentative roles against three treebanks, kept numbered references together in sentence study and expanded proper names, ordinal variants, pronouns and irregular plurals.

- **Study navigation.** Added a menu for the visible word, passage or
  reading aids sections in the reader’s saved order. Choosing a section
  opens and focuses it without changing its saved collapse setting. Added
  keyboard, narrow pane and reload checks.
- **Arabic dictionary evidence.** Split possible dictionary matches into a
  separate section, collapsed by default. A guessed root can suggest a
  Lisān article. Direct matches, including Lane, remain in Dictionary
  articles. Suggested roots and their concordance links stay together.

- **[Latin vocabulary and dictionary updates](LATIN_WORDS.md#medieval-latin).** Expanded lower-frequency nouns, ordinal numbers, pronominal adjectives and irregular verbs. Verified 16 Whitaker headwords against the pinned source and compared PROIEL and Index Thomisticus results.

- **Manuscript research.** Added a multi-witness selector and IIIF canvas badges in the apparatus, a quotation candidate detector with span evaluation and a shelfmark reconciliation library that retains conflicts.

- **[Latin sentence ranking](LATIN_WORDS.md#contextual-ranking-in-sentence-study).** Added syntax and agreement ranking with alternative readings, edition tags and tokenization safeguards.
- **[Alignment baselines](ALIGNMENT_BENCHMARKS.md).** Across 320 Latin prose pairs, first choices matched 127/146 forward and 129/146 reverse. The earlier threshold accepted 80/82 correct on new forward test queries. In omission tests the closed-set choice accepted all 24 missing targets on both panels, prompting a separate validation of abstention.

- **[ARI-06 untouched omission validation](ALIGNMENT_BENCHMARKS.md#frozen-omission-risk-objective-untouched-pud-documents).**
  Frozen development-only selection with explicit missing-target risk cap;
  100 new PUD documents disjoint from both earlier samples. 480 verified
  E5 vectors, no truncation. Recovered 476/480 available directional
  references with zero of 120 absent accepted; fixed reciprocal CSLS
  achieved 478/480 and zero absent, while the old coverage gate falsely
  accepted 54. Modern translation IDs, not independent word gold; no
  reader default or publication change.

- **[ARI-06 cached E5 spans](ALIGNMENT_BENCHMARKS.md#reader-span-evaluation-with-cached-e5-vectors-dec-29).** Completed all four intact/omission region trials, without retaining the model while matching. Held-out omission region F1 rose from 63.8% to 72.4%; supported-only links are highly precise but low recall, and development omissions still expose false links.

- **[ARI-06 Cicero window pooling](ALIGNMENT_BENCHMARKS.md#nontruncating-cicero-window-pooling-dec-29).** Tested 104 editorial reference pairs in disjoint panels, eliminating 26 truncated inputs without a retrieval improvement. Kept the original production policy.

- **[Pages release 2342dc36](https://github.com/CrispStrobe/CrispFolio/actions/runs/52508869521).**
  Passed 591 Dart and 299 Flutter tests with six skips. The release checks
  now include Bible editions, Quran study, Latin word lookup and navigation.
  Verified 241 files and 86 catalogue entries on Pages. Lane opened with
  the headword on the first click and reopened with the saved text.
  Chromium rejected stale HTML and reopened the Arabic text offline after
  a browser restart. In one run per viewport, opening word details took
  62 ms on desktop and 138 ms in mobile emulation.
- **[Latin dictionary and analysis](LATIN_WORDS.md).** Connected dictionary
  downloads, inflected lookup, offline analyses and optional CrispNLP syntax
  in the browser and native helper. The December 29 catalogue audit found
  no matching paths or hashes for the 21 Radak witnesses and 144 historical
  author files. Their publication checks remain open.

- **[ARI-06 reciprocal semantic retrieval and omissions](ALIGNMENT_BENCHMARKS.md#reciprocal-semantic-retrieval-with-missing-candidates-dec-29).**
  Audited 1,000 shared PUD Arabic/German/English segment IDs and
  397 source document groups (CC BY-SA 3.0). Document-disjoint 60/120
  samples, CSLS and unique reciprocal top-one, explicit absent-target
  stress tests and digest-bound split-process vector cache. Fixed
  reciprocal CSLS on controlled omissions recovered 95–96/96 available
  PUD matches with no false absent-target acceptance; Latin prose
  recovered 92/96 and 89/96 with one and two false missing-target
  proposals. Closed-set gates accepted all missing targets in both
  datasets. No production default, reader asset or publisher change;
  new validation on untouched documents and works still needed.

- **[Pages release a364da26](https://github.com/CrispStrobe/CrispFolio/actions/runs/52503299156).**
  Passed 591 Dart and 270 Flutter tests with six skips. The interlinear
  tests exercise both canvas and accessible word taps, including a change
  in accessibility mode during reading. Chromium opened Lane on the first
  tap and reopened a saved Arabic text offline after restarting. Checked
  the Hebrew clitic model digest and 52 Latin and scholastic catalogue
  records against their published snapshots.
- **[Parallel reader integration](https://github.com/CrispStrobe/CrispFolio/commit/326994ab29dfeecfbc0ae57f2c0010fae701d104).**
  The local Chromium check opened Genesis 1:1 with Vulgata and Luther.
  The toolbar, column headings and passage study offered 46 downloadable
  editions, including searchable Elberfelder. Column swaps retain mapped
  passages. Study filters share the bookmark row. Passage and note translation
  allow a compatible local model or a selected service. Tests used a recording
  service. The [offline Latin analyzer](LATIN_WORDS.md) traced *creāvit* to
  *creo*. CLI checks used fixtures. Integrated the development work from
  #203, #230, #233 and #247 and recorded the [Otzar receipt](OTZAR_NEXT.md).
  The Thaqalayn staging archive and published output remain separate.

- **[Pages release b347ec2c](https://github.com/CrispStrobe/CrispFolio/actions/runs/52486871187).**
  Passed 581 Dart and 210 Flutter tests with six skips. Verified all 239
  tracked assets and 85 model entries. The reader opened Lane on the first
  tap, searched Hebrew models and reopened a saved Arabic text offline
  after a full Chromium restart.
- **Reading links and source checks.** Direct links to eligible standalone
  editions can open without loading all the collection indexes. The index
  test checks for unfiltered Hiltalingen and Dinkelsbühl downloads as well
  as the pinned Plaoul selections and Bonaventure transcription.

- **[ARI-06 cross-work and omission stress](ALIGNMENT_BENCHMARKS.md#repacked-editorial-region-alignment-and-missing-content-stress).**
  Statistical TextMatcher on differently repacked LDLT sections with
  controlled omissions linked 33/60 and 86/211 unmatched held-out tokens
  while reporting reliable; model run exceeded local available memory.
  Verified both Falconer 1923 Cicero editions CC BY-SA 4.0; 48-section
  external retrieval test with frozen Balex margins yielded 23/25 and
  33/33 correct accepted, with nine of 96 inputs truncated. Aggregate
  receipts and regression tests, no production defaults or uploads.

- **[ARI-06 full-census prose retrieval](ALIGNMENT_BENCHMARKS.md#full-census-latin-prose-retrieval-stress-test).**
  Expanded the verified LDLT experiment to 174 development and 146 test
  pairs. E5 selected 127/146 and 129/146 versus 7/146 and 6/146 length-only.
  Development-only margins yielded 105/106 and 116/120 correct accepted;
  the old forward margin retained 80/82 correct on 98 unsampled queries
  against all 146 candidates. Same-work editorial proxies, no production
  default changes or uploads. Added shard-aware rights regression and
  refreshed the bundled notice from the checked LICENSE and NOTICE.

- **[ARI-06 encoder agreement and semantic retrieval](ALIGNMENT_BENCHMARKS.md).**
  Verified existing MIT E5-small model; evaluated the same 139 word-reference
  segments and two prespecified cross-encoder intersections. Greek–Latin
  fixed mutual-best achieved 80.9% precision and 26.9% recall on held-out
  references; Propertius's development-selected intersection achieved 87.6%
  and 24.8%. Added bidirectional semantic retrieval and the CC BY-SA 4.0
  LDLT Latin prose reference audit (320 paired editorial addresses).
  Bellum Alexandrinum retrieval selected 41/48 and 44/48 held-out targets,
  vs 10/48 length-only in each direction. No production default changes,
  text/link uploads, or new reader pins; references are not sentence gold.

- **[ARI-06 classical model extraction](ALIGNMENT_BENCHMARKS.md#classical-extraction-method-comparison-local-model-dec-29).**
  Shared encoder passes for seven extraction methods; local AOT completed
  108 sampled Greek gold rows plus 31 external Alpheios Propertius segments
  (two ambiguous segments held, 636 reciprocal and nine one-way reference
  links; CC BY-NC-SA 3.0 US, Tier B). Greek sample AER improved relative to
  the same statistical baselines, and held-out Latin–English AER was 52.2%
  for dev-selected softmax vs 77.1% statistical. No development precision80
  choice, no reader default changes, no text or link uploads.

- **[Pages release 9d2c2489](https://github.com/CrispStrobe/CrispFolio/actions/runs/52483718177).**
  Passed 553 Dart and 207 Flutter tests with six skips. Verified 239 files
  and 85 model entries on Pages, first-click Lane, the expanded Hebrew
  listing and offline recovery after restarting Chromium. Confirmed the
  digests and terms of 59 records across two published snapshots.
- **Witnesses and terminology.** The collation view compares two readings,
  flags overlaps and shows expanded abbreviations alongside diplomatic text.
  Scholastic references can resolve by book, distinction, question, article
  and argument. The concordance now covers 12 philosophical concepts in
  Arabic, Judaeo-Arabic, Hebrew, Greek and Latin.

- **[ARI-06 operating points](ALIGNMENT_BENCHMARKS.md).** Grouped the 557
  Ugarit rows by exact source/target duplicates before holding out gold
  labels; raw HMM thresholds selected on development reduce test AER
  modestly but never reach the 80%-precision development target. Verified
  the existing quantized awesome-align model on 36 development and 72 test
  XL-WA rows (English to Spanish, Italian and Portuguese); raw scores recover
  77–83% of reference links at 92–96% precision. Reader model details show
  the measured softmax direction/digest only; existing experimental status
  and linking defaults unchanged. Aggregate receipts, no data publication.

- **SCH-03 & SCH-09 · Terminology concordance and manuscript apparatus.** Unified
  [`TerminologyPage`](../app/lib/pages/terminology_page.dart) (reachable from both
  Reader and `SearchAllPage`) and `folio terms` CLI with transient pack reads, full
  RTL handling including Judaeo-Arabic (`jrb`), review-status filter chips, in-session
  `Mark reviewed` toggling, and narrow-phone German/French layout safety. Extended
  [`manuscript_apparatus.dart`](../packages/folio_core/lib/src/manuscript_apparatus.dart)
  with `VariantKind.transposition`, explicit TEI `cert`/`certainty` handling,
  overlapping-span helpers (`overlappingApparatus`, `apparatusEntriesOverlap`,
  `overlappingApparatusIndices`, `filterApparatus`), fixed same-span multi-witness
  classification in [`passage_details.dart`](../app/lib/parts/details/passage_details.dart),
  and added `Overlapping only` and non-destructive `Show expanded abbreviations`
  reader controls. Verified in
  [`manuscript_apparatus_test.dart`](../packages/folio_core/test/manuscript_apparatus_test.dart)
  and [`scholarly_views_test.dart`](../app/test/scholarly_views_test.dart).

- **[Offline upgrade and restart](https://github.com/CrispStrobe/CrispFolio/actions/runs/52480532644).**
  The [b929fc11 release](https://github.com/CrispStrobe/CrispFolio/actions/runs/52478182940)
  passed 546 Dart and 203 Flutter tests with six skips. Verified 237 files,
  84 models and the first Lane lookup on Pages. The last browser check
  opened a tab before the waiting worker had taken control. Its asynchronous
  predicate returned a promise that the runner accepted immediately.
  The replay waited for the resolved activation and cache list, rejected
  stale HTML and recovered from an interrupted download. It verified the
  served revision and reopened the saved Arabic text offline both before
  and after restarting Chromium with the same profile.
- **Reading and analysis.** Word and search highlights can repaint without
  reshaping plain text. The reader shares tap handling across rows and
  delays settling between mouse-wheel events. The terminology concordance
  and `folio terms` link reviewed and suggested equivalents to passages.
  Manuscript filters cover transpositions and overlapping readings.
- **[Expanded Hebrew tagging](crispnlp.md#expanded-biblical-hebrew-pos).**
  Added a separate optional checkpoint to the model picker and CLI. Verified
  all 11,009,984 downloaded bytes against the pinned SHA-256 digest.

- **[Reformed & Puritan Library Wave 2](REFORMED_SOURCES.md#wave-2-tier-a-expansion-reformed-library-a-119-works---184-tier-a-total).** Audited the remaining 416 RBO media-library PDFs (clearing two additional public-domain works by Thomas Boston and Robert L. Dabney while excluding unlicensed Discord/AI translations) and acquired 117 additional CC0 1.0 classics directly from Text Creation Partnership (Evans-TCP, ECCO-TCP, and EEBO-TCP: 9 Jonathan Edwards works, Samuel Willard, Thomas Boston, Stephen Charnock, John Owen, Samuel Rutherford, James Durham, David Dickson, George Hutcheson, Thomas Brooks, Jeremiah Burroughs, Thomas Goodwin, Richard Sibbes, Thomas Watson, John Flavel, Zacharias Ursinus, Peter Martyr Vermigli, John Calvin, Savoy Declaration 1659, Second London Confession 1677, and more). Published and independently SHA-256 readback-verified all 119 Tier A TEI witnesses (133,184,101 bytes, 21,631,694 words) at HF revision `01a9f4e44941073eed2380199bf452d826b9dac3` ([run #52479108583](https://github.com/CrispStrobe/CrispFolio/actions/runs/52479108583)); Dart smoke import passed 119/119 packs (41,428 passages, 21,663,398 tokens), bringing `reformed-library-a` to 184 Tier A works (31.1M words) alongside 7 Tier B *Biblia Americana* volumes (191 works, 33.5M words total).
- **Documentation reorganization & archived plan status.** Rewrote `README.md` into a concise overview, quick start, package map, and documentation index; moved historical dev notes, snapshot pins, reproduction scripts, and deep reference walkthroughs into the archive section below. Consolidated active roadmap items into root `PLAN.md` and focused `docs/PLAN.md` on manual device and field verification checklists. Archived completed/historical status notes from the prior plan files:
  - **MED-32 core apparatus:** Parallel manuscript/print/critical apparatus extraction, IIIF folio/column anchor resolution, non-destructive abbreviation expansion, and side-by-side witness divergence comparison implemented in `packages/folio_core/lib/src/manuscript_apparatus.dart` (preserving diplomatic base text without injecting variants; interactive multi-witness UI pane integration remains in `PLAN.md`).
  - **QA-01–QA-08 offline fixtures:** Automated in `app/test/qa_journeys_test.dart` covering German labels, large text, phone/tablet widths, offline restart, and TEI apparatus round-trip (live release and physical tablet checks remain in `docs/PLAN.md`).
  - **GRC-OCR-6 Latin column check (2026-12-28):** Confirmed Latin Patrologia Graeca packs need no new edition for the newer column detection (volumes 65 and 149 gained 0.07% known words).
  - **HAFEZ-PD-01 Harvard/IDI metadata check (2026-12-28):** Queried [Harvard/IDI public metadata](https://huggingface.co/datasets/institutional/institutional-books-hl-metadata) by exact uppercase barcodes `HXKEQK` and `HXJHS9`, corroborating Harvard Hammer-Purgstall 1812–13 v1 (`hvd.hxkeqk`, 522 pages, OCR score 89) and v2 (`hvd.hxjhs9`, 786 pages, OCR score 21) with HathiTrust rights code `pd` (`bib`, checked 2025-05-13). Live item records and guest download terms could not be inspected (HTTP 403 / security verification), so contribution dates (against HathiTrust’s 2025-03-24 policy) remain unverified; the separately restricted `institutional-books-hl` OCR dataset stays excluded.
  - **AR-LEX-20 corpus statistics snapshot:** Of 11,320 generated Arabic verbs, 9,010 had three generated inflections, 5,668 a possible maṣdar, and 5,050 both; linguistic review of the 47 lexical preferences and weak-verb/plural candidates remains in `PLAN.md`.
- **[Parallel reading](ARISTOTLE_EDITIONS.md).** Moved the choice of
  continuous or end-of-scroll updates and the opt-in paragraph estimates
  into Scroll options. A drag test checks both directions before pointer
  release with Arabic and English wrapped at different widths. The hosted
  reader run passed 32 tests. The package run passed 716 with three skips.
- **[Alignment details](ALIGNMENT_BENCHMARKS.md).** The built-in statistical
  method has an information button with counts for the selected direction,
  a linked source, evaluation method and attribution. Unsupported pairs
  have no borrowed scores. The matching method and active links stay intact.
- **[Verse analysis](HEXAMETER.md#homeric-lines-embedded-in-plato).** Added
  checks for 36 Homeric quotations and 61 shifted spans in Plato. Added a
  compact Latin quantity export and a frequency-loss audit. Kept the standard
  ordering after the comparison. The miniature Python fixtures passed.
- **Catalogue validation.** Added record-level limits for the Otzar audit
  and commentary supplement. The held Hebrew edition remains excluded from
  parallel reading, including when estimated alignment is allowed.
- **[Pages release 9c1721fe](https://github.com/CrispStrobe/CrispFolio/actions/runs/52472847903).**
  Passed 544 Dart and 200 Flutter tests with six skips. Verified all 237
  tracked files and 84 model entries on Pages. Live Chromium opened Lane
  on the first click and after restart, checked downloads with a stale
  worker and searched all three new Biblical Hebrew models. They require
  the native helper for inference. The first offline upgrade test saw the
  old page after activation. A [read-only replay](https://github.com/CrispStrobe/CrispFolio/actions/runs/52474825048)
  of 7a3d6ea0 to 9c1721fe checked the cached version and HTML separately,
  recovered an interrupted download, rejected an incomplete update and
  reopened the saved Arabic text offline. The original failure remains
  unexplained. One desktop and one mobile Chromium run opened word details
  in 60 ms and 101 ms respectively.
- **Edition and learning checks.** Pinned the provisional Proclus *Elements
  of Physics* translation. The [independent quotation check](../tool/check_chabad_quotes.py)
  found all 13,876 Hebrew commentary quotations in their linked paragraphs,
  including the 579 added in #227. Later work on main added bidirectional
  [Bible navigation](TORAHCLOUD_WITNESSES.md#bible-links) with separate
  labels for addresses, explicit quotations and inferred links. Four further
  Greek readers brought the set to nine alongside Moss. Morice references
  preserve section-local numbering. German and French catalogue checks
  and bilingual concordance passed all 14 targeted tests. Anki day boundaries
  were checked in Berlin and New York with versions 25.9.2 and 26.11.
- **[ARI-04 · Independent pane synchronization](ARISTOTLE_EDITIONS.md#independent-panes-sentence-proposals-and-lexical-evidence).**
  Linked panes follow the visible word using stored links and saved
  or editorial references. Estimated paragraph matching is optional.
  Omitted chapters stay unlinked. Position checks cover Arabic text,
  UTF-16 offsets and changes of scroll direction.
- **[ARI-06 external gold](ALIGNMENT_BENCHMARKS.md).** Verified 557 Ugarit
  paired rows with 10,444 sure and 2,465 possible links. Tested six directions,
  a proportional baseline and bidirectional agreement. Published aggregate
  scores only. The confidence flags still need calibration.

- **[REL-03 · Pages release 7a3d6ea0](https://github.com/CrispStrobe/CrispFolio/actions/runs/52467709392).**
  Passed 539 Dart and 197 Flutter tests with six skips. Verified 237
  deployed files and 83 model entries. Chromium opened Lane with the
  headword on the first click, reopened it after restart, checked Arabic
  and Biblical Hebrew model requirements and read an imported text offline.
- **Interlinear and dictionary views.** Cached columns now check the linked
  token lists and translation identity. A changed link updates the text in
  place and after reopening. Kept text selectable and restored citation
  navigation on phone and desktop layouts. The Arabic pane clears previous
  candidate readings and roots when the selected word changes. The pack
  builder preserves standalone lemma indexes and attribution columns.

- **[Otzar](OTZAR_READER_COVERAGE.md).** The recovered fifth registry and
  the rabbinic supplement were reconciled into 66 distinct editions.
  The [recovery register](../tool/otzar_thought_recovery.json) followed an
  audit of 104 titles and 140 version records. Recovery reproduced 13 exact
  payloads and 88 revision-pinned pages before adding five alternatives.
  The expanded thought batch covered 19,775 passages and 201 source pages.
  Seventeen acquisition tests passed. The unproofread appendix stayed out.
  The bundled receipt at `84a2cb41` covers 74 files. Separate receipts
  cover the [four recursive editions](OTZAR_RECURSIVE.md) at `dc068279`
  and Neubauer Tobit and Gorfinkle Eight Chapters at `814be38b`. The two
  batches covered 8,956 and 698 reader passages respectively.
  [Biur Halacha](../tool/otzar_biur_revision.json) has 524 text sections,
  two excluded placeholders and 5,338 passages. The [commentary batch](OTZAR_COMMENTARY_GAPS.md)
  at `482909f2` includes 165 editions and 33,495 passages. Its 66 Lieberman
  titles matched 20,904 addresses across 33 base witnesses. Separate
  [upstream review](OTZAR_UPSTREAM_RIGHTS.md) suppressed 17 disputed variants
  and their navigation links. The earlier 19 holds remain in force.
- **[Hebrew commentary](TORAHCLOUD_WITNESSES.md#reader-update-of-29-december-2026).**
  Verified 11 Chabad, 12 Dicta and 31 supplement files against two pinned
  revisions. Exact edition-pair navigation handles gaps, repeated references
  and paragraph groups. With 346 additional repeated quotations, 13,297
  provisional links round-trip across 4,748 paragraphs. The private import
  check covered 79 articles across three packs. Redistribution stays withheld.
- **[Classical and Sanskrit editions](MTP-SOURCE-REVIEW.md).** SHA-256
  checks passed for all 93 editions from #195, including Macaulay’s
  Herodotus, 89 Ambuda texts and three optional SARIT editions. Switching
  editions uses unique addresses and labels chapter-level comparisons.
- **[Historical translations](VETERA-LICENSING.md).** B03 through B06 passed
  readback. Six batches supplied 113 TEI files and 96 original-language
  views. [B07](https://github.com/CrispStrobe/CrispFolio/actions/runs/52462319412)
  verified 25 Aristotle and 14 Plato translations. [B08](https://github.com/CrispStrobe/CrispFolio/actions/runs/52463008594)
  brought the total to 298 offers. The Creuzer review aligned 547 Greek
  proof words with 64 print lines. Ten print samples located 14 First1K
  edits in 13 regions. The two quarantined Proclus objects passed removal
  and parent comparison checks.
- **Learning and review.** Added guided practice, progress by skill,
  synthetic voice labels, foreground checks and offline voice rechecks.
  Review edits copy the profile once and retain delayed recall counts.
  Two routes filter eight skills by evidence, saved words and due dates.
  Tests covered restart and isolation of a 10,000-card profile. Added
  accessibility labels for quiz prompts and answers, 31 cited word links
  across four languages and edition checks for Plato, Epictetus and Rouse.
  Five further noncommercial readers were pinned after readback.

- **Early Islamic Works publication and navigation.** The reviewed 4,053-record
  snapshot (receipt prefix `6af21622af23d773`) and four historical variants
  were verified at `124ccde4`. The second review added eleven Arabic texts
  (185,564 OpenITI tokens) and withheld six leads. The third added 32 works
  by al-Hādī, 22 by al-Qāsim al-Rassī and one by al-Ǧāḥiẓ (287,523 tokens)
  and withheld two ambiguous identifications. The publication job checked
  303 payloads at `b7d72852`. Independent readback matched 84 hashes,
  including the catalogue, all 70 Arabic editions and the Bānat Suʿād
  alignment. Tests follow 57 explicit pairs in both directions and preserve
  two gaps. The Leiden scan remained separate after a Wikimedia HTTP 403.

- **[ARI-05 · Bilingual concordance](ARISTOTLE_EDITIONS.md).** Added
  installed-edition language/author search, sequential candidate reads,
  indexed folded form/lemma lookup, explicit link precedence, guarded
  occurrence anchors, separate doubt counts and cancellation. Generic links
  are limited to compatible works; no new alignments inferred.

- **Early Islamic Works publication.** Compared eight metadata files with
  their published receipt and checked the four Arabic downloads against
  the original source hashes. Pinned 25,669,053 bytes at revision
  `4948707a`. Changed publication to use the reviewed metadata directory
  after the [live listings diverged](EARLY_ISLAMIC_WORKS.md#reproduction-and-publication).
- **Greek dictionary order.** Grouped Dodson with the New Testament
  dictionaries. General Greek texts keep full LSJ ahead of specialist
  biblical aids. Language preferences retain priority.

- **[Early Islamic Works](EARLY_ISLAMIC_WORKS.md).** Preserved 4,053 records
  from five listings, the checksum receipt and the searchable index. Matched
  three work aliases and recorded 270 Fihrist references and seven collection
  or fragment references. Verified the pinned editions of al-Aṣl, al-Umm,
  Ġarīb al-ḥadīṯ and al-Rassī (2,769,836 source-reported tokens), translations
  by Muir, Lane-Poole and Redhouse, 57 verse pairs for Bānat Suʿād and the
  252-page Leiden Or. 298 scan.
- **Quran manuscript coverage.** The offline index has 1,732 records with
  1,679 eligible for counts. Added German and French filters and grouped
  overlapping references to each physical object. The index accepts Arabic
  and Persian digits. Coverage uses sorted ranges and counts each manuscript
  once per verse. Checked all 6,236 verses, all receipt hashes and reproduction
  of 154 links to 97 objects from 200 evidence records.
- **German patristic texts.** Restored 16 works from the scan collection,
  including alternate translations of Ephrem. Verified all 336 catalogue
  paths and checked the 16 added XML files against the pinned source tree.
  All 74 scan tests passed.
- **Web startup.** Complete Wasm builds preload the Dart support module
  while Flutter starts. Twelve web packaging tests and three offline cache
  tests passed.

- **[AR-LEX-20 · Arabic lookup](ARABIC-LEXICAL-SOURCES.md#reader-release).**
  After a spelling and edition lemma miss, offer nominal matches for words
  with the definite article. Show one selected reading per dictionary and
  keep the first citation beside the morphology. Root families still show
  four entries per page. The changes passed 35 headless Flutter tests on
  top of `09ab87c9`. The package checks passed 53 direct Dart tests.
  The Flutter tests installed and reopened the pinned ChainBank and WordNet
  files offline, checked filtered pages, and exercised 320 and 390 logical
  pixel widths. Physical device and linguistic review remain open.

- **[Arabic dictionary controls](ARABIC-LEXICAL-SOURCES.md#reader-release).** Split Arabic dictionaries and examples from word analysis. Readers can move, hide or expand the section. The default defers concordance until expansion. Source searches open the download group. The package run on `0d8672e1` passed 821 tests with six skips, clean analysis and clean formatting across 767 Dart files.
- **Offline install.** Excluded four optional renderer files from the initial cache while retaining the default and fallback engines. Three service worker tests and eleven web checks passed.

- **AR-LEX-20 · Arabic dictionaries and examples.** Linked the reader to
  [CrispNLP's portable exporter](https://github.com/CrispStrobe/CrispNLP/commit/706e7fe0342e3de8f2f759cd5d86c8438796a43b).
  [Nine files verified](https://github.com/CrispStrobe/CrispFolio/actions/runs/52406547740)
  at HF `f6386aedea224dd6841c7654f9348eeb32c6523b`. The table covers 28,230
  of 38,883 ChainBank IDs. All 57,851 generated field variants passed inverse
  analysis. 22,730 credited Tatoeba pairs cover 21,796 distinct Arabic
  sentences. Both compact sources passed Chromium IndexedDB cancellation,
  retry, fresh offline reopening and removal with a local mirror. Direct Dart
  checks passed for seven principal form tests, twelve example tests and
  seventeen download tests. See [licences and limits](ARABIC-LEXICAL-SOURCES.md#reader-release).

- **VN-05–08/10/12.** [The shared publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52407236291) removed the two held Proclus files and their active catalogue entries. Both paths were independently confirmed absent. Pinned nine [English working translations](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/a8bc601cc0a0d6154d0a2e401e31c196aeeb5bd4) by contributors to Vetera Novis, with nine original Latin section views and 387 matching IDs. The translations remain provisional. Nine [Spanish Wikisource dialogues](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/e26ce106939007233e729e1b2820de901bcc96fc) by Azcárate are available only in the open build. The separate VN Spanish releases remain held. Independent readback verified all 18 TEIs, audit files, catalogue and manifest tables, and the nine prior Latin originals.

- **Integrated package checks.** The offline CPU run at `b813867e` passed 775 tests and skipped six. Package analysis passed and all 758 Dart files passed formatting. The 32 focused source checks covered edition receipts, historical correspondences, omitted readings and the commentary references. Both language files passed checks for the ten new labels and their placeholders.
- **[Michael of Ephesus on Ethics V](VETERA_NOVIS_COMMENTARIES.md#michael-of-ephesus-on-ethics-v).** The open build links 76 First1K Greek lemma paragraphs to both Aristotle columns. The 13 Vetera Novis starts retain their own references, including two differences of line. The [Cratylus audit](NEOPLATONIC-WITNESSES.md) covers 199 of 228 Greek and 270 of 273 English body paragraphs in 187 provisional groups. Inspection of 20 scans identified a third Creuzer continuation at proposition 171. The 153 provisional words across all three notes stay separate from the source.
- **Multilingual terminology.** Added lookup for editions tagged `jrb`, whole-word phrase matching and excerpts centred on the original spelling. A remote run on `5538eb1f` passed 758 tests with four skips. Analysis and formatting passed.
- **[Learning profiles and review](LEARNING.md).** Added single- and multi-edition scopes, saved words, overlapping references, distinct-day scheduling, lapse and clock guards, and the [Anki bridge](LEARNING-ANKI.md). Coverage and overlays follow the selected profile. Exercises use 22 cited relationships, attested inflection, selected principal parts and dependency evidence. Added [speech adapters](LEARNING-SPEECH.md), edition registers and integrity checks for Moss, GLTP and Dodson.
- **Biblical Hebrew and historical links.** Integrated [#201](https://github.com/CrispStrobe/CrispFolio/pull/201) and [#202](https://github.com/CrispStrobe/CrispFolio/pull/202). Verified both model files and seven sample editions byte for byte, including the three Hebrew grammar works, Kaufmann Berakhot, ReF F004, Zwingli and Creuzer. The combined package run passed 755 tests with four skips and clean analysis. All 22 focused source and catalogue checks passed.
- **[Seven historical witnesses](NEOPLATONIC-WITNESSES.md).** The [release](https://github.com/CrispStrobe/CrispFolio/actions/runs/52386386285) at `6a0e6c7bdb36030f42cd098a82f91a151082cdf1` covered 3,431,274 verified bytes, 4,740 passages and 564,120 tokens. The reader links 13 Greek/English and eight Arabic/Latin propositions, eight primary and seven comparative references, 13 provisional Cratylus correspondences and 41 Timaeus anchors. Both Taylor 75 labels survive. Two [provisional Creuzer readings](CREUZER-VARIANTS.md) remain separate notes.
- **[Hebrew grammar](OTZAR_ALTERNATIVES.md).** Verified 106 Wikisource revisions and 3,721 new passages from *Riqmah*, *Mikhlol* and partial *Shorashim*. All ten files in the [batch](https://github.com/CrispStrobe/CrispFolio/actions/runs/52406354439) were checked at `385334de6b332615478680f612e646b3e42aa78a`. The previous 133 variants retained their pins.
- **[SCTA and Graz](AUTHOR_EXPANSION.md).** The [publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52405241179) verified 13 existing SCTA texts, four additional licensed items and 55 Graz letters at `7c6b2b889cd2d4875f7d4b0e86344f02fd663d76`.
- **Medieval sources.** Pinned 237 Reichenau OCR/ALTO pairs. Twelve unmatched records comprised six parents and six unpaired prints. The six [text-only ground-truth files](https://zenodo.org/records/11046062) cover 2,207 page excerpts and 125,328 lines across three Tier B partitions. All 49 cleared [LTA editions](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/dd6397e09e3e786c2adbfc58b77abeaab9578ba2) passed import and checksum checks.
- **[Vetera Novis review](VETERA-LICENSING.md).** The initial inventory counted 360 works and 694 language entries. The first 29 published files were verified at `52eae6068369245d9cabd7db4c1f30bf5e4bfa2b`. The structural pilot checked 2,998 section IDs across 25 pairs, two partial. The first 64 witnesses imported with 7,612 passages and 10,188,544 tokens. Nine additional English translations and nine independent Spanish dialogue editions were staged for review.
- **[Arabic dictionaries](ARABIC-LEXICAL-SOURCES.md).** The two desktop installs matched all 13 files. Offline queries returned one ChainBank lemma for استغفر and seven Arabic WordNet senses for عقل. The WN-LMF importer retains sense IDs, multilingual labels, source rights and unreviewed definition flags. The example importer preserves both sentence IDs, credits and individual licences.
- **Reader foundations.** Added a multilingual terminology registry, manuscript variant classification, independent parallel panes with end locking, bilingual concordance and author filters, cached alignment suggestions and edition-local TEI references.
- **Classical and Sanskrit source audit.** The SARIT pilot staged three Sanskrit TEI files with 175 unreviewed structural candidates. The historical Macaulay translation includes nine books, the preface, 1,454 linked notes and 1,533 explicit anchors. Five focused tests passed.
- **[Pages release b4c41834](https://github.com/CrispStrobe/CrispFolio/actions/runs/52404635818).** The release passed 510 Dart tests and 174 Flutter tests, with five Dart skips. Independently verified 223 published assets and 81 model entries. Lane opened on first selection and the interrupted upgrade recovered offline. The original timing script expected word buttons in parallel text. The [corrected check](https://github.com/CrispStrobe/CrispFolio/actions/runs/52406147832) opened Word by word on the same live revision. First lookup took 75 ms on desktop and 102 ms in the mobile viewport in this Chromium run. A separate CPU run passed 732 tests with four skips and clean analysis and formatting.
- **[Kaufmann and other Hebrew witnesses](TORAHCLOUD_WITNESSES.md).** Checked 81 new editions, 38 original-source attachments and 14,939 passages. The earlier 324 reader pins were preserved. Catalogue checks compare the separate receipts and verify mirrored text against the original reader pin.
- **[Early German and Swiss editions](https://github.com/CrispStrobe/CrispFolio/actions/runs/52401187399).** Verified 17 Tier B German excerpts with 7,587 source blocks and 41 repeated labels, plus five Tier A English selections from the 1901 edition with all 67 articles. The [third multilingual group](https://github.com/CrispStrobe/CrispFolio/actions/runs/52402260579) verified 18 witnesses at `22b86619`.
- **Learning profiles.** Added stable note identities and source rights in Anki TSV files, attested inflections, reviewed sense IDs and persistent review preferences shared with the command line.

- **[Arabic lexical sources](https://github.com/CrispStrobe/CrispFolio/actions/runs/52401911961).** The publisher verified all 13 files and 666 native queries. The desktop command `folio get arabic-chainbank-v1.3 arabic-wordnet-v4.1` verifies the files, notices and source identity before making them available. The paged lookup returned 19 ChainBank entries for غفر and seven WordNet senses for عقل.
- **[Greek teaching editions](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/66a42196eb9a4911fad56a3f22ddbbc9df1e4715/learning/tier-b/gltp).** Registered 19 optional Tier B editions with 3,534 rows across 20 files. Added German and French titles, edition labels and import errors. Spelling exercises retain exact source forms and separate skill progress.

## 2026-12-28

- **SCH-02: Reversible Judaeo-Arabic script view and cross-script search aids.** Added `judaeoArabicToArabic`, `arabicToJudaeoArabic`, and `judaeoArabicSearchForms` in `packages/folio_core/lib/src/judaeo_arabic.dart`, preserving source code points, final forms (`ך ם ן ף ץ`), combining marks, and mixed text with exact round-trip reconstruction (`restore() == source`) and explicit ambiguity reporting (`ג ד ט כ/ך צ/ץ ת`, word-final `ה`/`י`, plain `ש`). Wired non-exact cross-script Arabic↔Judaeo-Arabic search into `Query`, added the persisted **Arabic script view** reader option and `WordDetails` Arabic-script/ambiguity disclosure with EN/DE/FR localization, verified by `packages/folio_core/test/judaeo_arabic_test.dart` and `app/test/judaeo_arabic_test.dart`.
- **Learn workspace & reader overlay widget tests.** Added `app/test/learn_page_test.dart` covering `/learn` route deep links, typed/assisted/multiple-choice review sessions, collection study, reading-readiness ranking, reader mastery overlay (`PassageText` & `InterlinearText` accessible labels), `WordDetails` jump to `LearnPage`, and EN/DE/FR narrow-phone rendering.
- **[Reformed & Puritan Library and Cotton Mather’s *Biblia Americana*](REFORMED_SOURCES.md).** Audited all 58 Reformed Books Online exclusive PDFs individually (16 unconditional public domain and 1 CC BY 4.0 admitted; 37 CC BY-ND 4.0, 3 copyrighted/unstated, and 1 conditional PD held out), acquired 48 landmark Reformed & Puritan EEBO-TCP works directly under CC0 1.0, and added all 7 Mohr Siebeck Open Access volumes of Cotton Mather’s *Biblia Americana* (Vols. 1–5, 9–10; CC BY-SA 4.0 since 05/2026 with § 44b UrhG TDM reservation, strictly Tier B / `commercial_training_candidate: false`). Published and independently SHA-256 readback-verified all 72 TEI witnesses (65 Tier A in `reformed-library-a`, 7 Tier B in `reformed-library-b`; 76,372,110 bytes, 11,837,297 words) at HF revision `b9db52725ebdcfbdcf326e04d8820ea8a55b251b` ([run #52403061706](https://github.com/CrispStrobe/CrispFolio/actions/runs/52403061706)); Dart smoke import passed 72/72 packs (41,007 passages, 11,907,527 tokens).
- **Offline package checks.** At `d67da227` the CPU run passed 720 tests with three skips. Package analysis and formatting passed. Coverage included both directions of vocabulary review, late gloss attribution, contextual grading and stale IDs.
- **[Judaica follow-up](https://github.com/CrispStrobe/CrispFolio/actions/runs/52400621446).** The publisher verified 97 files at `5b80c02d`. The 91 new reader variants retain a separate receipt from the original 42.
- **Historical translations.** The second reviewed group reached 36 witnesses at `a0661b23`. The [independent Davidson publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52399237345) verified the 1887 English text of Bonaventure at `d7ac5dda`, with 69 paragraphs across eight sections. The translation excludes the printed introduction and footnotes.

- **Falaquera.** The pinned Warsaw 1924 edition of *Sefer ha-Mevaqqesh* yielded 31,611 Hebrew words in 1,373 passages. The Hebrew classics collection now contains 401 entries.
- **Independent Judaica import checks.** The local data checks for #191 covered 91 variants and 85,958 passages, including 20 page-matched pairs. The separate #193 import checked 69 editions and 10,199 readable passages. The 63 Kaufmann tractates retained 21 repeated occurrences among 4,069 labelled units.

- **Vocabulary study in collections.** Added explicit edition selection, edition-specific identities for ambiguous analyses, skill-specific review intervals, interlinear status labels and filtering for installed Android voices. The quiz, evidence list, command line and TSV export now retain the supporting gloss occurrence even beyond the sample limit. The reader checks the original passage, token and analysis before opening a study example.
- **[Greek reader](https://github.com/CrispStrobe/CrispFolio/actions/runs/52389799897).** Verified 2,060 lines in 145 sections of Moss at revision `f307b714`. The transcription is CC BY-NC 4.0, available only in Tier B.
- **Compact lexical reader.** The Dart reader uses a bounded 512 KiB cache and preserves the native Arabic folding rules. The initial comparison matched full native JSON on 96 queries each for ChainBank and WordNet. The compiled JavaScript fixture passed in Node.
- **Independent editions.** The [first Judaica publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52385030599) verified 324 reader pins at `ddcf663e`. The [next 42 editions](https://github.com/CrispStrobe/CrispFolio/actions/runs/52391382462) at `0e4e12ef` passed digest checks and yielded 37,674 passages. The [correspondence and Latin publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52387680650) verified 42 files at `482889ba` with four Python and 74 Dart collection checks.
- **[Pages release f5ae665f](https://github.com/CrispStrobe/CrispFolio/actions/runs/52388067950).** Verified 199 deployed assets and 81 model entries. The run passed 401 Dart tests and 166 Flutter tests, with three Dart skips.
- **Far more Greek words linked with their Latin.** The list of the words that render each other is learned anew, from 144 volumes of the Patrologia Graeca instead of 45, and with the
  rarer renderings. Against links made by hand in the New Testament the app now finds 85.5 % (78.5 % with the old list, 64 % before the small words were linked), and 96 % of its links are right, as before.
  In works that the list was not learned from: Theodoret on Romans 70 % of the words instead of 59, Cosmas 51 instead of 42, Agathias 34 instead of 26.
  How it was measured: [DESIGN.md](DESIGN.md).
- **Better Greek of volumes 41 and 42 of the Patrologia Graeca.** The *Panarion* of Epiphanius has been read from the pictures: 87 and 85 % of the longer Greek words are in two other texts at least,
  before 80 and 79 %. So the Greek of no volume but the Hexapla comes from the text recognition of the Internet Archive any more.
- **[Pages release 65ba366e](https://github.com/CrispStrobe/CrispFolio/actions/runs/52382842145).** Verified 197 deployed assets and 81 model entries. The browser opened Lane on the first click, found the contextual Arabic model with its desktop requirement, recovered from an interrupted upgrade and reopened the Arabic text offline. The release ran 400 passing Dart tests and 166 passing Flutter tests. A separate offline CPU run passed 622 tests, verified all 40 commentary source files and rebuilt the 39 eligible editions into 7,861 sections with 4,604,225 tokens.
- **French collection checks.** Checked the 254 distinct catalogue entries and read back the pinned Tocqueville, Marx and Wollstonecraft samples. Made page-marker parsing compatible with Python 3.11 and included the French volume test in the web release checks.

- **French philosophy and theology before 1901.** 254 volumes, 18.7 million words, [from French Wikisource](SOURCES.md#french-philosophy-and-theology-wikisource), with the pages of the prints and all notes:
  Port-Royal, Pascal, Malebranche, Montesquieu, Rousseau, Diderot, Helvétius, Tocqueville, Comte, Proudhon, Renan, Guyau, Durkheim, Bergson; Mandeville, Hume, Kant, Hegel, Schopenhauer, Marx and Nietzsche in French; John of the Cross,
  Francis de Sales, Scupoli, Darby, Solovyov and Church Fathers. Kant, Spinoza, Marx, Nietzsche, Pascal, Montaigne, More, Hume and others stand beside the original or the English translation.
- **Commentary review.** Held back the English Proclus composite because of modern additions. The reader offers 20 Greek and 19 English witnesses. The configurable passage pane has 518 local Greek and 350 local English links with reverse navigation. The other 13 references retain external links. The independent extract publication job was retired after an upstream HTTP 503.
- **Catalogue.** Removed the spurious Reichenau author from all three training partitions and kept the library and editors in the credits.

- **[Commentary navigation](VETERA_NOVIS_COMMENTARIES.md).** Indexed 531 source references across 11 Greek primary works. For 518 references we found matching section IDs in both language files. The passage pane offers installed editions with their translation status and checks each section before opening it.

- **Interlinear selection.** Column hit testing now shares one gesture detector per verse. Each word retains its own accessibility action.
- **Edition metadata.** The reader checks Greek and English commentary labels before download. Added German and French text for Reichenau excerpts and import errors, plus revision and digest checks for all three partitions.

- **Contextual Quranic Arabic.** Added the optional CrispNLP contextual model alongside the existing models. Checked the 13,985,472-byte file against the release SHA-256. Analysis needs the desktop helper. Reduced repeated shelf updates and interlinear layout work.
- **Reading plans and topics.** Added explicit progress import and confirmation with schedule, revision and completion checks. Missing editions can be downloaded from a topic. The reader checks the requested passage before opening it.
- **[Greek and English commentary pairs](VETERA-COMMENTARIES.md).** Added 20 pairs with shared source section IDs. Verified the registry, catalogue, manifest and checksums for 32 files at `d251dcac5ef948d13eeb98cd08a8b87f946ce2c0` and eight Greek files at earlier pins. Edition labels distinguish two historical English translations from 18 provisional AI translations.

- **Comparative study.** Added [reading plans and thematic passages](SCRIPTURE_PARITY.md), edition-specific usage reports, a local passage provider, recording cue validation and section progress. The CLI exposes plans, topics and usage metadata.
- **Reader and proofreading.** Reduced repeated interlinear processing. Damaged OCR stays available for inspection and line-order problems are flagged. Added a 50-page Drey validation report and a scoring tool.
- **Web verification.** Checked 185 published assets and 80 model records for release `8545a1d3`.
- Three Hallberg/Hindawi classical e-texts: published through one job, byte-verified at HF `660d2884fd8702ae64c0862a62ff211a5e475a20`; reader and pointing coverage pins updated.
- [DCGAS Arabic scholarly witnesses](DCGAS-ARABIC.md): 15 individually licensed CC BY-SA TEI editions, published and independently byte-verified at HF revision `7780b56659e0eac7a17d02d2bcab84089e188b96`. Dedicated optional reader collection, exact digest/revision pins, coverage counts and catalog rebuild verification. Not training or app-store material.
- Nine dense-supplement Hallberg/Hindawi books, exact source colophons and contributor attribution; HF revision `8346d7ae9212e6d7517a0836b02aa7cea7e69278` independently reopened, catalog/manifest/audit verified. 140 HQ reader titles, including newly indexed coverage and six explicitly labelled modern translations.
- [HumaReC and CERES scholarly e-texts](SCHOLARLY-TEI.md): 14 non-OCR witnesses (300,483 bytes), HF `28c0237b6077a7f6321ed44fddd5b1fbfd0e802a`; all payloads, catalogue/manifest/audit verified. Reader pins and five Arabic pointing counts; Tier A/B separation, source verse/segment references, partial-witness labelling and catalogue rebuild preservation.

- **German philosophy and theology before 1901.** 217 volumes and Luther's New Testament of 1522, 19.6 million words, [from the Deutsches Textarchiv](SOURCES.md#german-philosophy-and-theology-deutsches-textarchiv):
  Luther, Arndt, Spener, Thomasius, Wolff, Kant's three *Critiques*, Lambert, Tetens, Mendelssohn, Feuerbach, *Das Kapital*, Nietzsche, Dilthey, Simmel and others. The New Testament has its verses and
  stands beside the Greek; Kant, the *Manifest* and the 95 Theses stand beside their translations. A comparison of every line with the sources found no lost text.
- **Independent Clarke print OCR.** Both 1891 Toronto volumes are registered at HF revision
  `ae8627801277c4f4b55cc5edad6aaea3f4c880cc` (1,866,853 verified source bytes). The actual
  readback builds into 14,808 and 7,955 reader passages with 178,578 and 97,705 tokens,
  respectively, with disjoint OCR-specific reference IDs. These are unproofread raw OCR
  Tier A witnesses, not aligned editions; the two Perseus editions remain Tier B. The
  German independent witness remains unresolved. Targeted catalogue, provenance and
  importer tests passed, including real byte-to-pack smoke, plus 13 Persian TEI and two
  publisher Python tests.

- **Persian edition credits.** The collection now distinguishes historical
  translations from digital editions in English, German and French. The two
  Perseus editions retain their attribution, source links and CC BY-SA 3.0 US
  licence. Independently acquired OCR has its own references.
- **Upgrade check.** The reader moved from `069be8e4` to `1c19f435` in Chromium.
  A truncated reading download succeeded on retry and matched its published
  digest. Two open tabs kept the working reader through an interrupted update.
  The new build reopened the imported Arabic text offline.
- **Lines of a scan can be corrected.** In the proofreading view, "Edit lines" moves baselines and outlines, divides, joins, adds, deletes and sorts lines and names
  their kind of region. Texts, notes and earlier readings move with their lines (`editPageLines` in `folio_core`), and the page index of a scanned book follows.
- **Eynollah reads old print in Folio.** Its text line model can be the segmenter and its OCR model the recognizer, in the app and in `folio transcribe`. Lines come with outline, baseline, region
  and reading order. A line whose outline was corrected is read by that outline, with Kraken models straightened along the baseline. Both need a CrispEmbed newer than the pinned one.
- **PAGE XML with regions.** The export writes one region for lines that belong together, with its own outline and kind, and the reading order. Before, all lines of a page
  stood in one region as large as the page.
- **More Greek words linked with their Latin.** Small words such as καί, and a word that stands alone between two linked ones, now have their translation, too. Against links made by hand
  in the New Testament, the app finds 78.5 % instead of 64 %, and 96 % of its links are right as before. Theodoret on Romans has 59 % of its words linked, before 52 %. Links that rest on
  the place alone are marked as doubtful.
- **Better Greek of volume 16 part 3 of the Patrologia Graeca.** The Philosophumena under the name of Origen and the end of the Hexapla have been read from the pictures: 90 % of the
  longer Greek words are in two other texts at least, before 81 %.
- **No Latin letters in Greek words.** The model that reads the pictures sometimes takes a Greek capital for the Latin one that looks the same, as in Bαβυλών. Then the
  search did not find the word. `tool/read_greek.py` corrects it, so far in volumes 16 part 3 and 43; in the others it is one word in 300 to 2,000.
- **Better Greek of volume 43 of the Patrologia Graeca.** Epiphanius and Nonnus have been read again from the pictures: 69 % of the longer Greek words are in two other texts at least, before
  64 %. It is lower than in other volumes since Nonnus writes in the words of Homer. `tool/corrected.dart` with the name of one work makes that one only, not those whose names begin with it.
- **47 modern Greek works from Wikisource**, 2 million words, in a new collection, `greek-wikisource`: the *Iliad* of Polylas and the *Odyssey* of Eftaliotis, whose lines have Homer's own
  numbers, Aeschylus, Lucian's *Alexander*, the *Georgics*, the Gospels of Pallis, *Hamlet*, *Macbeth*, *Romeo and Juliet* and Molière, and works of Makrygiannis, Papadiamantis, Vizyinos, Roidis, Psycharis,
  Delta, Palamas and others. See [Sources](SOURCES.md#modern-greek-works-from-wikisource).
- **Three Persian books from Wikisource**, 1.09 million words, in a new collection, `persian-wikisource`: *Zinat al-Majales*, a treasury of tales and history of 1595, and Shah Waliallah's
  and Shah ʿAbd al-ʿAziz's works on the caliphs and the Shia. See [Sources](SOURCES.md#persian-books-from-wikisource).
- **95 Latin works from Wikisource**, 2.6 million words, in a new collection, `latin-wikisource`. Among them are Servius on the *Aeneid* and Hyginus' *Fabulae*, which were not in the library, Ockham's *Summa
  logicae*, Geoffrey of Monmouth, Dudo, Henry of Huntingdon, Peter Comestor's *Historia scholastica*, thirteen works of Petrarch and three of Boccaccio, six of Nicholas of Cusa, Alberti's *Momus*, Pontano's
  poems, Spinoza's political treatise, Herberstein on Muscovy and Cantemir on Moldavia. See [Sources](SOURCES.md#latin-works-from-wikisource).
- **Greek for every volume of the Patrologia Graeca but the Hexapla.** The last of the volumes whose Greek nobody offered as text has been read from the pictures: volume 66, Synesius and
  Theodore of Mopsuestia, 286,000 words, 92 % of the longer ones known. The volumes read from the pictures hold 8.9 million words of Greek together, and 80 to 92 % of the longer ones are known.
- **The Latin of the Patrologia Graeca is complete.** Volumes 41 to 44, 86 part 2, 87 part 1 and 88 were the last without it: 2.5 million words of Epiphanius, Gregory of Nyssa, Evagrius,
  Procopius of Gaza and John Climacus, six of them from scans of university copies that the Internet Archive read as Greek and Latin. Of the longer words, 77 to 90 % are in other
  Latin texts, fewest in volume 43, which has French notes to Nonnus. In volumes 44, 86.2, 87.1 and 88, 28 to 38 % of the Greek words are linked with their translation.
- **313 Greek works have the columns of the print.** The files of clement315 count some of them wrongly: by one page, which has two, in the homilies on Acts, by 13 in most of
  Theodoret on the prophets, by up to 33 in his commentary on Paul, by 32 in all of volume 20, by 7 to 119 in volume 88; in Sozomen's sixth book the error grows from page to page.
  Each Greek column now has the number of the one across from the Latin that renders it. The heads of the scanned pages confirm that: where the numbers differ, 8,300 pages show the
  new one and 130 the old one. Theodoret on Paul is at PG 82, 36–877 again, Chrysostom's story of the book of magic at PG 60, 274, where others cite them. So the Latin stands beside
  the Greek here, too: of the words of Theodoret on Romans, 52 % are linked with their translation instead of 7 %, on Isaiah 42 % instead of 6 %. Works that are off by one column, many
  of them in volume 50, stay as they are.
- **The Latin of Migne follows the words, not only the columns.** Pages that face each other do not always end with the same word, and in some works the columns
  have wrong numbers: in the homilies on Acts, those of the Greek text are two too high. The app now looks for the way through the Latin on which most words stand
  beside one that translates them. In parts of 15 volumes, that links 35 to 41 % of the words of Chrysostom instead of 8 to 16 %, 37 % instead of 15 % in Cyril on Luke
  (volume 72) and 40 % instead of 25 % in volume 69. Where the columns were right already, it stays at 33 to 45 %. With the columns of the Latin in reverse, so that nothing is right, 0 to 9 % are.
- **Notes do not hide a column.** Where a page of Greek ends with notes in Latin, these stood beside the text instead of the column of Latin that faces it.
- **Chrysostom's Latin stands beside his Greek.** In the volumes 47 to 64 of the Patrologia Graeca Migne printed the two languages on
  pages of their own that face each other and have the same numbers, not beside each other on one page. The program that finds the numbers of the columns expected
  two new ones on every page, so most were wrong. In 43 works from all 18 volumes, 94 % of the Greek now has Latin beside it, before 70 %.
- **Misread hundreds.** Where the 3 of an old print is read as a 5 on every page, fifty pages seemed to have the columns 501 to 599 instead of 301 to 399. They go on
  from those before now. In volume 17 the last columns are 1297 to 1329, not 1497 to 1529.
- **Volumes of Migne stand beside each other by their columns only.** Where the Greek of a volume has no columns but numbers its paragraphs, the app
  could set paragraph 1130 beside paragraph 1130 of the Latin, which has nothing to do with it.
- **Independent scholarly reading.** Separate scroll panes with optional
  scroll-end lock, bounded sentence proposals with digest-guarded local
  reuse, bilingual concordance from stored word links, and comparative TEI
  with edition-local references and estimated links. See the
  [scope and checks](ARISTOTLE_EDITIONS.md#independent-panes-sentence-proposals-and-lexical-evidence).

- **Ghazali's *Alchemy of Happiness* in English.** Claud Field's abridgement (1910), read from three scans, stands beside the Persian paragraphs that it renders: 261 passages for 439 of the
  3,355 paragraphs. See [Sources](SOURCES.md#persian-poets-in-english-and-german).
- **Attar's *Conference of the Birds* in English.** FitzGerald's *Bird-Parliament* (1889), 1,438 verses compared in two printings, stands beside the Persian tales that it
  retells: 111 of its 114 passages have their place. See [Sources](SOURCES.md#persian-poets-in-english-and-german).
- **One passage for several numbers.** A translation may render ten couplets as one and be numbered `19.2.38-47`. It now stands beside each of them, and a reader who asks for
  19.2.40 finds it.
- **Source checks.** An offline CPU run imported 30 files with 1,526,624
  tokens. All 15,309 matched translation passages led back to the same
  passage through the Persian original. Clarke’s Hafez had 4,158 matches,
  Hammer-Purgstall’s 3,884, Clarke’s Saadi 3,979 and Whinfield’s Rumi 3,288.
  The run passed 559 tests with two skips. The pinned *Ethics* pair reproduced
  1,205 English and 176 Greek chapter-bounded previews.
- **Parallel reading in the *Nicomachean Ethics*.** The Greek and Peters
  editions use 116 shared book and chapter markers. Facing rows and previews
  preserve each edition’s references. Positions within a chapter are marked
  as estimates. See the [edition checks](ARISTOTLE_EDITIONS.md#chapter-anchored-parallel-reading-nicomachean-ethics).
- **Study pane on narrow screens.** The visibility selector has its own row
  at large text sizes and on small phones. Reorder and visibility controls
  carry the section name for screen readers.
- **Offline updates.** A failed installation releases its partial cache after
  outstanding writes finish. A reinstall keeps the existing cache. The upgrade
  check now accepts the previous published reader, interrupts a reading download,
  verifies its digest on retry and checks the imported text after an offline restart.
- **Saadi's *Bustan* in German.** Friedrich Rückert's verse (1882), read from a scan in Fraktur, stands beside the Persian and Clarke's English: 3,895 couplets, 3,664 with the
  number of a Persian one. The syllables and the rhymes of each line were counted to find lost words. See [Sources](SOURCES.md#persian-poets-in-english-and-german).
- **Saadi's *Bustan* in English.** Wilberforce Clarke's prose of 1879, 4,092 couplets read from two scans, stands beside the Persian couplet by couplet;
  3,979 have the number of a Persian one. See [Sources](SOURCES.md#persian-poets-in-english-and-german).
- **Rumi's *Masnavi* in English beyond the first book.** Whinfield's selections from all six books stand beside the Persian: 3,289
  numbered entries, his prose between them and 481 notes. The numbers were found with a language model and checked; see [Sources](SOURCES.md#persian-poets-in-english-and-german). The typed
  text was corrected after the book of 1898.
- **The whole Divan of Hafez in English and German.** Clarke (1891) and Hammer-Purgstall (1812), from Perseus, now have the numbers of the
  Persian couplets, 4,158 and 3,884 of them. 219 of the German poems had been given the number of another poem.
- **Speakers by a part of their name.** `speaker:Phrynichus` found nothing, because he is `Phrynichus Comicus` in the text. If
  nobody has the name alone, all whose names have this word are found now, whatever the case and accents: `speaker:Philemon` finds the older and the younger.
  `speaker=` still asks for the exact name.
- **The other quotations in Athenaeus.** The 472 set-off quotations that had no name were read again: 241 have one now, so that
  2,876 of 3,107 are known in Kaibel's edition and 2,721 of 3,053 in Gulick's. Often he only says it afterwards
  (`φησὶν Ἄλεξις`), or does not name Homer, Euripides or Aristophanes at all; those were found in their works. A check of
  all names that stand after a quotation showed four old mistakes, now corrected. 28 authors are new, among them Hybrias, Ariphron, Hedyle and
  Theopompus of Colophon. Lines that only say where a quotation is from are Athenaeus' own. The other 231 stay without a name:
  proverbs, oracles, epitaphs, drinking songs, and where he doubts himself.
- **Speakers in GLAUx.** 125 plays and dialogues of GLAUx, 1.47 million words with lemma, form and syntax, now also say
  who speaks: all of Aeschylus, Sophocles, Euripides and Aristophanes, Plato except the narrated dialogues, Lucian, dialogues of
  Plutarch, Theocritus, the Melian dialogue, and Athenaeus with those whom he quotes. `speaker:Μήδεια lemma:τέκνον` finds
  every form in which Medea says *child*. The names come from the edition of the same work in Perseus: 99.2 % of the words
  are found there in the same order, and the others get the speaker around them. The two sides at Melos are now
  `Ἀθηναῖοι` and `Μήλιοι`, no longer `Αθ` and `Μηλ`, in Perseus too.
- **Who speaks in the *Saturnalia*.** Macrobius narrates his dialogue (*Et Avienus:*, *Tunc ille:*), so no edition marks its
  speakers. All seven books were read for it, and 264 lines in `macrobius_turns.dart` now say where each of fourteen persons begins to speak:
  `speaker:Servius nux` finds the grammarian on nuts, `speaker:Horus anulus` the Egyptian on the ring finger. Vettius and
  Praetextatus are one person, and the two Albini are kept apart. As a check, nobody addresses themself. `nameTurns` can do
  the same for other narrated dialogues; if a text is no longer the one that was read, it gets a warning and no speakers.
- **Whom Gellius quotes.** In the *Noctes Atticae* (Rolfe's Latin text), 1,353 quotations and speeches of six words and more now know whose they
  are: 137 persons (`gellius_quotes.dart`). `speaker:Cato terra*` finds only Cato's own words, and `speaker:Favorinus` what the philosopher
  says at table. 53 early writers who are only known in part, such as Claudius Quadrigarius, Laberius and Nigidius Figulus, stand
  among the authors (*Apud Gellium*). A rule proposed the last name before each quotation, and each was read with its context,
  since that was wrong or missing in more than half. Of 60 looked at again afterwards one was wrong, and was put right.
- **The word links between Greek and Latin are learned from 45 volumes of Migne** instead of 24. One Greek word in a hundred more is linked, just
  as reliably, measured in three volumes that were in neither ([how](DESIGN.md#places-of-prints-and-manuscripts)).
- **Parallel reading.** Reopening a workspace shows which editions changed
  their word links, with the saved and current methods side by side. Keep the
  current links or choose an aligner for one edition, including an extra column.
  Malformed and out-of-range word numbers are ignored.
- **Sessions and downloads.** Copy a session's reading link with its editions
  and passage range. Download missing favorites together. Batch actions keep
  paused downloads paused and count each newly queued text once. Hadith
  editions can resume after restarting the app.
- **OCR review.** Compare full-page recognition with physical lines. Suggested
  punctuation preserves historical spelling, numeric groups and combining marks.
  Review reasons are available in German and French.
- **Qurʾanic Arabic.** Added the optional CrispNLP model to the desktop helper
  and CLI. Verified the pinned 13,985,472-byte file. General Arabic remains
  the default.
- **Release verification.** Checked all 169 files and 79 model records published
  for `dcc3b199`. A controlled browser test used two tabs, an interrupted update
  and an offline restart. The offline CPU checks for `15499ed4` imported 292
  source files with 16,967,026 tokens, including 55 Persian works, six English
  translations and a volume of German sermons. 227 tests passed and two skipped.
- **Who says what in Schleiermacher's Plato.** 25 dialogues in German can be searched by speaker, as the Greek
  can: what Sokrates says of virtue, or Kallikles. The scan often has the names misread (`Sox.`, `Kırr.`, `Tir.`) or
  not at all, so they are found by the order of the speakers in the Greek, and put right in the text. Each work
  has a speaker for 84 to 100 % of its words, and the rest none ([how](DESIGN.md#who-speaks-in-a-scanned-translation)).
- **Works in the collective volumes of the MGH are found by their names.** 276 more works in 45 volumes of
  openMGH stand under their authors and titles, with the page where each begins: Agnellus' *Liber
  pontificalis* of Ravenna, Peter Damian's *Liber gratissimus*, Humbert against the simoniacs, Manegold and
  the other *Libelli de lite*, 100 lives of saints, the *Annolied*. The volumes were only known by their own titles
  ([how](MEDIEVAL_ETEXTS.md#works-in-the-volumes-of-the-mgh)). `folio corpus` did not find works within volumes at all,
  not even those of the *Patrologia Graeca*, though the app did.
- **FitzGerald's *Rubaiyat*** in its last form, in his own order. 41 of the 101 stanzas stand beside the
  Persian quatrain that they render, after the analysis of Edward Heron-Allen
  ([how](SOURCES.md#persian-poets-in-english-and-german)).
- **55 Persian classics from Ganjoor**, 6.3 million words: the whole *Golestan* with its prose, Saadi's
  divan, Khayyam, Attar's *Conference of the Birds* and *Lives of the Saints*, Ghazali's *Alchemy of
  Happiness*, Beyhaqi's history, the *Qabusnameh*, Rumi's *Fihi Ma Fihi*, Meybodi's commentary on the
  Qur'an, Naser Khosrow, Nasir al-Din Tusi, Jami and others ([how](SOURCES.md#persian-classics-from-ganjoor)).
- **Biblical Hebrew.** Added the optional CrispNLP checkpoint to the
  desktop reader and CLI. Verified the pinned 9,336,480-byte file against
  the catalogue digest. General Hebrew remains the default.

- **Imported collections.** All 230 files in the four-collection validation
  bundle passed their digest checks and opened as nonempty reading packs.
  The 13 political works, 14 early modern works, eight French texts and
  195 public-domain volumes yielded 10,348,429 tokens. The offline CPU run
  also passed 83 package tests.
- **Reader and sessions.** Interlinear layout reuses word styles. A search
  narrows saved sessions by name, reference and title. Readers can queue
  missing session downloads together and open the session after completion.
  A lookup for a missing verse can skip constructing a whole prefix index.
- **Word links.** The aligner dialog identifies the links in the selected
  translation, including the matching method when recorded. It distinguishes
  links supplied with the edition, shared Strong’s numbers, statistical
  links and models. Manual corrections take precedence. Saved workspaces
  also track changes between methods without model notes.

- **Persian poets in English.** The first book of Rumi's *Masnavi* in the verses of James Redhouse
  (1881), Iqbal's *Secrets of the Self* by Reynold Nicholson (1920), 43 poems of Hafez by Gertrude
  Bell (1897), Saadi's *Golestan* by James Ross (1823) and 109 of Khayyam's quatrains by Edward
  Whinfield (1883), with 391 more, stand beside the Persian. The translators count otherwise than
  our Persian texts, so each couplet got the number of the one it renders: 4,111 of Redhouse for
  4,013 of Rumi. The notes of the translators are there too
  ([how](SOURCES.md#persian-poets-in-english-and-german)).
- **Couplets keep their numbers.** Where only one book of a long poem is translated, the lengths of its
  couplets, which are nearly all the same, made the program doubt right numbers. 469 couplets of the
  *Masnavi* had no translation beside them for that reason, now one.
- **Who speaks in Plato.** The 29 dialogues of the Plato Reader that name their speakers now have the
  layer `speaker`, in Greek and in English: `speaker:Socrates virtue` finds only his own words. A short
  table of the persons of each dialogue tells what `ΚΡ.` or `Pol.` stands for. In 26 of them at least
  99 % of the words agree with the names in the editions of Perseus, except for the English *Laws* with
  97.5 %, whose source lacks some names, and the *Epinomis*, where Perseus spells Clinias otherwise.
  Where one person tells the rest, as in the *Protagoras*, the *Euthydemus* and the *Symposium*, all of
  it is said by whoever tells it. So are exchanges that have only dashes. Texts that are installed
  already get the layer when they are downloaded again.
- **Paragraphs and shifted numbers.** Where a section has more paragraphs in one text than in the
  other, or where the lengths show that the numbers are off for a while, the sentences are compared
  instead of trusting the number. 98.3 % of the words stand beside their own paragraph in works that
  were not used for tuning, 51.3 % before. In stretches with shifted numbers it is 94.4 %, 5.4 % before.
  In TEI files whose speakers are named above the paragraph, as in the English Plato of Perseus, the
  name now begins the paragraph.
- **Session texts and favourites.** Readers can make a parallel text
  primary and mark catalogue entries as favourites before downloading.
  Dictionaries stay separate from the texts. Each book now has a bounded
  cache of plain passages that can be reclaimed with the book.
- **Pages checks at `c5ff2292`.** Verified the release files, both worker
  revisions, model search and the first Lane lookup for الرحمن. After
  restarting, the local text and article reopened. A fresh download
  succeeded after the app rejected a simulated obsolete worker without
  sending it a job. The checks ran in the existing Pages job.

- **Reader and sessions.** Plain passages defer word offsets until needed.
  Rows share their text styles. Readers can update a saved session in
  place and see download progress. After reopening, unfinished downloads
  wait for the user to resume them.

- **Magen Avraham, Taz, Shakh, *Mishnah Berurah* and others beside the Shulchan Arukh; *Beit Yosef*, *Bach*, *Drisha* and *Prisha* beside
  the Tur.** 48 commentaries show what they say on each section. Marks in the old editions tell where each of the 184,840 comments
  belongs ([how](SOURCES.md#jewish-law-thought-and-mysticism-and-the-mishnah-from-sefaria)).
- **227 later commentaries on the Babylonian Talmud**, 9.7 million words: *Shita Mekubetzet*, Maharsha on the laws, Maharam, *Penei
  Yehoshua*, Akiva Eiger, Chatam Sofer, Rashash and others. They often explain Rashi or the Tosafists, so the import now looks for their words there,
  too. 93 % stand at most one line from the place that Sefaria gives, before it was 82 % ([table](DESIGN.md#commentaries-on-the-lines-of-the-talmud)).
- **74 Arabic treatises from Wikisource**, 545,000 words, now 212 works with 24 million: al-Kindī's *On First Philosophy*, al-Ghazālī's *Munqidh*, Averroes' *Decisive Treatise*,
  Abū Bakr al-Rāzī, logic, religious controversy, creeds, 27 booklets on hadith, Ibn al-Kalbī's *Idols*, Ibn Faḍlān's travels. *Kitāb al-zahra* is out again: its poems are missing in the
  source ([gaps, and what is not chosen](SOURCES.md#arabic-books-from-wikisource)).
- **62 more Arabic books from Wikisource**, 12.8 million words, then 139 works with 23.5 million: law and its principles (al-Sarakhsī's *Mabsūṭ*, Ibn Ḥazm, al-Āmidī, al-Shāṭibī),
  hadith and its scholars (al-Bukhārī's *Tārīkh*, al-Dāraquṭnī, Ibn al-Ṣalāḥ, Ibn Ḥajar), theology and philosophy (al-Ghazālī's *Iḥyāʾ*, al-Fārābī, Averroes, Ibn Taymiyya,
  Ibn al-Qayyim), language, history, al-Battānī's astronomy and Avicenna's *Canon* ([gaps, and what is not chosen](SOURCES.md#arabic-books-from-wikisource)).
- **How good the added marks are on verse, law and dictionaries.** Measured on six pointed texts from Wikisource, Hebrew and Arabic: 73 to 88 % of the words right
  ([table](DESIGN.md#points-and-accents)). The measuring program no longer gets out of step at a mark without a letter, which had cost al-Ġazālī 6 points.
- **17 more Hebrew books from Wikisource**, 2.5 million words: Abarbanel on the Torah, *Tochachat Chayim* and *Moed LeKhol Chai* by Chaim Palagi, *Chafetz Chaim on
  Sifra*, *Tosafot Yeshanim*, *Derashot HaRan*, *Chana Ariel*, *Asarah Maamarot*, *Berit Menuchah*, *Yosher Divrei Emet*, *Ner Mitzvah*, *Mechir Yayin*, Ibn Ezra's *Yesod Mora*,
  Ibn Gabirol on the moral qualities, *Tzori HaYagon*, *Tzurat HaOlam* and *Megillat Eivah* ([gaps, and what is not chosen](SOURCES.md#hebrew-books-from-wikisource)).
  What was left of templates and names of categories in *Yalkut Shimoni*, *Shitah Mekubetzet*, *Chavot Yair* and *Kedushat Levi* is gone.
- ***Shitah Mekubetzet* on Ketubot and Rabbeinu Chananel on Shabbat**, 1.2 million words, among the Hebrew books from Wikisource
  ([how to cite them](SOURCES.md#hebrew-books-from-wikisource)).
- **Hebrew poems of the Middle Ages.** 56 pointed poems by Solomon ibn Gabirol, Judah Halevi, Abraham and Moses ibn Ezra, Duran, Najara, Shabazi and others,
  among the Hebrew books from Wikisource ([which](SOURCES.md#hebrew-books-from-wikisource)).
- **Arabic books from Wikisource.** 77 classical works or volumes with 10.8 million words: history from al-Ṭabarī to Ibn Kathīr and al-Suyūṭī, Ibn Khaldūn's *Muqaddima*, geography
  and travel, *adab*, grammar and dictionaries, theology, law and philosophy, and science. They can be read in the browser, too, and all but five
  were not in the library in any form ([which, and which not](SOURCES.md#arabic-books-from-wikisource)).
- **Hebrew books from Wikisource.** 25 books with 5.1 million words that the library did not have, among them *Yalkut Shimoni*, *Menorat HaMaor* with
  vowel points, four works of the Maharal, *Nefesh HaChayim*, *Meshekh Chokhmah* and *Kedushat Levi*
  ([which, and which not](SOURCES.md#hebrew-books-from-wikisource)). They can be had in the browser, too.
- **Maggid Mishneh beside the Mishneh Torah.** The chapters that Hebrew Wikisource has of Vidal of Tolosa's commentary: 90,000 words, mostly on
  *Shabbat*, *Leavened Bread*, *Creditor and Debtor*, *Plaintiff and Defendant* and *Inheritances*.
- **Kessef Mishneh beside the Mishneh Torah.** Joseph Karo's commentary, 1.1 million words from Hebrew Wikisource. The import finds the
  halakhah of each comment by the words that it quotes; 93 % are right ([how](DESIGN.md#kessef-mishneh-and-maggid-mishneh)).
- **Gaps in the Mishneh Torah filled.** Sefaria's copy lacks 86 sections, such as *Damages to Property* 8 and *Virgin Maiden* 3, and has wrong
  numbers in two chapters where sections are lost. They now come from Hebrew Wikisource itself. Whoever has *Nashim*, *Kedushah*, *Haflaah*,
  *Taharah*, *Nezikim* or *Mishpatim* gets them by downloading the book again.
- **Forty commentaries beside the Mishneh Torah.** `mishneh-torah-commentaries` has 291 texts with 10.8 million words, from *Migdal Oz* and
  *Kiryat Sefer* to *Mishneh LaMelech*, *Sha'ar HaMelekh* and *Ohr Sameach* ([files and rules](SOURCES.md#commentaries-on-the-talmud-and-the-mishneh-torah-from-sefaria)).
  The library lists the later commentaries on the Talmud with the others, too.
- **Akiva Eiger, Chatam Sofer, *Chokhmat Shlomo*, *Levushei Serad*, *Yad Ephraim* and others beside the Shulchan Arukh.** 18 works with
  16,751 glosses, which say at their beginning what they explain; 93 % have their section ([how](DESIGN.md#glosses-on-the-shulchan-arukh)).
- **The Tur is complete with its commentaries.** *Beit Yosef*, *Bach*, *Drisha* and *Prisha* now stand beside *Choshen Mishpat*, too, and
  *Darkhei Moshe* beside the other three parts, 16,223 comments ([how](SOURCES.md#jewish-law-thought-and-mysticism-and-the-mishnah-from-sefaria)).
- **A download that the app was closed in comes back paused.** Its state was not saved when it began.
- **Vowel comparison.** With two compatible models installed, passage study
  offers a read-only comparison. Each preview takes the same unvocalized
  input and requires an explicit request. The reader preserves punctuation,
  refuses mismatched word sequences and leaves the source and user choices
  untouched. Both preview tests passed at `205a4065`.
- **Reading sessions.** Added favourites, a persistent download queue and
  sessions for a group of texts. The session editor owns the name field
  through its closing animation. A replacement download waits for the
  cancelled attempt to release its slot.
- **Release verification.** Checked all 169 deployed files at `4881b371`
  against the release manifest. Both the reading packs and the source
  directory retained their earlier Git tree hashes. The optional reader
  check runs in the Pages job and uses its preinstalled Chrome.

- **Study pane.** Added presets for biblical and Quranic studies, classical philology,
  historical texts and manuscripts. The automatic setting follows the selection.
  Each preset stores order, visibility and expansion separately for words,
  passages and study tools. The editor keeps drafts when previewing another
  preset. Tests cover cancellation, reset, a missing section, restoration and
  a narrow right-to-left screen. Automatic mode keeps citations and readings
  directly accessible. Guessed roots start collapsed.
- **Reading workspaces.** The reader menu saves a named passage or range with
  editions, commentary, layout, study preset and alignment information.
  Reopening resolves references and flags missing editions or changed links.
  Removing a workspace leaves the underlying texts intact. Added tests for
  restart, stale references, missing editions and the save and remove dialogs.
- **Models.** The settings catalogue combines language tools, built-in methods,
  browser OCR and native weights. It searches by task, model and language,
  shows the required runtime and separates stored files from usable models.
  Source links, licences, evaluation notes and revision information appear in
  the details. `dart tool/model_inventory.dart` exports 78 entries, including
  23 translation entries and four word alignment methods. Corrected the Qari URL.
- **Manuscript comparison.** Variants open paired witness regions with linked
  zoom and pan, independent folio selection and rotation. The scan keeps the
  selected line when the displayed text changes. Tests cover different image
  dimensions, phone layouts and returning to the variant.
- **Sources and review.** Verified SHA-256 digests for 230 new catalogue files
  in the four collections described below. Added the Peters 1893 English
  *Nicomachean Ethics* with its own references, page markers and verified file
  digest. Integrated six optional Arabic editions and an unlabelled set of
  32 passages for independent review. Added duplicate filtering for OCR layout
  regions and a benchmark against physical lines.
- **Web reader.** Added checksums for the app, deferred modules, browser workers,
  service worker and model inventory. An obsolete worker is discarded before
  it receives text. Offline caches are scoped to one deployment. Added tests
  for incomplete installation and cache isolation, plus a browser check for
  first-click dictionary lookup, model search and an obsolete worker.
- **Verification.** At `346ad2a6` the combined run passed 1,373 package tests,
  448 browser tests and 349 app tests. Both web build configurations passed.
  The subsequent integrations have separate checks.
- **Arrian and Dionysius Thrax in English.** Arrian's *Indica*, chapters 1 to 17, his *Voyage round the Black Sea* and the oldest Greek grammar, from Wikisource, 13,000 words, stand beside the Greek.
  The *Voyage* has no numbers in the print of 1805; each of its 25 chapters begins where the Greek does.
- **Megasthenes in English.** The fragments of his book on India, translated by McCrindle, stand beside the Greek and Latin of Müller, who counts them otherwise: they were matched by the ancient authors
  who quote them. Another 23 that only Schwanbeck has follow.
- **Misprints in the works from Wikisource.** Some 500 mistakes in 64 works are mended, among them words that the scans divided, `there- fore`, and words that our converter had lost: “everything” and “prodigy”
  in Cicero, the “Sing” with which *Hero and Leander* begins. See [Sources](SOURCES.md#ancient-and-medieval-works-in-english-wikisource).
- **Marks of notes in the *Monumenta*.** The TEI of ten volumes, eight of them charters, had lost the letters of the note marks but kept what stood beside them: `nostriʹ)`, `gratia)`, `Rihdrudʹ`.
  These 23,600 brackets and strokes are gone, so that a search finds these words, and words divided at the end of a line are whole where such a mark had prevented it.
  Real brackets and the numbers of articles, `13)`, stay. All 153 volumes were imported before and after; only these and three with broken codes of letters differ.
- **Ghazali's *Alchemy of Happiness* beside the Persian.** Claud Field's abridgement (1910), read from three scans, stands beside the Persian paragraphs that it renders: 261 passages for 439 of the
  3,355 paragraphs. It takes the place of the copy from Wikisource, which had no introduction and stood alone. Homes's translation from the Turkish is now found with the Persian work, too.
  See [Sources](SOURCES.md#persian-poets-in-english-and-german).

### 61 English translations printed before 1701

- **A new collection** from the Text Creation Partnership's typed books, CC0, 4.7 million words: Booth's Diodorus with its fragments, Holcroft's Procopius and the
  *Secret History*, Zosimus, Herodian, Eunapius, Aelian, Heliodorus, Achilles Tatius, Phalaris, Simplicius on Epictetus, Nemesius, the *Pymander*, Silius,
  five books of the *Thebaid*, Manilius, Ovid's *Fasti*, *Tristia*, *Ex Ponto*, *Ibis* and *Heroides*, Martial, Seneca's *Letters* and *Natural Questions*, Valerius Maximus,
  Velleius, Florus, Justin, Curtius, Vegetius, Frontinus, Solinus, Mela, Salvian, Gregory's *Dialogues*, Bartholomaeus Anglicus, Marsilius, Platina, Ibn Ṭufayl, Ross's Koran, Josippon
  and others. Most stand beside their originals.
- **Numbers were checked** by the names in each chapter. That showed what the headings do not: Martial's poems off by one in eight books, four lives too many in *De viris illustribus*,
  one letter of *Ex Ponto* printed as two, and a thirteenth book of "Martial" that is by the translator and his friends.

### 223 more English translations printed before 1701

- **The collection now has 284 works and 13.3 million words.** New are Holland's Pliny, Livy, Suetonius, *Moralia*, Ammianus and *Cyropaedia*; North's Plutarch, each life by itself; Homer by Chapman
  and by Hobbes; the *Metamorphoses* by Golding and by Sandys, Marlowe's *Amores*, Heywood's *Ars*; Douglas's and Surrey's *Aeneid*, Creech's Lucretius and Horace, May's Lucan, Dryden's Juvenal and Persius,
  the *Ten Tragedies* of Seneca; Hobbes's Thucydides, Grimeston's Polybius, Golding's Caesar, Grenewey's and Savile's Tacitus, Wilson's Demosthenes, Lodge's Josephus; Hanmer's Eusebius,
  Socrates and Evagrius, Watts's *Confessions*, Stapleton's Bede, Boethius by Chaucer and by Preston, Casaubon's Marcus Aurelius, Thomas à Kempis and others.
- **Chapters by comparison.** Holland numbers only some chapters of Suetonius, and Hanmer's Eusebius counts them otherwise than editions of today. A program that compares names, long words and lengths with
  the original found where each one begins. The first Lives had been in lumps of 26 chapters. The *Placita*, Tertullian and, but for one chapter, Bede proved right as they were.
- **Fewer stray marks.** Stars and letters that point to notes that are not there, and strokes that the typists put over the wrong letter, are gone from the first 61 works, too.

### 35 medieval and early modern books in old English translations

- **The collection now has 319 works and 19.3 million words.** New are More's *Utopia* by Robinson, Erasmus' *Folly* by Chaloner, Calvin's *Institutes* by Norton, Luther by Coverdale and Newton;
  Machiavelli's *Prince*, *Discourses*, *Castruccio* and *Florentine Histories*; the *Decameron* of 1620, Tasso by Fairfax and Ariosto by Harington with their stanzas, Castiglione by Hoby,
  Montaigne by Florio, *Don Quixote* by Shelton; Agrippa, Bodin, Lipsius, Grotius, Campanella, Vives; Descartes with Hobbes's objections, Spinoza's *Theological-Political Treatise*, Pascal, Böhme, Harvey;
  Caxton's *Golden Legend*, Trevisa's Higden, Marco Polo, Leo Africanus, Innocent III, Polydore Vergil.
- **Spinoza is one author.** He stood in the library twice, as Baruch and as Benedictus.

## 2026-12-27

- **French manuscript pipeline, *La Coche*, *Livre des esperitz*, *Chanson de Roland*,
  *La Grivoise*, Villard and *Vitae sanctorum*.** Generalized the Porete conversion into
  `tool/wikisource_manuscripts.py`, driven by `tool/wikisource_manuscripts_works.json`:
  proofread-page fetching, page-quality checks, manuscript-template expansion, chaptered
  prose, verse with folio references, page-by-page prose, gallery lists and output digests.
  Reproduces the Porete TEI byte for byte (SHA-256 `8ce862f0…`). Added Marguerite de
  Navarre’s *La Coche* from Chantilly, Musée Condé, Ms 522 (1542): 88 folio sections
  (2r–45v), 1,402 verse lines. Also added the anonymous *Livre des esperitz* from Cambridge,
  Trinity College, MS O.8.29 (mid-15th century): eight page sections; Turold’s *Chanson de
  Roland* from Oxford MS Digby 23 (143 folio sections, mixed Wikisource quality);
  *La Grivoise du temps ou la Charoloise* (1747 manuscript, 610 page sections);
  Villard de Honnecourt’s 66-caption plate list (finding aid only); and a partial Latin
  *Vitae sanctorum* (Clermont MS 149, 11 pages only). Also added *Le langaige du Bresil*
  (BnF fr. 24269, c. 1540), a three-folio French-Tupi vocabulary. Published at `418596a`.

- **Marguerite Porete, *Mirouer des simples ames*.** Added the full Middle French TEI
  (table of contents, opening poem, Prologue and 138 chapters, closing poem) to the
  `wikisource-french` collection, made from the proofread pages of the Chantilly
  manuscript scan on French Wikisource. Tool `tool/porete_tei.py`; published in
  `cstr/crispfolio-sources` at `6e345ad`.

- **Early modern philosophy and theology.** Added the `early-modern-thought` collection
  with 14 public-domain Project Gutenberg works: Montaigne, Descartes (Latin and English),
  Voltaire, La Rochefoucauld, Pascal, Calvin, Newman and Luther.

- **Political philosophy from Project Gutenberg.** Added the `political-philosophy` collection
  with 13 public-domain English texts: Machiavelli, Hobbes, Locke, Adam Smith, Mill, Marx and
  Engels, Paine and Wollstonecraft. Snapshot `tool/political_philosophy_works.json`; PG files
  verbatim with their licence.

- **Bibliothek der Kirchenväter batch.** `tool/import_bkv.py` converts the
  downloaded BKV EPUBs with the same text extraction as the HF aggregation,
  audits translators per item and adds 195 cleared works to `public-domain`
  (197 BKV works in the collection); 59 are held pending (Stegmann, Mitterer,
  Eberhard and missing years). `importBkv` now reads mixed-case `Kapitel`
  headings and spaced page markers (`S. 8 Text`) while leaving `S. 24 f.`
  citations alone. `tool/download_bkv.py` fetches EPUBs with 11-second waits. Published in
  `cstr/crispfolio-sources` at `e0a79e9` (137 new files, 139 BKV works total); a further commit `ae8b9c7` adds the 8 political-philosophy works; `a9fb42f` adds the next BKV batch (172 new files); `805ebda` adds 12 more BKV texts and 5 more political-philosophy works (13 total); `ca67c33` adds the next BKV batch (8 files); `fbc8325` adds the `early-modern-thought` collection (14 works) and 3 more BKV files.

- **Lucian, Dante and the Eddas in German.** 111 works from the German Wikisource, 786,000 words, compared with the prints by its volunteers: all of Lucian, the *Divine Comedy* and Dante's
  Latin works, both Eddas, Einhard, Aphrahat, Isaac of Nineveh, Rabbula, Schiller's Virgil and Euripides. 95 stand beside another version of the work
  ([where they come from](SOURCES.md#ancient-and-medieval-works-in-german-wikisource)).
- **The Apostolic Fathers, Minucius Felix, Irenaeus, Clement, Tertullian, Origen, Cyprian, Lactantius, Hilary, Eusebius, Epiphanius, Athanasius, Cyril of Jerusalem, Macarius of Egypt, Basil, Gregory of Nazianzus, Gregory of Nyssa, Chrysostom, Ambrose, Jerome, Rufinus, Sulpicius Severus, Augustine, Cassian, Cyril of Alexandria, Vincent of Lérins, Theodoret, Salvian, Zeno of Verona, Peter Chrysologus, Leo and other popes, Gregory the Great, John of Damascus, Dionysius the Areopagite, Ephrem and other Syrian poets, the Persian martyrs, and seven old liturgies in German.** 336 works, 8,157,000 words, from [scans of the *Bibliothek der Kirchenväter*](SOURCES.md#church-fathers-in-german-from-scans),
  read by machine and marked so. Chapters and sections stand beside the Latin, Greek and English.
- **Greek words read with Latin letters are put right:** `xal`, `xaX` and `xoi` are `καὶ`, unless Latin words stand beside them. And where a
  program takes one letter for another in a hundred words, such as `κ` for `χ`, it is put right in rarer words, too.
  The Greek of volume 16 part 3 is offered as corrected so: 13,921 words instead of 10,248.
- **Two gaps in the Patrologia Graeca are closed.** Volume 16 has its third part, with the *Philosophumena*, in Greek and Latin, and volume
  17 its Latin: 799,000 words of other scans that the Internet Archive read as Greek, Latin and Hebrew.
- **Greek of more volumes of Migne.** 18, 23, 24, 34, 39, 65, 66, 105, 106, 108, 110, 127, 128, 129, 130, 132, 133, 135, 136, 137, 138, 140, 141, 144, 145, 147, 149, 150, 152, 154, 156, 159, 160, 161 of the Patrologia Graeca are read from the pictures, checked and offered:
  7,874,555 words ([how](GREEK_OCR.md)).
- **GRC-OCR-6**. Updated the catalogue for the rebuilt Greek volumes
  10, 19, 131 and 143 with corrected opening lines.

- **Arabic word review.** [Coverage filters](ARABIC-COVERAGE.md) include
  letters, word endings, OCR and licence tier. Translation and alignment
  have separate thresholds and a command to find the next passage for review.
  The information button beside the vowel source shows letter scores on demand.
  The browser preserves these values when workers add readings to a text.
- **Alignment reuse.** The reader can reopen unchanged word links after a
  restart, exchange saved passage references and flag stale links. A selected
  word in a parallel text can be brought into view at its verified position.
- **Study pane and parallel reading.** Bavli roots follow the Word study
  setting. Native online lookup requires an explicit action under More
  dictionaries. Arabic coverage filters distinguish 410 editions. Word
  scores distinguish translation from alignment and respect manual links.
- **Scans.** [Browser OCR](WEB_OCR.md) loads recognition data on demand.
  Local OCR supports comparing recognizers and exporting saved transcriptions.
- **MED-34a and MED-35.** Verified 114 Wroot TEIs for 57 bilingual works
  and 3,048 matching chunk IDs at `dc2ae49383a88bda77b5db70f6cead340bc9e7cd`
  under CC BY-NC 4.0. Reopened the archived index locally and added chunk
  citations, authorities and backlinks. Verified 23 additional BLB pairs,
  bringing the reader to 237 of 249 candidate records with raw OCR and
  separate ALTO archive references.
- **ARI-02–04 and ARI-07.** Verified a local pack of Peters 1893. The first
  Categories pilot matched 10 of 24 positions exactly. Added chapter
  navigation by column for 45 works with 2,676 verified chapter starts,
  plus edition-aware text and JSON exports.
- **ECC-03.** Verified publication of the [Latin Code of 1917](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/9c82b9d59fbf3613c5984bf73a3037b9a4515cb5/church/cic1917).
  The 2007 transcription covers 2,414 canons in five books and lacks an
  apparatus. Added [1,971 chapter links to Robinson’s Liber extra](CHURCH_SOURCES.md#canon-law-witnesses).
  Offline replay covered 27 packs, including 24 eligible for the store.
- **ECC-04.** Offline replay checked citations and concordance hits in 29
  packs. The [store build](https://github.com/CrispStrobe/CrispFolio/actions/runs/52127532492)
  includes 24 and excludes the three LiLa texts and two Wikisource transcriptions.
- **ECC-07.** The [Trent catalogue](CHURCH_SOURCES.md#trent-in-latin-english-and-french)
  links the decree on saints, relics and images across the Latin sessions,
  Waterworth’s English and Chanut’s French excerpt. Two Tier B additions
  cover 496 Latin passages and nine French paragraphs.
- **ECC-06 and ECC-07.** The [canon index](cic1917/README.md) links 1,839
  Latin quotations in Bachofen and 1,188 English summary sections in
  Woywod. It maps 2,414 Latin–French headings, including displaced headings
  867–869. The French edition remains external.
- **ECC-05.** [Ten Tier A packs](https://github.com/CrispStrobe/CrispFolio/pull/111)
  cover Trent, Vatican I, Leo XIII and confessional texts. The Augsburg
  Confession and Heidelberg Catechism have 157 German–English pairs.
  Editions that divide passages differently retain their own references.
- **Parallel editions.** Wroot citation and authority search supports paging
  through results. Shared editorial addresses constrain sentence suggestions
  in bilingual works, with approximate positions labelled in the reader.

- **DID-05**. [Latin quantity evidence](HEXAMETER.md#latin-quantity-review)
  protects the nine earlier ties. Compared 38,305 verses and 133,797
  prose windows in both modes. Frequency ranking remains opt-in.
- **DID-05**. [Guarded mixed scanning](HEXAMETER.md#guarded-latin-holdout-and-runtime)
  gained 55 exact schemes on 4,560 new lines. Sharing the search preserved
  the full output across 22,990 verses and all earlier prose counts.

- **DID-05**. [Editorial quantity hints](HEXAMETER.md#latin-quantity-review)
  protect nine earlier ties. [Optional learned votes](HEXAMETER.md#latin-author-holdout-and-mixed-screening)
  recovered 133 ordinary and 126 mixed exact scans on 10,459 Latin lines.
  Mixed screening removed 98 matches and added none on 155,761 prose windows.

- **The Apostolic Fathers and Justin in German.** Nine works, 105,000 words, proofread, beside their Greek originals: First and Second Clement, Ignatius, Hermas, Justin's Apologies, Tatian, Aristides and Diognetus. See [Sources](SOURCES.md#church-fathers-in-german).

- **Plato, Homer, Plutarch and the Qur'an in French.** 226 works from the French Wikisource, 6 million words, all compared with the prints by its volunteers: Plato, Aristotle, Xenophon, Herodotus, Plutarch's *Lives*,
  Homer, the dramatists, Plotinus, Galen, Virgil, Ovid, Horace, Lucretius, Tacitus, Ibn Battuta, the *Rigveda*, the *Edda*. 210 stand beside the original
  ([where they come from](SOURCES.md#ancient-and-medieval-works-in-french-wikisource)).
- **DID-05 follow-up.**
  [Optional learned votes](HEXAMETER.md#learned-latin-quantities)
  recovered 41 ordinary and 37 mixed readings on 2,493 additional Latin
  verses. Mixed acceptance fell by 72 on 133,797 prose windows.

- **Greek plays, Ghazali, the *Kalevala* and the *Heimskringla* in English.** 51 more works from Wikisource, 1 million words: Aristophanes' eleven comedies, all seven tragedies of
  Sophocles in Plumptre's verse and of Aeschylus in Swanwick's, four of Aeschylus in Morshead's, fifteen of Euripides in Way's, Hanno's voyage and the *Periplus of the Erythraean Sea*,
  al-Ghazali's *Confessions* beside the Arabic and his *Alchemy of Happiness* twice. 47 stand beside the original
  ([where they come from](SOURCES.md#ancient-and-medieval-works-in-english-wikisource)).
- **Ancient and medieval works in English from Wikisource.** 67 older translations, 1.8 million words: MacKenna's Plotinus (*Enneads* I–V), Taylor's Proclus and Iamblichus,
  Julian's speeches and letters, Dryden's and Conington's Virgil, Horace's *Satires* and *Epistles*, Juvenal, Seneca's ten tragedies, Yonge's Cicero, Myers's Pindar,
  Arrian's *Anabasis*, Dionysius the Areopagite, Geoffrey of Monmouth, the *Gesta Romanorum*. 57 of them stand beside the original
  ([where they come from](SOURCES.md#ancient-and-medieval-works-in-english-wikisource)).
- **Early Christian and Jewish writings in English.** 127 older translations, 4 million words by 71 authors or under their titles: Enoch, Jubilees and the other pseudepigrapha of
  Charles's circle, the *Odes of Solomon*, apocryphal acts, the *Didascalia* and other church orders, the liturgies of the East, the *Lausiac History* and the *Sayings of the Fathers*,
  chronicles from Joshua the Stylite to John of Nikiu, Gildas and Patrick. Many come from Syriac, Coptic and Ethiopic. Where we have the original, they stand beside it
  ([where they come from](SOURCES.md#early-christian-and-jewish-writings-in-english)).
- **How a translation renders a word.** In the word pane, *Its counterparts throughout the text* counts them: in Migne's volume 126 `λόγος` is mostly
  *verbum*, *sermo* or *ratio*. A tap shows the places. It works for every pair of texts whose words are linked; `folio renderings` does the
  same. Greek and Latin words are known without their endings now, which links more of them, and the pairs come from 24 volumes.
- **Words of the Greek and the Latin Migne belong together.** With both languages of a volume side by side, a tap on a word shows its
  counterpart, word by word has the Latin under the Greek, and the lines stand beside their translation to about two words instead of
  six or seven ([how, and how well](DESIGN.md#places-of-prints-and-manuscripts)). Nothing has to be prepared for it.
- **The Latin of 98 more volumes of the Patrologia Graeca,** 32 million words, stands beside the Greek of clement315 and under the authors of
  the works. Of a few volumes there is no legible scan ([which](SOURCES.md)).
- **Who translated what, as a file.** The dataset has `catalog/translations.jsonl`: 4,612 translations, 3,033 of them with a name.
- **The beginnings of books in Migne.** Where a book begins below a page of contents, its first lines stand in two columns that nobody looked for, so
  Greek and Latin ran into each other. 1,759 such lines are found now in 39 volumes, by the place of the columns on the pages around.
- **Greek of six more volumes.** 10, 19, 40, 131, 142 and 143 are read, checked and offered, 1.1 million words. Apostrophes, words broken at the end of a
  line and lines read twice come out right now ([how](GREEK_OCR.md#what-becomes-of-it)).
- **The Church Fathers in English.** Of the works of the Fathers only three had a translation. Now 372 works by over seventy authors, 13.5 million
  words, stand in the catalogue in the translations of Schaff's *Ante-Nicene* and *Nicene and Post-Nicene Fathers*: Augustine from the
  *Confessions* to the sermons on the Psalms, Chrysostom's homilies, Jerome's letters, Tertullian, Origen, Ephrem and Aphrahat. 277 of them stand beside the Greek, Latin or
  Syriac by the same numbers, for `tool/fathers_tei.py` gives them the sections of the originals where the translators count otherwise
  ([what it leaves out](SOURCES.md#church-fathers-in-english)). Works that Migne prints without an author, such as the *Apostolic Constitutions* and the
  *Testaments of the Twelve Patriarchs*, stand with their other editions now. 364 works name their translators, 93 people from
  Marcus Dods to William Whiston, as the volumes do.
- **Who translated it.** Every translation in the catalogue is looked up for its translator, and between the language and the source stands
  the name: *English*, *Benjamin Jowett*, *Perseus*. 2,082 texts name one of 393 people, each in one spelling. 74 are
  old versions whose makers nobody knows, and 143 come from sources that do not say, which the app says as well. Search finds
  translators, in the app and with `folio corpus` and `folio works`, and a pack made from now on has the field `translator`
  ([how](DESIGN.md#who-translated-a-text)).
- **The Latin of the Patrologia Graeca under the works that it translates.** 59 volumes were offered as volumes only. Now 338 works in them,
  from Hippolytus to Bessarion, stand under their authors, and open where they begin; 123 name their translator, as the volume does. Single Greek
  works (`patrologia-graeca-works`) can have the Latin columns beside them, as whole volumes could. The Greek files of
  volume 87, part 2, count the columns from 22; now they have Migne's numbers, from 1545.
- Added [16 church history and historical law editions and excerpts](CHURCH_SOURCES.md)
  in five languages, with pinned sources and checksums.
- Volumes sharing a commentary archive use the same mirror worker, so one
  volume cannot interrupt another volume’s checksum verification.

- Bundled Noto Sans Thai for Thai Bible titles and reading, including offline.

- Added optional CrispTashkeel for Arabic vowel marks. Its output has
  no calibrated percentage. Reading aids and selected words name the
  source inline and put technical details behind the information button.

- Drey proofreading connects scan pages, the diplomatic transcription
  and reading paragraphs. Restoring a correction creates a new draft.

- ARI-01 and ARI-03 corrected edition metadata and added [projections of
  Bekker line positions](ARISTOTLE_EDITIONS.md) with explicit uncertainty.
  Lexicon queries can filter by author and sort by headword or frequency.
- BIB-09 added a cross-edition concordance to the CLI and MCP.
- Desktop and CLI users can scan vocalized Arabic verse with Crisp Arud.
  [Blind review sheets](nlp-review-panels.md) support independent POS checks.

- **Jewish law, responsa, thought and mysticism, and commentaries on the Mishnah: 448 texts, 102 million words.** Five collections
  from Sefaria: the Rif and the Rosh, the Tur with *Beit Yosef*, the commentaries on the Shulchan Arukh, responsa from the
  Geonim to the Chatam Sofer, *Sefer HaIkkarim*, the *Shelah*, Vital, Cordovero, and the masters of Hasidism
  ([which, and by what rules](SOURCES.md#jewish-law-thought-and-mysticism-and-the-mishnah-from-sefaria)). Eighteen commentaries,
  from Maimonides and Bartenura on, stand beside the Mishnah.
- **Commentaries beside the Jerusalem Talmud: *Penei Moshe*, *Korban HaEdah*, Ridbaz, the Vilna Gaon and nine more.** 308 texts, 5.7
  million words, from the edition of Piotrków. Each comment stands at the line that it explains.
- **Texts of Sefaria keep their footnotes.** The import dropped them without a word: in *Akeidat Yitzchak*
  230,000 of 1.2 million words. Now they are notes at their words. Words in small letters stay, too, where they are no numbers; lines begin
  where the edition begins them, and parts with names have their Hebrew headings.
- **Persian literature.** The catalogue had the first book of Rumi's *Masnavi* and no other Persian work. Now it has 110 by 46
  authors, 8.8 million words: the *Shahnameh*, all six books of the *Masnavi*, the divans of Hafez, Rumi and Saeb, Nezami, Attar, Saadi's
  *Bustan*, *Kalileh va Demneh*. They come from the [Persian Digital Library](SOURCES.md#persian-digital-library), whose files have codes for chapters and,
  in prose, sections in the order 1, 10, 11, 2. Here they have titles, their own order and places as readers cite them, such as
  `ghazal.22.3`. The authors are found under their Persian names and the usual English ones.
- **1,281 more Hebrew works of Project Ben-Yehuda, 9.4 million words.** The collection `ben-yehuda-classics` has authors who
  died by 1925: Smolenskin, Krochmal, Schulman, Fuenn, Milton and Shakespeare in Hebrew, Leon Modena, and poems by Abraham ibn Ezra.
  Short works stand together, a text for each author. [Which, and what is left out](SOURCES.md#authors-of-project-ben-yehuda-who-died-by-1925):
  of the medieval poets almost all, since the dump has them after modern editions. A note number between two words no longer joins them.
- **Points for the Hebrew of the Haskalah: the rules stay first.** On 20 pointed works of Project Ben-Yehuda the rules with the
  rabbinic model have 78 to 81 % of the words right, the model for modern Hebrew 64 to 66 %, fewer than no model
  ([measurements](DESIGN.md#points-for-the-hebrew-of-the-haskalah)).

- Arabic–Latin parallel previews offer optional lexical cues at a selected
  occurrence. [Tests on reviewed paragraphs](alcorpus-chapters.md#reader-retrieval-check)
  found the target in the first two results for all 17 Arabic queries.

- MED-24, MED-27 and MED-28 added 121 verified Reichenau OCR and ALTO
  pairs, eight Berlin manuscript excerpts and eleven SCTA licence groups.

- Restricted Tanzil and Bubenheim editions offer a verified local JSON import.
  Corpus downloads remain disabled. All 6,236 verses in each file were compared
  with the imported passages and the Tanzil source notice was retained.

- [Arabic tafsīr](tafsir.md) groups 29 indexed commentaries and 21 studies.
  Readers can compare overlapping passages at a verse and open the sources
  in context. The store edition filters each download by licence.

- Reading aids, passage details and word details each remember section order,
  visibility and default expansion. Suggested Arabic analyses start collapsed.
  Installing or replacing a dictionary refreshes the selected word. Lane’s
  opening form stays with the first sentence and Lisān articles can be
  translated on request without saving a second dictionary.
- Vocalization labels name the source. The information button opens source
  details, license, model identifiers and the applicable benchmark. Translation
  choices expose download URLs and distinguish device limitations.
- Word-by-word reading uses the selected parallel edition. Embedded glosses
  require a separate choice per edition. The alignment dialog offers statistical
  links, two awesome-align extractions and five SimAlign methods. Added a
  SHA-256-pinned multilingual BERT encoder and a sentence model selector for
  texts with different divisions. Tested all seven neural settings on the
  same five-word German–English example. Other language pairs using this
  encoder remain experimental outside its training pairs.
- Documentary TEI imports keep the facsimile and line coordinates. The scan
  viewer has zoom, fit, full-screen and source controls. Remote scans open
  on request. Checked all four Leipzig witnesses against the pinned files.

- The desktop reader and pasted-text inspector remember a separate
  [CrispNLP model](crispnlp.md) per language. The twelve choices across five
  languages include four distilled taggers and the continued Arabic model. Downloads require a separate
  action. Edition tags are shown only for complete matching word spans.
- [Arabic passage checks](READING_BENCHMARKS.md#arabic-passage-predictions)
  covered 26 verses and 184 written words with three models. Optional analysis
  without vowel marks restores the original spelling and UTF-8 byte ranges.
- The Hadith browser groups 19 vocalized, four partly vocalized and nine
  unvocalized editions.
  The store filter applies per edition. The first five volumes of
  al-Ṭūsī’s *Tahḏīb al-aḥkām* contain 7,008 reports. The first three books of
  *al-Kāfī* I, books 2–4 of volume II, *Kāmil al-ziyārāt* and both volumes
  of *ʿUyūn aḫbār al-Riḍā* are also available.
- BIB-06/07 added [21 historical witness selections](BIBLICAL_APOCRYPHA.md)
  under Apocrypha and pseudepigrapha with German and French catalogue labels.
- Drey’s 1819 edition is available as a reading text and diplomatic transcript.
  The Arabic–Latin reader links open reviewed chapter ranges across editions.
- MED-24 and MED-27 added 93 verified BLB OCR witnesses and the four
  Leipzig excerpts. Local import checks covered Bonaventure BLB 7621173
  and all 51 Leipzig surfaces. The [follow-up review](MEDIEVAL_ETEXTS.md)
  covers 249 Reichenau records, eight Berlin excerpts and ten SCTA works.
  The reader excludes the two full Plaoul texts with mixed permissions.
- The [offline Latin passage finder](alcorpus-chapters.md) checks four
  pinned XML files and accounts for merged and reordered chapters of Ibn
  Sīnā. The ten retrieval checks passed on the actual source editions.
- **The signs of prints before 1500.** “Write out abbreviations” knew strokes over letters only, and passed over every word with
  `ꝑ`, `ꝰ`, `ꝫ`, `ꝙ` or a long `ſ`, or lost the sign: `dicit̉` became *dicit*. In the Reichenau prints it wrote out half of the words with a sign, and
  57 to 77 % of them were right. Now it writes out 99 %, and 85 to 94 % are right, so that *quibus*, *propter* and *dominus* are found where
  `qͥbꝰ`, `ꝓpt̓` and `dn̄s` stand ([measurements](DESIGN.md)). `⁊` is a word now, and is found as *et*.
- **What came in this week, beside what was there.** Galen, Aristotle, Alexander, Ptolemy and Archimedes have their Arabic
  and Latin versions from the Arabic and Latin Corpus in the same place as the Greek: 36 texts. The Latin *De accidenti et morbo* is
  four books of Galen in one, and stands under each. *De utilitate pulsus*, which the corpus calls *On the Use of Breathing*, is his
  book on the pulse. The Reichenau prints stood under "Reichenau (collection)", with titles such as *Hec est noua queda[m]*. The
  first pages say who wrote them and what they are (`tool/blb_prints.txt`): Ulrich Molitor on witches, Vespucci's *Mundus novus* in Latin and German,
  Trithemius, Tortelli, Gregory the Great. They have a language now, too, and with it dictionaries. Sixteen authors who had two names have one,
  among them al-Ghazali, Peter Lombard and Innocent III, but not Gaudentius of Brescia and Gaudenzio da Brescia, who are two.
  Thirty commentaries and studies whose title names the Qur'an stood among its editions. They stand under their authors now, and seven
  Greek pseudepigrapha, such as the *Letter of Aristeas* and the *Testament of Abraham*, stand with their other editions.
- **More commentaries beside the Talmud: Ramban, Ritva, Rabbeinu Chananel, Tosafot Rid, Maharsha and others.** The collection
  `talmud-novellae` has 140 texts with 5.3 million words ([which](SOURCES.md)). Their files only say the page. Now the import finds
  the line by the words that each comment quotes: on 148,338 comments of Rashi, Tosafot, Rashbam and Mefaresh, whose lines are
  known, 95 to 96 % were right ([how](DESIGN.md#commentaries-on-the-lines-of-the-talmud)). The text says that a program did it.
- **FD-30, FD-32: one better model for all older Hebrew.** `marks-rabbinic-hebrew` is now its third version. On six works that
  it has not learnt from, 80.5 instead of 79.3 % of the words come out right, and 82.5 instead of 82.1 % with the rules. On five
  books of the Bible it has 77.8 %, the older model 76.5 %, so it is now offered for the Bible, too, and `marks-older-hebrew`
  no more. Whoever has that keeps it; whoever has the second version keeps it until `folio get marks-rabbinic-hebrew`
  replaces it. [Measurements](DESIGN.md#points-and-accents).
- **Councils and liturgy, after Migne** (`migne-councils`): 47 Latin works, 1.46 million words. The Spanish collection of 73 councils and 103 decretals, where each canon is
  found by the number of its council; Quesnel's *Codex canonum*, Irish canons, the *Liber diurnus*, formularies and rules for monks; the Mozarabic missal and breviary by feasts, with
  psalter and hymns; the *Ordines Romani*, the *Missa Illyrica* and the prayers of Grimald ([SOURCES.md](SOURCES.md#councils-and-liturgy-latin-wikisource)).
- The importer knows headings that begin with a Roman number (`XLVI CONCILIUM TOLETANUM`, `CAP. II. De Dominica`), titles in any letters (`!lines Ymnus`), and headings
  after the page of an old edition (`146 FERIA QUARTA`). The older works stay as they were.
- **69 more works after Migne**, 1.05 million words. Under Bede's name the works on time, numbers, music and the heavens, the commentaries on Genesis to Kings, Matthew and John, his
  hymns and prayers; the homilies through the year of Paul the Deacon, with his letters and poems; Festus; Alcuin on the liturgy, Adso on the Antichrist, Theodore's penitential and Eriugena's *Ambigua*
  ([SOURCES.md](SOURCES.md#latin-church-fathers-latin-wikisource)). Doubtful works say so in the title. One page had nonsense words in its newest versions; we take an earlier one.
- **Bede's homilies and 12 more works after Migne from mended pages**, 498,000 words. An automatic translation had turned part of their Latin on Wikisource into
  Italian and dropped sentences. We compared the pages with scans of the volumes and restored about 9,100 words and 78 sentences
  ([SOURCES.md](SOURCES.md#mended-pages)): Bede, Jonas of Orléans, Hilduin on St Dionysius, six works of Rabanus Maurus and one of Agobard.
  No version in the history of these pages is undamaged. But one of Boethius' *In Categorias* stood under another title, and is now here too (58,000 words).
- The importer reads columns like `[159A]` and headings like `[03]`. Six works (Milo, Widukind, Autpert's *Vita Paldonis*, Cassiodorus' *Complexiones*, Sulpicius' *Dialogi*
  and a *Liber de computo*) had an invisible control character in their text, which is gone.
- **Eriugena's commentary on the *Celestial Hierarchy* and the poems of Theodulf of Orléans** (74,000 words) come from mended pages too, where some 1,800 words were wrong. Theodulf's
  page had up to a dozen verses on one line; they stand on lines of their own again.
- **The commentary on all 150 Psalms under Bede's name** (354,000 words), after Migne, by psalm, part and paragraph.
- **Candidus *De passione* and Dhuoda's *Liber manualis* had the same faults here**, unnoticed. They are replaced. Whoever has them keeps
  the damaged text until `folio get` replaces it.
- **The states of a text.** Manuscripts, their correctors, the stages of a draft and the readings of scholars now have one common
  model ([DESIGN.md](DESIGN.md#states-of-a-text)). From an edition with an apparatus we can give the text of each of its witnesses, and say for
  every word how we know it. `folio states` shows them.
- **TEI files keep their whole apparatus.** The importer had dropped grouped readings, hands, causes, stages and the list of witnesses, and had taken a
  separate apparatus for a text of its own. It wrote words that an author had struck out into the text of a draft (`sourceDoc`), and joined words that are
  marked one by one without blanks. The scholastic archive (SCTA) has the readings of the other witnesses. Transcripts from Münster have
  the corrections at their words, and verses that only a corrector has, such as Mark 1:33 in Sinaiticus.
- In the SBL apparatus, a variant of a word that a verse has more than once goes to the next one, not to the first again.
- **What we changed in the damaged pages of Migne** can be seen in the 18 texts that we made of them: 8,558 places show below their passage what
  Wikisource has there, and `folio states <text> --state=Wikisource --ref=…` gives the passage as it was. Compared with the old pages, word for word, nothing differs
  but headings. The published lists of changes had left out some at the edges of pages and those of capitals only, 287 in all; now they are complete
  ([SOURCES.md](SOURCES.md#mended-pages)). Five slips in the mended pages are corrected, such as `in'omnibus`.
- **Read a manuscript beside its edition.** In the menu of texts to compare with, *Manuscripts, hands and stages…* lists those of which an edition tells. Each can stand beside
  it as a text of its own, several in columns, and be collated. Colour shows where it differs, grey where the edition does not say what it has. Below a passage stand
  all its texts, each with those that have it, and the readings from Münster are put together to whole verses in the same way
  ([how](DESIGN.md#states-of-a-text)). Tested against 52 transcripts from Münster: 48 agree as far as the apparatus tells.
- **Make an apparatus.** *Add a reading of a witness…* below a word writes down what manuscripts have there. On the page that compares two texts, *Take over as a
  witness…* makes one of a whole transcript, with all its differences. `folio reading` and `folio witness` do the same. What the edition says
  stays as it is, and a new download of the text keeps what the reader added ([how](DESIGN.md#states-of-a-text)).
- **The TEI export has the whole apparatus**: witnesses with their hands, stages, readings, gaps, remarks, and which reading arose from which. Read in again, every witness
  has the same text in every passage. Before, the export had left out all variant readings.
- **How the witnesses are related.** *Manuscripts, hands and stages…* → *How they are related…* shows a family tree of the witnesses of an edition, the nearest kin of each, and
  the changes that were made more than once. `folio family` does the same. It follows the method of the great edition of the New Testament, which allows for scribes
  who mixed their copies. In 3 John, 1739 stands with 1881, 2298 and 323, and the Byzantine manuscripts stand together ([how](DESIGN.md#states-of-a-text)).
- **Say which reading is the older one.** Most editions do not. *Order of the readings…*, below a passage and in the family, asks for each reading from which other one it
  arose; `folio arose` does the same. The family follows this judgement, and the TEI export has it.
- **Import a collation.** A table with a column for each manuscript, from Excel, LibreOffice or as CSV, or the result of CollateX, becomes a text with all readings of all
  witnesses. If a cell holds a whole verse, its words are put side by side first ([how](DESIGN.md#collations)). Spreadsheets with a text and its translations can be
  opened too.
- **Manuscripts that have only a part of a text.** Where an edition says that a manuscript begins, breaks off or has a gap, it no longer has the words of the edition there. In
  the *Bucolica* of Calpurnius Siculus this concerns six witnesses, among them two collections of excerpts. Verses that an editor strikes out, as at the end of *Iphigenia in Aulis*, stay in the
  text in a lighter colour. Words that were moved have both orders. In the texts of the Online Critical Pseudepigrapha it is recorded which manuscripts agree
  with the text ([how](DESIGN.md#states-of-a-text)).
- **Lines beside groups of lines.** Prose translations of poems number only every fifth line or so. Line 37 now stands beside the part that begins with 35, in Homer, Pindar, the Greek
  and Roman plays, Vergil, Horace and Ovid, also where the numbers stand within a long paragraph. Before, most lines had nothing beside them, or the
  sentences had to be matched by a program first ([how](DESIGN.md#translations)).

## 2026-12-26

- Documentary TEI imports retain folio and line references, both pages of a
  spread and the source canvas. The [terminology pilot](alcorpus-terms.md)
  links twelve Arabic–Latin heading pairs to 24 passages.
- [Historical OCR checks](HISTORICAL_OCR_BATCH.md) flag pagination gaps,
  compare draft and reviewed stages and verify long s on Fraktur pages.
  A nested review is accepted only when the root review field is absent.
- The [Arabic grammar witness](ARABIC_WIKISOURCE_AJURRUMIYYA.md) has
  per-page token digests and an explicit flag for the uncorrected page.
  The chapter audit retains partial results and reports incomplete coverage.

- Integrated the reader with the catalogue, import, OCR and language tools.
  Publication and screening jobs added in this integration run manually.
- **Study across editions.** Words offers matching editions with supplied
  lemmas or a supported local model. The selected edition keeps its own
  references and credits. Bible dictionaries open directly to a scoped lookup.
  The source browser includes the Talmud commentaries and Mishneh Torah.
- **Local study tools.** The desktop reader identifies the prediction model and
  explains unclassified words. Fixed the macOS CLI pipe at end of input.
  An optional desktop build stages the helper next to the executable.
  On macOS an ad hoc signed sandboxed test host launched the signed helper
  and received Latin tags through a pipe.
  Tested Arabic, Ancient Greek, Hebrew, Latin and Persian with real weights,
  including the optional Greek and Hebrew variants. On a vocalized Arabic
  sample all four words received X. Supplied morphology remains separate.
- **Range search.** Shared-word and semantic searches use the selected span.
  A native CrispEmbed check on macOS indexed five passages and retrieved a
  related third passage from a two-passage query. The [live tests](crispnlp.md#verification)
  run explicitly outside routine CI.
- **Biblical sources.** Added row-level Greek variant evidence, checked the
  source counts and coverage, and exercised archive installation safeguards.
  The [coverage audit](BIBLICAL_COVERAGE.md) records the six historical
  dictionaries and their source restrictions.
- **Historical works.** The [OpenITI readings](OPENITI_READINGS.md) and
  [transmission records](TRANSMISSION.md) extend the historical inventory.
  The latter includes seven editions, work links and 726 candidate chapter
  links. The offline research tools provide script display, OCR anchors and
  proposed evaluation holdouts. The inventory test covers 147 original records.
- The [Arabic and Latin Corpus](ALCORPUS.md) includes 53 Arabic and 156
  Latin editions, reviewed work groupings, an offline audit and a pilot
  count of supplied marks in 21 Arabic editions. The first [vocalized
  Arabic release](ARABIC_VOCALIZED.md) includes the Hadith API and ClArTTS.
- The [medieval TEI revision](MEDIEVAL_ETEXTS.md#med-2427-publication-and-reader)
  includes Hus, 16 Latin Text Archive editions and 33 critical and diplomatic
  Gracilis texts. The reader retains the distribution tier of each source.
- **Historical OCR.** Added two-pass OCR and review to Proofread, the
  `transcribe` command and the batch tool, with resumable results, TEI and
  ALTO export. Drey 1819 printed pages 100–149 correspond to scan leaves
  109–158. The initial run identified 15 pages with normalized long s and
  two incomplete reviews. After parser and prompt fixes, all 50 pages passed
  validation, with 1,541 lines, 3,053 occurrences of ſ and 9,716 words.

- **Word search.** Readers build a query from the selected word’s available
  layers. Conditions can apply to one token or anywhere in the passage.
  The book or sura filter applies to the results, counts and statistics.
- **Reading across verses.** The study pane remembers a task per edition.
  In a range, Words moves one verse at a time and returns to the inspected
  verse after a lookup. Notes shows editable personal notes for the range.
  The chapter browser follows one source across chapters. Its reference
  filter can use reader or source numbering while preserving source links.
- **Export from Words.** The Markdown study can include one row per token
  with lemma, root, parsing, source tags, segment addresses and uncertainty
  markers where available. Personal annotations stay out of both exports.
- **Quran morphology.** The [local importer](#local-quran-morphology)
  checks both source notices, verse and segment sequences and totals. The
  separate edition retains raw analysis, silent suffixes and original
  addresses for 128,219 segments in 77,429 words across 6,236 ayahs. A
  shortcut opens the same ayah in parallel without assuming word alignment.
  Native single-file imports of at least 1 MiB and explicit morphology
  imports run in a worker isolate using only shelf metadata and file inputs.
- **Root estimates.** The [evaluation](READING_BENCHMARKS.md#quran-root-estimates)
  counted 28,040 matches and 21,928 misses among 49,968 supplied word–root
  pairs. It reports conflicting predictions separately from predictions on
  unannotated words. The reader identifies estimates and warns about weak
  roots and attached particles.

- **Source selection.** The scripture browser groups editions by language and
  filters by source, language and download status. Installed commentaries open
  directly. Starred editions and commentaries come first within their groups,
  followed by sources in the text and reader languages. Preferences survive a
  restart. Removing a work clears its preference and recent entry.
- **Reading workflow.** Compare opens a parallel reader at the current reference.
  Find editions and Find commentaries open the relevant library group. Adding
  or removing a source refreshes the study pane. Back to passage restores the
  previous study task after word analysis. Concordances now show counts by book
  or sura and let readers switch directly between sections.
- **Chapter notes.** Reading aids group embedded notes with commentaries.
  A chapter browser combines installed sources and edition notes, retains
  source numbering, filters by text or reference and opens the cited text.
  Bible commentary lookups reuse reference bounds for the lifetime of a pack.
- **Local tafsir.** The [file importer](#local-quran-commentary)
  validates single ayahs and inclusive ranges within a sura. Overlapping
  entries appear once per passage. Shared links can name a commentary.
  Markdown study exports cover both scriptures and credit embedded notes
  such as the Glossa ordinaria. Personal marks stay private.

- **Quran concordance.** Arabic word details link to matching roots and lemmas
  where the edition supplies them. Lemma matches preserve vowels. Editions
  without root data offer a separate estimate. Recognized dictionary headwords
  have their own results. Readers can filter by sura, form and available parsing,
  open an occurrence and export the match method with its context.

- **Texts and downloads.** Browse opens scriptures by type, then collections and
  other sources. The library lists up to five recent texts ahead of the remaining
  downloads and groups dictionaries and notes by language or reference system.
  Browse folds on screens under 720 logical pixels tall.
- **Bible and Quran study.** The side pane follows settled scroll positions and
  navigation. Pinning a passage or choosing a word or range holds the selection.
  Readers can focus on words, comparisons, notes, readings or related passages.
  The phone sheet uses the same task choices. Parallel editions support inspection
  and search. Quran comparison checks each reference and rejects incomplete ranges.
  Chapter notes expose the Vulgate’s embedded Glossa before verse selection.
  Study notes identify the edition and keep personal notes separate.
- **Reader verification.** Controller, reference, localization and widget checks
  covered pinning, scrolling, phone layouts, Hebrew numbering and commentary links.
  [Full-text tests](../app/test/study_live.dart) matched all 6,236 references
  in the Arabic text and Pickthall translation, opened Quran 2:255 and John 3:16,
  and checked the same Genesis gloss in chapter and verse views. With the local
  files listed in the test, run from `app/` using
  `flutter test --no-pub -j 1 --dart-define=STUDY_FIXTURES=/path/to/files test/study_live.dart`.
- **Local language analysis.** The desktop reader and `folio nlp` can analyze Arabic, Ancient Greek, Hebrew, Persian and Latin. Pasted text also works without a book. The reader keeps predictions separate from edited readings. The CLI exposes the reader's word inspection, verse scanning and CAMeL ranking through `inspect`, `metre` and `word --readings`. See [model setup and limitations](crispnlp.md).

- **The MGH beside the other editions.** 33 volumes of openMGH now stand under each of the 155 works that they hold, too, 136 of them with the
  page where it begins: Paul the Deacon's *Historia Langobardorum* and Erchempert in the *Scriptores rerum Langobardicarum*, the lives by
  Alcuin and Walahfrid in the *Passiones*, all of Claudian, Ausonius and Ennodius. Found by comparing the words of all volumes with those of 3,700
  Latin texts, not by their titles. 20 volumes with one main work are editions of it, such as Einhard's *Vita Caroli Magni*, and eleven authors who stood there
  under two names, `Hincmarus Remensis` and `Hincmar of Reims`, have one.
- **The volumes of the MGH can be cited.** All 153 of openMGH were divided only by their books, so that Thietmar's chronicle was one
  passage of 140,000 words. Now each page is one, as everybody cites them: `55`, and `55.2` where a second part begins on it, with
  the works in a volume as headings. The 13 volumes of charters go by the numbers of these, `5` or `Lo_II.5`, with the date in the
  heading, which was left out before. Where the edition only records a lost charter, the import says so. Words divided at the end
  of a line were two in 180,000 places (`quo- modo`), and no search found them. They are one now, but for 59 that the source has wrong.
  18 volumes, all charters among them, and six of the School of Salamanca counted as texts in several languages, and so had no dictionary
  and no forms of words. They are Latin or Spanish texts now.
- **Whom Athenaeus quotes.** In the *Deipnosophistae*, 2,635 of the 3,107 set-off quotations in Kaibel's edition, and 2,507 of 3,053 in
  Gulick's, now know who wrote them (`athenaeus_quotes.dart`): 195 authors. `speaker:Alexis ιχθυς` finds only verses of Alexis, and
  about thirty poets who had no text here, such as Archestratus, Hermesianax and Strattis, stand among the authors with the
  place of their first verses (*Apud Athenaeum*). The names are those that Athenaeus gives before a quotation. Where Kaibel refers to a page of
  Kock's comic fragments, the name was right in 96 of 100, and there the page decides; the others were read through where no
  reference confirms them, and wherever a second name stands near. Where he doubts, `Antiphanes or Alexis`, nobody is named, and the words count as those of Athenaeus.
- **Who speaks in plays and dialogues.** 296 texts from Perseus say it at each turn: Aeschylus, Sophocles, Euripides, Aristophanes,
  Plautus, Terence, Seneca, Cicero, Plato and Lucian, many in English, too. The import now keeps it in the layer `speaker`, at every
  word, and so `speaker:Σωκράτης αρετη` finds only what Socrates says himself, even in a section where Meno answers him.
  One person has one spelling (`PSEVDOLVS`, `Psevdolvs`), and `Clyt.` is Clytemestra if no other name begins so. Where Seneca's scenes
  begin with all who are in them, nobody is named for the first speech; and if only one speaks, as in the *Republic*, there is
  no layer. Text, references and notes of 587 files are the same as before. Texts that are here already have it once they are fetched again.
- **Rashi, the Tosafists and Rashbam beside the Talmud, and the Mishneh Torah.** Two collections from Sefaria:
  `talmud-commentaries` has 77 texts with 4.9 million words, `mishneh-torah` fifteen with 770,000 ([which files](SOURCES.md)).
  What a commentary says on a line has the number of the line. So the app shows it under the line, puts it beside
  the tractate, and offers it with the aids of each tractate. In the command line, the study notes take a text:
  `folio notes 2a.1 --text sefaria.bavli.berakhot`. `explains` (`work_identity.dart`) says which commentary belongs to which text.
  [How well the lines fit](DESIGN.md#commentaries-on-the-lines-of-the-talmud).
- **Migne's Latin beside his Greek.** A volume of the Patrologia Graeca in Greek and the same one in Latin can be read
  side by side or line by line at once, in the app (which offers the other volume for download), with
  `folio read pg.124 "PG 124, 501 B" --with=migne-graeca.124` and in MCP. Possible for 17 volumes now, and for each whose Greek is read.
- **The columns of Migne for the Patrologia Graeca as Calfa and GREgORI analysed it.** Their text is cited by page and
  line of a scan. `calfaColumns` (`matched_pages.dart`) finds the columns and the letters A to D by another scan of
  the same volume, although its Greek is illegible: the words are as long there as here. In 30 volumes it finds
  17,448 columns and 47,352 letters. In ten of them, 4,809 beginnings of columns could be compared with an independent
  reading: 95 % are within eight words. `importCalfa` takes them as marks.
  The 30 packs are in `cstr/crispfolio-sources`, volumes 42 and 107 among them for the first time.
- **A program that reads the Greek of the scans** whose Greek is illegible in the Internet Archive’s text
  ([how](DESIGN.md#greek-that-the-archive-could-not-read)): `tool/read_greek.py`, with a model for polytonic Greek
  under CC BY 4.0. On lines that people have checked 2 to 3 % of the letters are wrong, accents included. It runs on Kaggle, Colab
  and a Mac as well ([how](GREEK_OCR.md)), goes on after a stop, and first checks on a known page whether the machine reads right.
  Volume 142 is read: 330,362 words with columns and letters. The Hexapla in volume 15 cannot be read this way. The other 39 are open.
- **146 new works after Migne stand with their other editions.** 33 of those that came last were here already under another
  title: *De gestis Langobardorum* and *Historia Langobardorum*, *Thesaurus* and *Excerpta* of Eugippius, the *Vita Caroli* and
  a Latin text called "Life of Charlemagne". Each pair was compared word by word, and the new ones with all other Latin texts:
  twelve commentaries on Paul of the Ambrosiaster stood under Ambrose as well, and John the Deacon's life of Gregory the Great
  under Gregory. `textAuthors` says who wrote such a text; the text itself still shows what its edition says.
- **The poets of the *Anthologia Graeca*.** Its five volumes stood under "Greek Anthology" alone, though each epigram names its
  poet by a number. Now all 3,046 epigrams with a poet have them in the layer `speaker`: the search understands
  `speaker:Meleager ερως`, and the reader says whose verses these are. The poets stand in the list with *Epigrammata*, each volume
  opening at their first one, and with their editions: Simonides, Callimachus, Posidippus. With the Fathers of the catenae
  187 names are new. The edition has only "Antipater" for two poets; namesakes have a second name where it is certain
  (`Antipater Sidonius`), and 78 epigrams by others, such as two of the Dionysii, only the bare name and no place in the list.
  The volumes say which books they hold, and the fifth comes last, not first.
  Other spellings can now be searched beside `speaker:"John Chrysostom"` and `gloss:"to kill"`, whose words got a `~`, too.
- **Who speaks in a catena.** The *catenae* on the New Testament name each Father before his words (`Ὠριγένους.`),
  but a whole chapter was one passage, and nobody could tell or search whose words it had. Now each extract is a passage, and
  the layer `speaker` has its author: 4,709 extracts from 35 Fathers, 1,562 of them from Chrysostom. `catena.dart`
  knows the names in their many misprints (`Ὠριφένους`, `Κυτίλλου`), `Τοῦ αὐτοῦ` as whoever spoke last, the see that tells
  one Theodore from another, and extracts of two. A bare `Γρηγορίου` stays "Gregory", and an extract without a name
  has none. The reader says "Words of Origen, as the edition says", the search has a menu of the Fathers and understands
  `speaker:Origen θεος`, and each Father has *Fragmenta in catenis* in the list, which opens at his first extract
  (`speakersWithin`). All references from before still lead there; catenae that are here already stay as they are until
  they are fetched again. Not done: Cramer's volumes in `editions` (`ogl.catenae-1` to `-8`), the same text from another scan.
- **FD-31**. For later Hebrew, the app offers the pointed commentary Or HaChaim as a second text to learn points from. On seven
  samples, 83.7 instead of 83.2 % of the words come out right with both models, and 79.9 instead of 76.3 % without them.
  [What each text brings, and why more will hardly help](DESIGN.md).
- **DID-05A–C**. Checked [competing readings](HEXAMETER.md#competing-readings-and-quotation-checks)
  on 4,361 more verses. Added an opt-in tie-break and stopped passage
  context at poem boundaries within a source file.

- **DID-05A–C**. Added a [six-author passage benchmark](HEXAMETER.md#passage-experiment)
  and an offline Dart model comparing scansion against abstention.
  Isolated quotations exposed a recall loss. Reader defaults stay unchanged.

- **The Latin Fathers after Migne stand with their other editions.** Of the 59 works that came from Wikisource, 34 stood
  beside the same work under another title: *Historia Francorum* and *Historiae Ecclesiasticae Francorum Libri Decem*,
  *De idolorum vanitate* and *Quod Idola Dii non sint*, eight of Cyprian. Each pair was compared word by word. The
  other way round, the doubtful letters of Sulpicius Severus are not his three on Martin any more, and Arnobius the
  Younger is not Arnobius of Sicca. A title in `workTitles` can now be better than that of a text with a number, too: *De mortalitate*
  and not "De Mortalite", Gorgias' *Encomium of Helen* and not "Testimonium". 8,211 works, 2,797 of them with several texts.
- **Poets, philosophers and historians who are only in collections.** Nobody found Cratinus, Eupolis, Alcman or Leucippus by
  name, since Kock, Meineke, Bergk, Nauck, Kinkel, Diels, Peter and von Arnim stood under their own names alone. `authorsWithin` has
  455 authors in 16 volumes and where each begins; they were taken from the headings, and
  each place was looked at. 386 of them are new in the list, which has 2,352 now, each with "Fragmenta" and the volumes, which open at the author. The
  fragments in Müller stand with them: Ion of Chios as historian, poet and philosopher. Namesakes stay apart: `Crates Comicus`.
  Not in it: whom these editions only name and quote nothing of, and Kock's comic poets after Callias, whom the file of
  his first volume does not have.
- **Parts of up to 230,000 words are divided.** 135 editions number nothing below a book, a poet or a whole treatise, and
  that was one passage, called after its heading: all of Simplicius on the *Categories*, 489,000 letters from Antiphanes to
  Epicrates in Kock. The reader showed it as one block, and nobody could cite or find a place in it. A numbered part of
  more than 5,000 words now has its paragraphs and lines as passages. Of 613 such passages 18 are left, which are one
  paragraph in the source. All 126,829 references from before lead to the same word, and no letter is missing. Texts
  that are here already stay as they are until they are fetched again.
- **The collections of fragments under their authors.** The volumes of von Arnim, Diels, Bergk, Nauck, Kinkel, Meineke (the
  last), Pearson and Schroeder stood under their editors alone. Now they stand under 63 works that are in them, too,
  and open there: von Arnim's third under three works of Chrysippus, Diels's first at "12. HERAKLEITOS" for Heraclitus. The
  words of the texts told which these are. Schroeder's volume is Pindar's four books, and Pearson's three are the fragments of Sophocles. Kock,
  Peter and the first three of Meineke share nothing with other texts and stay with their editors. All have
  the number of the volume and one form of the name: it said "Avgvstvs Navck" and `GRACORUM`.
- **Müller's Latin beside his Greek.** The *Fragmenta historicorum Graecorum* had two works for each historian, "Fragmenta"
  and "Fragmenta in Latin". 441 of these pairs are one work in two languages now, to read side by side: 7,794 works,
  2,586 of them with several texts.
- **A volume opens at the work.** Whoever chose "De Clementia" in Stewart's volume of Seneca, or the Euthyphro in one of
  Schleiermacher's, got its first page. Now it opens where the work begins, or where the reader left it, if that is within
  this work. `folio corpus` says the place: `with other works; from 13.1`. `placesWithin` had 245 places in 67 volumes, all
  but one (Themistius on the *Metaphysics*). `packages/folio_tools/tool/places_in_volumes.dart` finds them by the words of
  another edition; 78, most in translations and scans, were looked up by hand. It also says which are no longer
  there when a volume was made anew.
- **Texts whose title was only a name.** 262 texts of The Latin Library and LacusCurtius had their author as the title and
  no author ("Hrabanus Maurus", "Phaedrus"), a file name ("Arsloquendi", "Prud") or the author of another text (Holberg's
  epigrams stood under Augustin Tünger, a poem of Paulinus under "O Comes"). Each was looked at;
  `tool/latin_library_titles.txt` has their authors and titles, and `generate_works.py` reads it. So they stand with their
  other editions: the five books of Manilius, four of Propertius, Persius, Tibullus, Vitruvius, the *Regula* of Benedict,
  the *Getica* of Iordanes beside his other work. The *Appendix Vergiliana* stands under each poem, the *Passio
  Perpetuae* and Adso's book on the Antichrist beside their editions under other names, and the wars after Caesar's with Caesar.
- **Targums and Hebrew commentaries on the Bible.** The collections `targums` (4 works, pointed), `bible-commentaries` (33,
  from Rashi to Malbim, 11 million words) and `sefaria-pointed` (10, such as Ein Yaakov and the Kuzari).
  [Which, and what was left out](SOURCES.md#targums-commentaries-on-the-bible-and-further-pointed-works-from-sefaria).
  With the six pointed commentaries to learn from, 88.3 instead of 83.5 % of the words of Rashi on Leviticus get the right
  points, see [DESIGN](DESIGN.md).
- **Pointed Hebrew works of Project Ben-Yehuda.** The collection `ben-yehuda-pointed` has 392 works with 1.13 million
  pointed words, among them *Sefer HaAggadah*. [Which, and why they are free](SOURCES.md#pointed-hebrew-from-project-ben-yehuda).
  The import of both Ben-Yehuda collections now puts the notes at their words (25,429 of 25,429, and 2,398 of 2,403 in the
  unpointed one), where numbers stood inside the text before, and leaves out the credit line at the end of each file.
- **DID-05**. [Latin quantity hints and prose reporting](HEXAMETER.md#reading-the-latin-benchmarks)
  recovered seven verse patterns in each mode. The prose evaluator now
  offers pooled acceptance counts and percentages with `--summary`.

- **DID-05**. [Latin ligatures and short function words](HEXAMETER.md#ligatures-and-short-function-words)
  reduced mixed prose acceptances by 194 on earlier windows and 85 on
  five additional books. Recovered and pinned both Lucretius source files.

- **DID-05**. [Exact pause positions](HEXAMETER.md#exact-pause-positions)
  now distinguish the foot, offset, active syllable count and word boundary.
  Checked 4,167 additional verses, rescored 593 earlier Latin marks and
  expanded the printed primary pause tests from seven to eleven.
  [Latin hiatus](HEXAMETER.md#latin-hiatus-and-initial-i) recovered 32
  prior scans and three more on 2,280 additional Lucretius lines in each
  mode. Mixed prose acceptance fell by 63 windows overall.

- **Places as they are cited: recto and verso, columns a and b, the letters A to D of Migne.** `PL 199, 823 B`,
  `fol. 12 recto b`, `f. XIIv` and `vol. II, fol. 3v` find their place, alone and as a range (`PL 199, 823 B–D`). The
  reader shows where each column or leaf begins within the text (`823 B`, `12rb`; “Columns and leaves” in the options
  hides it), names the place of a passage and copies it with the reference; `folio read` and the MCP server say it as
  `place`. If several manuscripts have a text, each place has its siglum: `S: fol. 7v; P: fol. 12rb`.
- **Where the places come from.** SCTA texts: the pages and columns of the manuscripts and early prints. Migne from
  Wikisource: the letters, where the pages have them (about half of the texts). Scans of Migne: the letters between the
  columns, and where one was not recognised, the regular distance of the others. Cusanus 1514: the leaves of volumes 1 and 3,
  592 sides. (The scan lacks volume 2; that it had all three was wrong.) Other TEI and First1KGreek texts: every page or
  milestone with a side (`112r`). The finished packs of Migne’s 283
  scanned volumes and of the Cusanus have them: letters in 307,218 of 356,579 columns. In volume 122, 96 to 99 % of them are
  within a line of the place in a text typed by people.
- **Scans of Migne: columns below text that runs across the page.** The reader found the strip between two columns only
  if most of the page has them. Where a wide text stands above or below, as in the commentaries of Lanfranc (117 of the 843
  pages of volume 150), it mixed the lines of both; it looks at stretches of the page now. Ends of lines of the page
  beside, which the picture shows at its edge, no longer get between the words.
- **Patrologia Graeca: the legible columns, with their numbers.** Of 62 volumes there is only the text recognition of the
  Internet Archive. In 59 of them it took Greek letters for Latin ones (`rov Kvplov`), in volumes 41 to 43 (Epiphanius)
  Latin ones for Greek ones. `importColumns(…, legible: 'la')` tells such lines from the others and leaves them out, so
  that the text runs on from page to page; the number of a column that is left out leads to the one beside it, and a
  citation like “PG 160, 346” finds its place. Volumes 41 to 43 have Greek as their language now.
- **Misread Greek words are corrected.** `correctMisreadings` knows which Greek letters, breathings and accents are taken
  for one another (`χαὶ`, `ἔλαδεν`). Of the Panarion of Epiphanius as First1KGreek has it, 66 % of the words stand in the
  right order in the corrected volume 41, 54 % before; the text recognition of the Archive had 53 % with more than twice as
  many words around them. The finished packs of the 62 volumes (17.6 million words, 1.4 million of them
  corrected) come from `cstr/crispfolio-sources`.
- **Words that a line cut in two, abbreviations in the app.** Correcting misread words now joins a word that a line
  cut without a hyphen (`reperíun tur` → `reperiuntur`): 780 places in the Cusanus of 1514, none in 404,000 words of two
  proofread works of Jerome and Eriugena. The library of the app offers “Write out abbreviations” for old Latin prints
  if there are Latin texts to learn from. The finished packs of Migne’s scans have the joining; those
  of Bonaventure were made before it.
- **DID-05**. Preserve the exact position of a manual Greek or Latin
  pause through JSON and pack updates. The reader now distinguishes
  the two possible breaks within a dactyl in its quantity display.

- **Abbreviations of old Latin prints** (LAT-2, the program): `folio expand <text> --from=all` writes out
  `cōtractū` as `contractum` by what other Latin texts have between the same words, beside what is
  printed. Of the words with a sign in the Cusanus of 1514 that can be compared with the proofread text, 92 to
  95 % are written out, and 95 to 96 % of these are right ([DESIGN.md](DESIGN.md)). A search now also finds the words
  of an edition layer, whatever is printed. The Cusanus is offered as a new pack made so.
- **Patrologia Latina column by column** (LAT-1, the program): the scans are read by the place of each word, so
  the two columns no longer run into each other and heads of pages are gone from the text. Misread
  column numbers are put right by their sequence, and “PL 199, 823” leads to its column, in a typed edition if
  one is installed that has it. Measured on five volumes in [DESIGN.md](DESIGN.md). Correcting misread words
  now keeps notes and marks. All 221 volumes are offered as new packs made so.
- **Kaufmann Mishnah readings**. The app and `folio marks` / `add-marks`
  can request the additional `ss06` rules from Niqqud Noto 2.006. Choose
  Kaufmann Mishnah readings beside the installed Hebrew rules or use
  `--model=mishnah`. Both readings use the same verified file. Installations
  predating this update need to replace their old rules once. Ordinary
  Hebrew stays on the default reading. Source passages and manual choices
  keep their existing priority. [Evaluation on 18 reserved tractates](https://crispstrobe.github.io/crisp-diacritics/#hebrew?works=kaufmann)
  measures the font alone, before combining it with a personal library.
- **Author index and editions**. Search alternate spellings at word
  boundaries. Keep anonymous works and ambiguous unnumbered titles apart.
  A shared ID prefix alone no longer links two editions. Retain the
  catalogue future across rebuilds and isolate store-safe results. Missing
  editions now offer a retry when catalogue loading fails.
  A local check resolved all 16,172 catalogue entries and the 7,356
  store-safe entries back to work groups containing their IDs. This
  checks lookup consistency, not the attribution of individual works.

- **Searches in the collections reach a text at once**: where an author or a work has only one text, it
  stands in the list itself, not behind pages for work, language and source. A search for “Patrologia
  Latina, vol. 199” took five taps to its download and now takes none. The same for facsimiles.
- **One corpus: author, work, language, source, edition** (`work_identity.dart`, `authors.dart`,
  `work_corpus.dart`). All 16,000 texts of the catalogue and the collections stand in one order,
  whatever collection they come from. The numbers in their ids teach which spellings are one author,
  and titles join texts without numbers to numbered works, so Plato's Euthyphro has its Greek, German
  and English texts from five collections together. Books of the Bible are works of their own.
  - "Browse by author and work" has a page for each level. Search leads to authors and works.
    Facsimiles stand among the texts of their work.
  - Some 70 authors who were listed twice under different names are one now. Each pair was looked at:
    people who only have similar names stay apart.
  - The reader's menu of translations offers what can be downloaded of the same work, with the
    reader's languages first, and shows it at once. "Line by line" takes a translation that is here.
  - Some 480 titles lead to works that are listed under another one: "Odes" to the Carmina of Horace,
    "On Anger" to De ira, the Latin De anima to the Greek. Two works of one title keep what tells
    them apart: "Benedictio Cerei (II)". The Peshitta's New Testament stands in the Bible.
  - The Greek and Latin texts of 163 authors were compared by their words (`tool/compare_works.dart` of
    `folio_tools`). Some 290 works were listed twice, mostly Migne's text and the critical edition of Augustine,
    Jerome, Ambrose, Fulgentius and Isidore, and the lives of the Historia Augusta; they are one now. Texts that were
    wrong where they stood: Augustine's Enchiridion under De fide et operibus, a book of Varro on
    farming under De lingua Latina, Hercules Oetaeus under Hercules Furens.
  - A volume with several works stands under each of them: the Berlin edition of the commentaries on Aristotle under Porphyry,
    Ammonius or Philoponus, not under the editors, Schleiermacher's Plato under the dialogues, Cohn's Philo, the
    Cyril of Migne, Suetonius. The list (`worksWithin`) comes from the texts: 90 to 100 % of the words of a work were
    found in its volume. Such a volume says "Holds other works, too" and is not offered to stand beside another
    edition, since it counts its own pages. Nine texts that two authors claim, such as De fide ad Petrum of
    Fulgentius among the works of Augustine, stand with both.
  - Plato's two dialogues called Alcibiades were taken for two books of one work. The English Summa of Thomas
    stands with the Latin one, and both commentaries of Boethius on Porphyry are works of their own.
  - Books that are texts of their own stand below their work in order: the 90 homilies of Chrysostom on
    Matthew, Livy's Periochae, the Church History in Syriac. That was some 1,500 works too many.
    Another book is not offered as a translation, and the end of one leads to the next.
    One button, or `folio get --books <id>`, fetches all books of an edition.
    The search takes all books that are here; in the command line also `folio search "varro lingua latina"`.
  - `folio corpus` shows the same in the command line, and to assistants as `browse_corpus`.
  - The reader's menu opens the facsimiles of the work.
  - A link to a text that is not installed offers it, opens it at the place, and lists its translations.
    A link that wants more texts beside it offers to fetch them.
- **Reader**: one bar with title, (i), view, translation and display where there is room, the language
  of the app, and one menu for machine translation, tools, files and settings.
- **Shorter credits**: dictionaries, study notes and cross-references show name and licence; © opens the
  full credit.
- **Fixed**: the notes of the Vulgate say that they are the Glossa ordinaria (ed. Migne), also in the
  command line and for assistants. The Plato Reader's numbers of Symposium, Parmenides and Philebus
  are exchanged, which put one dialogue beside another; the corpus corrects them. Verses of the Bible
  no longer offer a Latin hexameter.

- **DID-01 and DID-02**. [Rebalanced Latin quotation results](READING_BENCHMARKS.md#repeated-latin-introductions)
  and deferred word usage computations until the panel opens. Added
  close and reopen checks and enlarged Hebrew tablet layouts.
- **DID-05**. Show the suggested pause in the verse and let readers
  inspect alternatives. Added [printed pauses and Plato controls](HEXAMETER.md#plato-and-printed-pauses).

- **Fonts for points and accents are renewed.** They were downloaded once and kept for ever, so
  corrections never arrived. A font has a version now; the one on the device is shown until the new
  one is loaded, which the next session uses (`diacritics_fonts.dart`).
- **Mishnah as in the Kaufmann manuscript**: a new option of Niqqud Noto 2.006 in the reader.
- **CI** needs fewer and shorter turns on the shared runners. `main` does not repeat what a pull
  request was checked with on the same files (`tool/ci_checked.py`), browser tests compile in
  batches (152 to 31 s here), app tests run beside them, both web builds side by side, and changes of
  documentation alone skip browser and app tests.

- **DID-05**. Revised the Greek mixed-text filter and added duplicate
  detection across books. [Fresh checks](HEXAMETER.md#fresh-evaluation-after-pr-32)
  cover 4,020 Homeric lines and 84,015 narrative windows.

- **DID-05**. Added an optional prose filter to the reader for both
  languages and measured [Greek screening](HEXAMETER.md#greek-mixed-text-screening)
  on four more Homeric books and three more narrative books.

- **DID-05**. Added a chapter-based prose benchmark. Measured 19,103
  windows in Greek and Latin Acts without changing scanner thresholds.

- **DID-01**. Added tentative Latin ending matches to short automatic
  searches and twelve Vulgate checks. Translated the Greek Brenton
  edition label into German and French.

- **DID-01 / DID-02**. Added the public-domain Greek Brenton Septuagint,
  tested 21 more passage searches and extended enlarged-text layout tests.
  Short tagged selections now also find quotations with reordered words.

- **DID-01 / DID-02**. Added [passage benchmarks and usage profiles](READING_BENCHMARKS.md),
  a phrase retry for empty automatic queries and reuse of normalized words
  during a usage lookup.
- **DID-05**. Fixed nine mixed-mode regressions and checked three further
  Latin books. See [boundary checks](HEXAMETER.md).

- Added six [Lector aliases](LECTOR.md) for early modern and modern Latin print.
  The command line now accepts full pages without BLLA, requires explicit permission
  to download and checks the length and SHA-256 of cached GGUFs. Local Dart analysis
  and 16 focused tests passed. The [initial Linux package](https://github.com/CrispStrobe/CrispFolio/actions/runs/51869314890)
  passed six clean-cache CLI tests and six offline replays of a synthetic Latin page.
  After [CrispEmbed #356](https://github.com/CrispStrobe/CrispEmbed/commit/0ac316335929f725c157295c627f57f5aa3d4175),
  the [first packaged test](https://github.com/CrispStrobe/CrispFolio/actions/runs/51882567835)
  stopped before verifying Q8_0. The [resume test](https://github.com/CrispStrobe/CrispFolio/actions/runs/51888629865)
  passed all 12 readings, with one retry for the complete 2B Q4_K transfer.
  Pinned [CrispEmbed #360](https://github.com/CrispStrobe/CrispEmbed/commit/3ab2ee0e7564c458fb1b38dcf171792e8b579608)
  so Dart collecting a transfer's exit status still permits SHA-256 verification.
  Accuracy on medieval manuscripts remains unmeasured.
- **What is shown can be typed again.** A check of 33 texts of all kinds took references, outline
  entries and values from each and looked for them. Not found, and now fixed: `Levitikus 1,2` (the
  name the German app itself shows), `Letter of Jeremiah`, `Bel and the Dragon`, `Psalms of Solomon`
  and the Theodotion versions in all three languages; headings such as `1, heading`; and values of
  several words, which are now written `gloss:"to kill"` or `gloss:to_kill`. The search no longer
  offers layers that it cannot look into (`subject`, `refers`, `frame`, `head`): it found nothing
  there and did not say why.
- **Fixed: the search for Strong's numbers below 1000.** `strong:H559` and `strong:G25` (ἀγαπάω)
  found nothing, because the texts write `H0559` and `G0025`. Now the number counts, not how it is
  written: with or without zeros and letter (`strong:3056`), and also as one of several, as in
  `G1537+G4053`. The word study and `folio paradigm` compare in the same way (`strongs.dart`).
  `strong=` still means exactly as written.
- **Shorter checks**. Runners are shared by all repositories and waited for. The tests for browsers
  are now compiled in groups (`tool/browser_tests.py`), tests use all processors, and the two workers of the web app compile side by side. When a pull request is
  merged and `main` has not moved since its check, `main` has exactly the files that were checked, so
  only a web build that is still missing is made (`tool/ci_checked.py`).
- **34 more Latin works after Migne**, 1.8 million words: ten of Haymo, nine of Rufinus of Aquileia, six
  each of Remigius of Auxerre and Odo of Cluny, three of Remigius of Lyon. Commentaries that print `Vers. 3.`
  at the beginning of a line are cited by chapter and verse of the Bible (`^@` in the division).
- **Fixed**: where Migne prints the number of a chapter twice and then goes on with the right one,
  the second is the next chapter. Rabanus' *De universo* has a chapter 8.3 now.
- **Fixed**: chapter 5 of all 15 books of Augustine's *De Trinitate*, and of 19 other works, among them
  Bede on Acts, Mark and Luke and Florus on Paul. Our source has lost those headings, so that the
  chapter was the end of chapter 4. [How they are found](SOURCES.md).
- **Fixed**: chapters of Augustine that begin within a numbered paragraph have its number too: *lib.
  arb.* 2.19.50 was only 2.19. It concerns 43 works.
- Hilary, Fulgentius of Ruspe, Marius Victorinus, Prudentius, Rufinus and Remigius of Auxerre stand once
  in the list of authors, whatever a collection calls them.
- **Greek editions that have accents in part**: the reader can leave accented words as they are and
  complete only the bare ones (`ss08` of Polytonic Gentium 6.106, which also leaves labels of diagrams
  such as `τῷ Ζ Η Θ Ι` alone).
- **Notes follow their passage**: where a newer edition of a text numbers its passages in another way,
  bookmarks, notes and the place read last go to the passage with the same opening words, also from
  a backup. If these words are there more than once or not at all, a note stays at its number.
- **The search looked into 129 texts, three of each collection**: references, outline entries and values
  were taken from each and looked for. Not found, and now fixed:
  - every place in a text whose parts have names, such as `Part 1.5` in the *Guide for the Perplexed*
    and `Positive Commandments 3` in Ibn Gabirol, also written `part 1, 5`;
  - `edition:λόγος` in papyri, inscriptions and Jacobi: the search looked only at the words that the
    edition changes. `edition:"καὶ ἂν"` finds what stands as κἄν in the papyrus;
  - words that go on in the next line of an inscription or a papyrus. `Γλυκέρ α` and `συμ πλήρωσιν` were
    two words, now they are Γλυκέρα and συμπλήρωσιν. Texts that are on a device already have to be
    downloaded again for that. Over a gap nothing is joined.
- **Search by meaning without the wait in nine more Bibles**: Nestle 1904, Elberfelder, the Textbibel of
  Kautzsch, Young, Douay-Rheims, Brenton's Septuagint in Greek and English, the Berean Standard Bible and the Persian Bible.
  Their directions can be downloaded, 3 to 14 MB each, instead of being computed on the device for some ten minutes.
- **Seven works of Cassiodorus after Migne**: the *Variae*, cited by book and letter, *De anima*, *Chronicon*, *De
  orthographia*, *De institutione divinarum litterarum*, *Complexiones* and the preface to the Psalms, 200,000
  words. An earlier note held their Latin to be damaged; compared with the text in The Latin Library, it is not.
- **Haymo's homilies**, 316,000 words. Wikisource has them on seven pages, most of them several times; here each is
  there once. Where a page of another work goes back a little, short passages are not there twice any more either
  (Paschasius on Matthew, Eriugena on the prologue of John, Hincmar's *De divortio*).
- **51 works of 20 more Latin writers after Migne**, 1.6 million words: Cyprian, Pontius, Novatian, Minucius Felix, Arnobius,
  Lactantius, Sulpicius Severus, Cassian, Prosper, Eucherius, Vincent of Lérins, Peter Chrysologus, Maximus of Turin, Salvian,
  Paulinus of Nola, Sidonius, Gregory of Tours, Caesarius, Orosius and Venantius Fortunatus. An earlier search on Wikisource had found
  nothing of Gregory; the copy of the whole site that Wikimedia offers has him, and many more.
- **Fixed**: Roman numbers misprinted on Wikisource. Augustine's *De haeresibus* has a chapter 19 now, *Contra Iulianum
  opus imperfectum* a 3.212 and Hincmar's *De una et non trina deitate* a chapter 14.
- **67 more Latin works after Migne**, 1.8 million words, by 38 writers up to the 8th century: among them Ambrosiaster on Paul, Optatus,
  Tyconius, the poems of Juvencus, Sedulius, Dracontius and Paulinus of Nola, Vigilius of Thapsus, Facundus, Eugippius, Primasius, Taio, Julian and
  Ildefonsus of Toledo, Columbanus, Adamnan, Aldhelm, Boniface and Paul the Deacon.
- **The letters A to D in the finished packs of all 570 works after Migne from Wikisource**: 262 have them, and find `PL 42, 819 B`.
- Three works of Alcuin have the numbers that stood behind the page of an earlier edition (`772 XLI.`), and Gregory's *Historia Francorum*
  no longer begins its second book with a line of the list of chapters.
- **79 more works after Migne, of 33 writers from the time of Charlemagne to that of the Ottonians**, 2.8 million words: Einhard's life of
  Charlemagne, the histories of Nithard (with the Oaths of Strasbourg), Flodoard, Regino, Liutprand, Widukind and Thietmar, Hrotsvitha's
  plays, Notker's sequences, Walafrid's *Hortulus*, and Smaragdus, Amalarius, Angelomus, Sedulius Scotus, Atto and Ratherius. The importer
  can leave out lists of chapters, take the years of a chronicle for headings and put speakers before their words. Jonas of Orléans and
  Theodulf's poems are left out: an automatic correction has made part of their Latin Italian.
- **94 more works after Migne**, 1.7 million words. For the fathers, the *Vitae patrum*: the lives and sayings of the monks in Egypt, Palestine and
  Syria in their old Latin translations, with the *Historia Lausiaca*, the *Pratum spirituale* and Barlaam and Josaphat; the *Regula Magistri*, Basil's Rule and the *Gesta
  Francorum*. For the Carolingians, the *Libri Carolini*, Notker on Charlemagne, the Astronomer on Louis the Pious, Dhuoda, Claudius of
  Turin, Eulogius and Alvarus of Córdoba, Alcuin's poems and Usuard's martyrology.
- **Fixed**: in seven works of the fathers after Migne, `(PL 74 0059)` stood in the text, sometimes as a paragraph of its own, so that the numbers after it were too high
  (Lactantius *De opificio Dei*). Such places are columns now. A cut-off note, `(no app`, no longer ends four others.
- **118 more works after Migne**, 1.5 million words, by 53 writers not here before: the acts of the councils of Nicaea (787) and Constantinople (869) in the
  Latin of Anastasius the Librarian, the capitularies of Charlemagne and of Benedict the Levite, the martyrologies of Ado, Wandalbert and Notker, Egbert's penitential, Chrodegang's
  Rule, the Mozarabic Chronicle, Gerbert's synod of Reims, and some fifty lives and miracles of saints. The two collections have 764 works now. Bede's homilies, Rabanus'
  letters and Hilduin are left out: the correction that made Latin Italian has spoiled them.
- Links to other versions (`cf. hanc versionem`) and the last remains of cut-off notes no longer stand in six older works after Migne.
- **The popes after Migne**, a collection of its own with 79 works, 2.3 million words: letters and decrees of 57 popes from Martin I to Innocent III, 4,200 letters
  that are found by their usual numbers (*Nicolaus I, Epistolae* 99), the councils of Gregory VII, and Innocent III on the misery of man and on the mass. With
  them Eckbert of Schönau against the Cathars and Bernard of Cluny on the unjust steward. For the Carolingians, the commentaries on twenty psalms and on the
  gospels under the name of Walafrid.
- The importer knows Roman numbers above 500, numbers that have lost their point, letters that begin in the line of the last, and a year before the
  number. Six older works have chapters that were missing, or no longer have a number in the text.

## 2026-12-25

- **DID-05**. Revised Latin syllabification and mixed-text screening.
  [Independent checks](HEXAMETER.md) cover 13 additional Latin books,
  four Greek books and prose windows of six to nine words.

- **Attested forms in tables**: the word study arranges the forms of a word that a text really has as
  a grammar does: a table for each tense, voice and mood, or for each gender, with cases or persons by
  number and how often each form occurs. Works with the analyses of all our texts: Greek New
  Testament, Septuagint, Hebrew Bible (verbs by stem, words with a pronoun at the end apart) and
  Universal Dependencies, thus Latin. Accents and capitals that come only from the sentence do not
  count. A form leads to its passages. Also `folio paradigm sblgnt λόγος` and the MCP tool
  `word_paradigm` (`paradigm.dart` in `folio_core`).
- **Fixed**: the word study finds `H559` in texts that write `H0559`, such as the Hebrew Bible.
- **DID-05**. Improved Latin syllable grouping and added optional mixed-text
  screening. [Break and prose tests](HEXAMETER.md) cover twelve additional
  books of verse and five more prose authors.

- **DID-05**. Added a comparison of proposed caesurae, separate Latin elision
  scoring and a stricter check on double spondees. The [new test sets](HEXAMETER.md)
  cover three more books and prose windows from Caesar.

- **`lector-4b-v2` / `lector-2b-v1` Markdown importer, `Qari-OCR` (Arabic) & Tesseract Fraktur FFI, and OCR model catalog**:
  added `packages/folio_import/lib/src/lector.dart` (`importLector`, `unloopLectorOutput`,
  `isLectorMarkdown`, verbatim `lector4bV2Prompt` & `lector2bV1Prompt`, wired into `importText` and
  `guessFormat`) mapping `^[footnotes]`, `^[⟦M⟧ marginalia]`, `^[⟦M⟧⟦R⟧ summaries]`,
  `⟦CONTINUED-NOTE⟧`, `**headings**`, `*italic*`/`**bold**` styles, and page markers into `Pack`
  annotations while preserving long `ſ` and diplomatic spelling; extended `HtrRecognizerKind`
  (`qwen2vl`, `tesseract`, `lighton4b`, `lector2b`), `detectHtrRecognizerKind`, and
  `knownOcrModels` catalog (`folio_translate/lib/src/htr.dart`); exported `qwen2vl_ocr_*`
  (`Qari-OCR` Arabic with diacritics) and `tesseract_lstm_*` (`frk` / `GT4HistOCR` Fraktur, `ara`,
  `grc`, `heb`) in `native/crispembed.cmake` and `NativeHtrEngine` (supporting full-page VLM OCR
  without a Kraken BLLA segmenter); added `frk` Fraktur to `server/app.py` & `server/Dockerfile`;
  documented exact verified Hugging Face SHA-256 provenance pins for CrispEmbed in
  `docs/LECTOR_CRISPEMBED.md`; added unit tests (`lector_test.dart`, `htr_catalog_test.dart`) and
  DE/FR message strings.
- **The Quran by sura, by revelation and by juz**: "Go to" lists the 114 suras with their Arabic
  names, Mecca or Medina and the number of verses, in their order or in that of revelation, and the
  thirty parts for reading. Names lead to places everywhere, also in the CLI: `Al-Baqara 255`,
  `Ya-Sin`, `البقرة`, `Sure 2,255`, `Juz 30`. Each sura has its name above it. All this works for the
  translations, too (`quran.dart` in `folio_core`; metadata of the Tanzil project, CC BY).
- **Reverse interlinear**: a translation word by word has the Hebrew or Greek below, in the order of
  the translation. Each word of the original has its number in the verse (`אֱלֹהִים³`); where a second
  part of the translation renders the same word, only the number is repeated. In files
  (`folio export bsb --with=wlc --view=words`, or "Word by word" when saving in the app) the
  transliteration, dictionary form, grammar and Strong's number follow, as chosen (`--below`), with a
  key to the abbreviations of grammar. The reader shows the words, their numbers and the
  transliteration. `OriginalWords` in `folio_core`. Also: columns in plain text keep the order of
  Hebrew and Arabic words, and name the verse.
- **DID-05**. Recovered all 73 previously lost Latin schemes and reduced
  prose false positives. Greek and Latin now suggest an exact internal word
  break. The [evaluation](HEXAMETER.md) distinguishes unambiguous positions,
  hidden editorial punctuation and explicit source marks.
- **DID-05**. Improved Latin glide, diphthong and hiatus handling and ranked
  readings using word endings and word breaks. Verified Latin and Greek in Dart.
  [Independent benchmarks](HEXAMETER.md) include a new CC BY Latin test set of
  3,820 distinct lines across four poets.
- **DID-05**. Added annotated hexameters across four Latin works and three Greek
  works. Tests cover metre, elision, two caesura types, synizesis, the spondaic
  fifth foot and Greek annotation round trips. Latin now separates the vowels of
  *deum* while preserving the diphthong in *seu*. The benchmark compares marked
  and unmarked Latin, with a separate breakdown of Greek prediction errors.
- **DID-01 and DID-02**. Reports carry edition metadata where available. Review
  rejects inconsistent versions and labels. The word profiler records peak RSS.
- **DID-01**. Added Acts, Romans and optional Augustine labels, passage-level lemma
  coverage checks, and a per-mode summary with a review list of candidate references.
- **DID-02**. Dictionary columns account for enlarged text. Added viewport tests
  and a profiler for local word usage and same-language collection counts.
- **DID-05**. Added separate Latin and Greek evaluation paths. Latin recognises
  consonantal initial i before vowels, treats qu as one consonant, and normalises
  combining marks for analysis. Automatic scans no longer assert a third-foot
  caesura without evidence.
- **DID-02 and DID-05**. Word usage separates suggested readings using model notes
  and token flags. The Latin passage panel prefers a saved scan and can suggest a
  pattern without writing to the text. Updating a scan preserves other lines.
- **Asset publishing**. Stage only finished pack, model and direction files. Exclude
  temporary files and reject linked staging directories or linked outputs.
- **Word links corrected by hand**: a tap on a word shows in its details what it is linked to in
  the text beside it, from either side. "Correct the link" offers the words of the passage there as
  buttons for a finger, and "Back to the link of the program" takes a correction back. Corrections
  stand in a layer of their own (`link:=<source>`), so they stay when the texts are linked again,
  and every view and export that uses links follows them. A word that the reader adds gives up what
  a program had linked it to. Tested at 360 × 640 and on a desktop in `translate_test.dart`.
- **Finished files moved from the site to Hugging Face**: 127 packs, the copies of greCy and the
  directions for the search by meaning of nine Bibles (774 MB) are in `cstr/crispfolio-sources` now.
  All editions load them from there, at a fixed commit. The site of the web app had 860 MB and grew
  with each new dictionary; GitHub Pages allows 1 GB, and every deployment uploaded everything
  again. It has some 90 MB now. `tool/publish_assets.py` (before: `mirror_assets_to_hf.py`) uploads
  such files with their licences and checksums, and `tool/deploy_web.sh` leaves them out.
- **Only builds for Apple's App Store leave out CC BY-SA and CC BY-NC-SA.** The releases for Android,
  Linux and Windows have one edition, with everything; macOS has the normal one and one for the App
  Store.
- **Bonaventure and Cusanus with misread words corrected**: the eleven parts of the Quaracchi *Opera omnia*,
  two smaller Latin editions and the *Opera* of Nicholas of Cusa (Paris 1514) are now finished packs (74 MB
  in `cstr/crispfolio-sources`). A program corrected 608,334 of 7,334,303 words by those of 83 Latin texts
  (8.3 %; in the print of 1514 it is 24 %), and keeps what was read. No person has proofread them. The French
  and English volumes had few mistakes and the German ones are in Gothic type that was read too badly, so these
  stay as they were. The correction itself (`Misreadings`) now also finds frequent mistakes with letters that
  never stand together (`flnis`, `inflnitum`), and no longer makes `Siehe` of a misread `Liebe`.
  `folio_tools/tool/corrected.dart` makes such packs.
- **Patrologia Latina with misread words corrected**: all 221 volumes of `patrologia-latina-migne` are now
  finished packs (1.49 GB in `cstr/crispfolio-sources`) and take the place of the raw scans. A program corrected
  11,473,086 of 126,245,420 words (9.1 %; from 1.8 % in volume 86 to 29.5 % in volume 43), and keeps what was
  read. No person has proofread them. Known to be wrong at times: `Noe` read as `nos`, `numine` as `nomine`.
- **Correction of misread words, measured and improved**: `correction_benchmark.dart` compares corrected scans
  with proofread texts of the same works. In seven volumes 79 to 90 % of the words were right before and
  93 to 97 % are now; of the corrections 96 to 98 % are right. The comparison showed which
  letters were still missing, such as `8` for `s`, `c` for `g` and `ii` for `n`, and for Gothic type `b` for `d`
  and `m` for `w`: in a German volume of 1896, 25,600 of 102,900 words are corrected now, 8,000 before.
  All changes in the 221 volumes of Migne were then counted: a good word that a volume has very often (`papa`,
  `regula`, `basilica`) had been changed there each time, and no longer is.
- **DID-05 · Latin hexameter scansion layer (`scansion.dart`)**: added `parseManualHexameter`,
  `scanLatinHexameter`, `attachScansionLayer`, and `scansionOf` storing quantities, elisions,
  feet, caesurae, and explicit unresolved diagnostics as a separate non-destructive `scansion`
  layer (keeping base text untouched and explicitly refusing automatic Greek scansion until
  evaluated separately). Verified against Vergil *Aeneid* 1.1 & 1.3 in `scansion_test.dart`.
- **Diplomatic manuscript TEI round-trip & OCR quality benchmarks (`MED-09`, `MED-11`)**: extended
  `importTei` to parse `<facsimile>` surfaces/zones onto `page`/`line`/`note` annotations, preserve
  `<cb>` columns, marginalia `place`/`hand`/`bbox`, and `<choice>` `resp`/`cert`; added
  `exportManuscriptTei` and the `'tei-ms'` export format (with DE/FR translations) preserving
  `<facsimile>`, `<pb>`/`<cb>`, marginalia, `<choice><abbr>/<expan>`, `<orig>/<reg>`, and
  `<sic>/<corr>` proofread corrections; added `OcrQualityReport` (`ocr_quality.dart`) benchmarking
  diplomatic vs expanded CER/WER per source and material category with fail-closed held-out and
  model-licence checks.
- **DID-04 · Papyri.info EpiDoc TEI round-trip and diplomatic/normalised reader views**:
  Added openly licensed `P.Oxy. I 119` EpiDoc XML fixture (CC BY 3.0) and upgraded TEI/EpiDoc
  import (`tokenSpans`, `importTei(..., lines: true)`, `importEpidoc`) and TEI export
  (`exportText(..., 'tei')`) to round-trip line numbers (`<lb n="..."/>`, including mid-word
  `break="no"`), gaps (`<gap .../>`), full- and sub-word uncertain letters (`<unclear>`),
  supplied text (`<supplied>` / `<ex>`), deletions, notes, and `<choice>` alternatives
  byte-for-byte cleanly. `importTei` / `importEpidoc` now populate `editionLayer` from `<choice>`
  regularisations/corrections/expansions while leaving `text` strictly diplomatic, and
  `PassageText` + `_ViewBar` render Leiden signs (line numbers, `[...]`/`[…]` gaps, combining
  underdots `\u0323`, `[...]` supplied brackets, `(...)` abbreviations) in diplomatic view so
  readers can switch diplomatic and normalised views without losing the source. Verified in
  `epidoc_roundtrip_test.dart` and `app/test/epidoc_view_test.dart`.
- **Single-job GitHub Pages deployment (`pages.yml`, `release.yml`, `tool/deploy_web.sh`)**: replaced
  GitHub's multi-job legacy `pages-build-deployment` (which cancelled in-flight deploys whenever
  `gh-pages` received a new push while waiting in the shared runner queue) with a single-job
  `.github/workflows/pages.yml` using `cancel-in-progress: false` and direct Pages deployment inside
  `release.yml`.
- **Every page on a small phone and with large letters**: `app/test/narrow_test.dart` opens all 26 pages
  at 360 × 640 in large letters, from left to right and from right to left, and looks for what is cut
  off and for titles without room. Repaired: the bars of the library and of the bookmarks, the marks
  in the options of the reader, the language of the lexicon, and switches whose words were broken in
  the middle, which are a menu now where they have no room. On the search page the count, the filters
  and the statistics scroll away with the passages, which had no room left on a small phone. Menus show
  long names in full, in several lines, where different editions looked the same before; the main bar
  has room for its German and French names on a phone, and names only the chosen page in large letters.
- **One runner for the checks**: Packages and App are one job, as every runner has to be waited for.
- **DID-03 · Cited ranges, shareable links, commentary, RTL, and missing-edition checks**:
  `ReadRoute`, `readerRouteName`, and `parseFolioRoute` round-trip `(edition, compared, start, end)`
  through shareable `/read/<ids>/<start>-<end>` links (with `?to=` fallback when refs contain hyphens).
  `ReaderPage` highlights cited ranges with a directional accent bar, a cited-range bar with
  `Copy link`, and `Detail.range` showing parallel translations and study notes (including commentaries
  named in the link) alongside the range; `Go to` also accepts cited ranges. `Pack.resolve` now
  resolves milestone ranges (such as Stephanus `514a-514b`), and `compare` / `notes` recount verse
  ranges across mismatched verse numberings (e.g. Hebrew Psalm 51:3–5 ↔ English Psalm 51:1–3 and
  Malachi 3:19–20 ↔ 4:1–2). Missing primary or compared editions, incompatible editions, and unknown
  references are reported explicitly without silent substitution. Verified with Hebrew RTL,
  mismatched verse-numbering, and missing-edition tests in `core_test.dart`, `tools_test.dart`, and
  `routes_test.dart` plus EN/DE/FR i18n parity.
- **FD-8, choosing another reading**: a tap on one of the other readings of a word shows it from then
  on. It is no longer doubtful, the details say who chose it, and the reading before is one tap away.
  It is kept when the marks are added again.
- **FD-9, one choice for all places**: the details of such a word offer the same reading for the other
  doubtful places where the word was read the same way, and the way back for those that were changed.
- **FD-10, from doubt to doubt**: such details lead to the next doubtful word and say how many are
  left in the chapter.
- **FD-11, choices outside the app**: `folio choose-reading` and the tool `choose_reading`.
- **FD-13, chosen readings teach**: what a reader chose counts like three places in an edition when
  marks are added again or to another text. Tried without a model: the doubtful words of the first half
  of a book were put right where the right reading was offered, then the second half was marked. Right
  words there: Proverbs 65.2 → 66.7 % (388 words put right), Ecclesiastes 71.1 → 72.6 % (137), Luke in
  Arabic 82.9 → 83.2 % (576); Ruth, Jonah and Malachi together stay at 80.0 % (132). The other books of
  the same Bible were the texts to learn from.
  With a model it helps less, as the model reads most of these words right already: Proverbs 87.8 →
  88.1 %, Ecclesiastes 75.7 → 76.8 %, Luke 90.91 → 90.95 %.
- **FD-14, choices before a model**: tried and not kept. If a chosen reading is preferred to that of the
  model beside the same words, Proverbs loses 0.03 %, Ecclesiastes gains 0.14 % and Luke 0.07 %.
- **FD-15, choices kept apart**: the app also keeps the chosen readings beside the notes
  (`choices.json`). When a text is downloaded anew and marked again, they are put back.
- **FD-16, choices in the backup**: the backup of notes and bookmarks has them, too.
- **FD-17, rules for older Hebrew**: `folio get marks-older-hebrew-rules` and the app offer the rules of
  Crisp Diacritics (2.7 MB). They decide where the texts are in doubt. Words right with `wlc` and
  `mishnah`: Rashi 82.7 % (with the model 77.7 %), Jerusalem Talmud 68.2 % (62.4 %). On 26,125 words,
  the marks were those of the package crisp_diacritics 0.2.0.
- **FD-18, rules and model together**: tried and not kept. If the model decides between the texts and
  the rules where they differ, Rashi loses 0.4 % and the Jerusalem Talmud 0.3 %, and only the Mishnah
  gains (84.5 → 86.3 %), which is there with its points anyway. It would need both downloads.
- **FD-19, rules for Greek**: measured and not kept. Where texts and model are in doubt, the rules of
  Crisp Diacritics give 92.6 → 92.9 % on Euripides and Xenophon, for a download more.
- **Partly pointed Hebrew by the rules**: marks that are printed are now sorted as a font sorts them
  before the rules read them, a shin with a dot gets no second one, and joiners do not part a word.
  Before, about 5 % of the words in such texts differed from the package crisp_diacritics, now none of
  12,449. The rules are pinned at `e067acb0` (Jerusalem Talmud 68.2 → 68.5 %, Rashi 82.6 → 82.7 %).
- **FD-21, Hebrew and the Talmuds learn from each other**: until now nothing that was learnt from Hebrew
  served texts in Aramaic, and these got no rules. The Babylonian Talmud, which is not pointed, now takes
  its points from the Jerusalem Talmud, the Mishnah, the Bible and the rules. If nothing is installed, the
  longest tractate of the Jerusalem Talmud is offered. How sure the texts have to be against the rules
  now depends on how many words of a text they know. Jerusalem Talmud 68.5 → 81.9 % of the words right,
  or 76.6 instead of 70.6 % in passages that occur once; Mishnah 84.6 → 86.6 %; Rashi as before.
- **FD-22, model and rules together**: `folio get marks-rabbinic-hebrew` (12 MB, CC BY 4.0), our own,
  trained on the Bible, the Mishnah, Rashi and the Jerusalem Talmud. Beside the rules it reads the words
  that it is sure of. Two tractates of the Jerusalem Talmud (60,504 words) gain 75.8 → 79.3 % of the words,
  Rashi 82.9 → 84.0 %, six tractates of the Mishnah 86.4 → 86.9 %. A text that was marked by the rules alone can be marked again.
- **FD-25, texts of another tradition**: a model that is sure enough overrules texts that are sure only
  because they spell like the Mishnah of Kaufmann. The two tractates gain 79.3 → 80.3 %, Rashi on Leviticus 82.9 → 83.8 %.
- **FD-23, prose to learn from**: the app offers Sefer HaChinukh beside the Mishnah for later Hebrew, and
  points a text again that was pointed before it came. Rashi on Leviticus gains 83.4 → 85.4 %.
- **Models for points can be downloaded again** from the list of what helps with reading. It showed those that
  were missing as installed.
- **FD-27, what a model or text gains**: beside each model and text that helps with points, the app and
  `folio aids` say how many of 100 words were right in a test with it and without, given what is installed.
- **Second version of `marks-rabbinic-hebrew`**, which has also learnt from pointed legends of Project
  Ben-Yehuda. Without the rules, Rashi on Leviticus gains 82.4 → 83.7 %, with them 83.4 → 83.8 %. It reads the
  Aramaic of the Talmuds without the rules now, which only cost there: 80.8 → 82.0 %. Whoever has the first
  version keeps it until `folio get marks-rabbinic-hebrew` replaces it.
- **FD-28, the rabbinic model without the rules** now overrules texts that are sure, too, as it did
  beside them. Berakhot of the Jerusalem Talmud gains 76.4 → 82.1 % on a sample, Rashi on Leviticus 81.5 → 82.0 %.
- **FD-29, rules and model at the same time**: outside of browsers they read a text at once, not one after the
  other. Rules alone get 60,000 letters at a time, since opening them takes longer than reading.
- **Adding points is faster**: quotations are found in about a tenth of the time, and the native library
  is asked by several isolates at once, which took 10 instead of 28 seconds for 13,000 words. The results
  are the same.
- **FD-26, Sifrei Devarim, not done**: Sefaria ascribes its punctuation to Dan Be'eri, not its points, so
  the model for rabbinic Hebrew is not trained on it.
- **FD-24, fewer grey words**: a word on which texts, rules and model agree is no longer called doubtful.
  In Rashi on Leviticus 57.6 instead of 41.7 % of the words are sure, and still 95.5 % of these right.
- **FD-20, Rashi on the Pentateuch** (`folio get rashi`, 2.8 MB, public domain): a commentary with a
  passage for each verse, which the app shows beside the Bible. It is pointed, so others learn from it.
  On its Genesis and Leviticus (57,873 words) the other three books give 82.2 → 84.7 % of the words
  right, after `wlc`, `mishnah` and Shabbat of the Jerusalem Talmud. Study notes in Hebrew now run from
  right to left.
- **Hebrew abbreviations** such as ב"ד and גמ׳ stay without points, as editions leave them.
- **FD-12, the native library gives other readings**: the pin of CrispEmbed moved to `c82798a5`. For
  Greek (4,279 words of two speeches of Antiphon, after 21 other texts), the right reading is among
  those shown for 99.09 % of the words, before for 98.92 %. The chosen marks are the same.
- **Medieval source network, edition-gap dashboard, and permissive source-pack manifest (`MED-07/08`, `MED-10`, `MED-12`)**:
  added `SourceNetworkGraph` (`source_graph.dart`) with typed evidence edges, fail-closed checks on
  uncleared apparatus quotes and evidence-less verified links, hand-specific marginalia notes
  (`AnnotatedHandNote`), and historical-edition OCR comparison records (`EditionComparisonNote`);
  added `EditionGapDashboard` (`edition_gap.dart`) separating work counts, witness counts, clearance
  states, and canvas counts, wired into `MedievalSourcesPage` with German and French translations;
  added `SourcePackManifest` (`source_pack.dart`) with deterministic canonical JSON, per-layer
  permissive rights validation, and `gitMetadata` vs `approvedOfflineStorage` enforcement; bumped
  the pinned `CrispEmbed` commit in `native/build.{sh,bat}` to `c82798a5` (including DIA-08 word
  certainty and alternative readings).
- **Misread words of scanned books are put right**: "Correct misread words" in the menu of a scanned text, or
  `folio correct <text>` (assistants: `correct_misreadings`), compares it with well-proofread texts in its
  language and stores a corrected copy. It learns from the scan itself which letters are confused (`dafs` for
  `daß`, `spracli` for `sprach`, `ſacit` for `facit`, `quz` for `quæ`), joins words that a line or page has
  broken and parts those that ran together. What had been read is kept, and the app shows it with the word.
  With 50 works of the Fathers after Migne, 34,000 of 533,000 words were corrected in volume 158 of the Patrologia
  Latina, 49,000 of 878,000 in Bonaventure's second volume, and 69,000 of 315,000 in the Cusanus of 1514, in
  about 6 seconds each. Old prints keep their spelling (`vnum`, `siue`, `quæ`).
- **Schleiermacher's Plato with fewer mistakes**: all 31 works were made anew so, with some 26,000 words
  corrected, the names of the speakers put right, and without the numbers of pages and sheets.
- **What else a word may be, by the model**: a doubtful word that a model marked also names its next
  two readings, in the app, `folio marks` and `add_marks` ("by the model"), and in the marks stored
  with a text. Results are in [DESIGN.md](DESIGN.md#points-and-accents).
- **Schleiermacher's Republic beside the Greek**, from the edition of 1870 (`tool/platos_staat.py` leaves out its
  editor's notes); so all 31 works that he translated are there. The Meno no longer has two pages twice.
- **Checking a scanned text without six rows of buttons**: in `ProofreadPage` the passage, the
  jumps, OCR and what reads the scan, and the corrections stand in one bar, and the state of the
  passage and saving stay in view below the text. On a phone a missing scan takes one line. Models of
  several sizes that analyse the words of a language are one card with a menu (Latin had three), and
  long entries of a `ChoiceMenu` wrap. Suggestions for misread words no longer read the whole text
  again at every key (`OcrConfusions`), and correct the word itself, not its letters within another
  one. The server and OCR model settings are folded in.
- **Speakers in Plato begin a line**, in Greek and in the translations, and in the dialogues of Perseus such as
  Lucian's. The sections of Stephanus stay the passages, because Plato is cited by them and the translations
  stand beside the Greek by them. The names are a fixed list, since `Yes.` and `Certainly.` look like speakers.
  Checked against the Greek: all 63 sections of Jowett's *Euthyphro* and 241 of 249 of his *Sophist* have as many
  turns, and works that Socrates tells, such as the *Republic*, have none. Quick exchanges in the *Gorgias* and
  *Meno* stay as Burnet prints them, with dashes. Texts that are installed already keep their form until they are
  downloaded again.
- **Cross-references of the Bible**: below a verse the app lists the places that belong to it, the best first by
  the votes of readers, with their text: from the edition itself, or from another Bible where a New Testament
  does not have what it quotes. 340,000 places from OpenBible.info, most of them from the Treasury of Scripture
  Knowledge. They follow the count of the edition, so that Hebrew Psalm 51:3 has those of the English 51:1. The
  command line has `folio crossrefs`, assistants `find_cross_references`.
- **What dictionaries say about a passage**: below a passage the app lists the articles that cite it, with the
  words before the citation: at *Aen.* 4.545 `revello`, "to tear away, remove", and `Sidon`. The command line has
  `folio attested`, assistants `find_articles_citing`. A tap opens the article at the citation, which may be
  many screens down. Finding the marks of a text is quicker for it, too: all
  4,230 places in the *History of Animals* take 0.3 seconds instead of 4.5.
- **Hardened `crispstro.be` companion server, IIIF proxy, and live OCR spellcheck chips**:
  built zero-dependency Python 3.12 companion server in `server/` (`app.py`, `Dockerfile`,
  `docker-compose.yml`, `Caddyfile`, `README.md`, `test_server.py`, wired into CI) enforcing
  authenticated HMAC-SHA256 sessions, SSRF-hardened allow-listed `/api/iiif-proxy` (DNS/private-IP
  blocking, no redirects, MIME/size caps, disk cache, IP rate limit), validated
  `POST /api/contributions` (zip-bomb, path traversal, DTD/XXE, SHA-256, SPDX open-licence,
  per-user quotas), collaborative `GET/PUT` proofreading locks (`ETag`/`If-Match`, two-scholar
  validation rule), and quota-limited CPU Tesseract `POST /api/ocr`; wired `iiifProxyEndpoint` into
  `Shelf`, `SettingsPage`, and `ProofreadPage`, and added live confusion-pair OCR correction chips
  (`suggestOcrCorrections`) in `ProofreadPage`.
- **Incunabula/early-print discovery & work/authority registry (MED-03, MED-04) and PR #18 integration**.
  Added `incunabula.dart` (`BibliographicCatalogue`, link-out builders for GW/ISTC/VD16/VD17/VD18/BSB-Ink/USTC,
  `EditionRecord`, `PhysicalCopyRecord`, and `EditionCrosswalk` keeping copies, missing leaves,
  marginalia, and per-copy image rights distinct from shared edition IDs) and `authorities.dart`
  (`PersonAuthority`, `WorkAuthority`, `AuthorityRegistry`, `parseAuthoritySnapshotJson` enforcing
  fail-closed permissive rights on GND/Wikidata CC0, Biblissima Etalab 2.0, and Digital Scriptorium
  CC BY 4.0 snapshots while preserving homonyms and rejecting ambiguous auto-merges); integrated
  PR #18's rights-gated medieval facsimile browser (`medieval_sources_page.dart`,
  `app/assets/medieval_sources.json`, `tool/medieval_acquire.py`) with German/French l10n and
  analyzer fixes.
- **On-device CrispEmbed OCR, multi-provider BYOK Vision OCR, and CrispSorter-style bulk proofreading**:
  wired native `CrispEmbed` `NativeHtrEngine` (`crispembed_blla` + `ppocrv6` / `trocr` / `qwen35_ocr`
  Medusa) through `ModelStore` (`build.dart`, `build_io.dart`, `build_web.dart`), `Shelf`,
  `SettingsPage` (GGUF file pickers & engine selector), and `ProofreadPage` (automatic per-line
  `recognizeLines` when folio boxes exist or full-page `transcribeImage`); added pure-Dart
  `ocr_service.dart` supporting BYOK Vision OCR across both OpenAI/Gemini/Ollama/Mistral
  (`/chat/completions`) and Anthropic Claude (`/messages`) with automatic PNG/JPEG/WebP detection;
  adopted CrispSorter's bulk Find & Replace with preview + protected-term / proofread-passage guards
  (`previewBulkCorrection`, `applyBulkCorrection`) and confusion-pair fuzzy suggestions
  (`suggestOcrCorrections`) in `proofread.dart` + `ProofreadPage`, with EN/DE/FR i18n and unit/widget
  tests (`proofread_test.dart`, `ocr_service_test.dart`, `proofread_contribute_test.dart`).
- **OCR Proofreading Mode (`ProofreadPage`) & Translation/OCR Contribution Uploads (`ContributePage`)**:
  added pure-Dart non-destructive proofreading engine (`packages/folio_core/lib/src/proofread.dart`)
  with Wikisource-compatible four-state verification (`unproofread` / `problematic` / `proofread` /
  `validated`), raw OCR snapshot preservation (`ocr` annotations), line/page bounding-box remapping,
  word-level diffing (`proofreadDiff`), and deterministic quick fixes (`applyQuickOcrFixes`);
  added `buildContributionArchive` (`packages/folio_tools/lib/src/contribution.dart`) generating
  canonical `authors/<author>/works/<work>/...` checksummed `.crisp-contrib.zip` bundles with
  mandatory SPDX licence checks; added `ProofreadPage` (side-by-side `FolioScanView` / scan attach,
  live diff, status chips, Vision-LLM or custom `ocrEndpoint` trigger) and `ContributePage`
  (`.zip` export + direct HTTP server upload to configurable `hubEndpoint`, e.g. `crispstro.be`),
  wired into Reader `Options`, `ScreenPage`, and `SettingsPage`, with EN/DE/FR i18n and unit/widget
  tests (`proofread_test.dart`, `contribution_test.dart`, `proofread_contribute_test.dart`).
- **Medieval rights registry and BSB/SBB/UB Frankfurt IIIF adapters (MED-01, MED-02)**.
  Added fail-closed per-layer rights records (`RightsLayer`, `RightsStatus`,
  `RightsRecord`, `RightsRegistry`, `validatePermissiveRights`, `classifyLicenceUri`)
  in `folio_core` with attribution export and tightened `Licence.storeSafe` so
  `LicenseRef-Unknown` and no-derivatives licences are rejected for store builds
  (and added `LicenseRef-Etalab-2.0`). Extended `parseIiifManifest` to preserve
  `seeAlso`, `rendering`, `homepage`/`related`, and v2/v3 `structures` ranges; added
  BSB/MDZ, SBB Berlin, and UB Frankfurt provider URI builders, scoped source IDs,
  fail-closed offline pack assembly (`medieval_providers.dart`), and conditional HTTP
  manifest retrieval (`If-None-Match` / `If-Modified-Since` / `304 Not Modified` +
  SHA-256 checksum in `iiif_fetch.dart`). Bumped the pinned `CrispEmbed` commit to
  `1290a78b` and wired `CRISPEMBED_DIACRITIZER_GREEK_SPELLING` in `NativeMarker`
  for Ancient Greek (`grc`) models with fallback on older native libraries. Fixed
  `translate_test.dart` LatinCy widget selectors for the `sm`/`md`/`lg` model lineup.
- **DID-02 collocations, named collection filter, and phrase/UI audit fixes**: added
  background-frequency collocation scoring (`WordUsage.collocationsBefore` / `collocationsAfter`
  with `Frequency` / `Distinctiveness` toggle in `WordDetails`) and named collection filtering
  (`collectionsOf` / `collectionOf` in `folio_import`, collection filter chips for installed-text
  counts in `WordDetails`, with EN/DE/FR labels); fixed `PhraseStatistics` stopping n-gram
  counting early when a two-text comparison yields no surprising 2-grams despite surprising
  3–5-grams; replaced the uncancellable `Future.delayed` in `PhrasesPage` with a cancellable
  `Timer`, switched corpus/comparison pack loading to `openTransient`, and wired
  `ArabicTyping.finish` on submit; added Enter-to-insert on the Beta Code field in
  `ScriptKeysButton`; synced reader route URLs with `controller.comparedIn(_view)`; fixed
  `tool/test_mirror_assets_to_hf.py` root `unittest` import path and ignored `__pycache__/`;
  repaired `03173e1` regressions (missing `isArabic` import in `details.dart`, root `folio_tools`
  `dev_dependency` for `tool/benchmark_aligners.dart`, `CollectionsPage` filter bar wrapping so
  `Reset` never clips off-screen, and message-file formatting); and added unit and widget tests.
- **Crisp Diacritics OpenType fonts & complete reader Display/Options menu**:
  integrated `CrispStrobe/crisp-diacritics` fonts for all three classical scripts (all SIL OFL 1.1 /
  MIT, store-safe): `Niqqud Noto` for Hebrew & Aramaic (with OpenType stylistic sets `ss01`
  vowels-only, `ss03` known lexicon words only, `ss04` bare Tetragrammaton) and `Polytonic Gentium`
  for Ancient Greek (`ss02` breathings & iota only, `ss06` acute instead of grave) loaded on demand
  and cached offline in `Storage` (`diacritics_fonts.dart`), alongside bundled `Tashkeel Kitab` and
  `Poetry Kitab` for Arabic; exposed all Crisp Diacritics toggles in `SettingsPage` and expanded the
  reader's `Display` (`Options`) dropdown (`view_bar.dart`, `body.dart`) so every display option,
  font stylistic set, word-alignment control, and text capability (`Reading aids & models…`,
  `Check text & expand edition`, `Word & phrase statistics`, `Machine translation`,
  `Collate with witness`, `Inline citations`, `Folio scan`, `Save as a file…`) is accessible in one
  place; added `LicenseRegistry` entries, EN/DE/FR i18n, and unit/widget tests
  (`diacritics_fonts_test.dart`).
- **Multi-platform dual-flavour releases, Author→Work hierarchy, permissive morphology, WordStudy, and aligner benchmarks**:
  expanded `.github/workflows/release.yml` to build all supported platforms (Web, CLI for
  Linux/macOS/Windows, Android APK/AAB, Linux, Windows, macOS, and unsigned iOS IPA) in both
  **full open-licence** and **store-safe permissive** (`FOLIO_STORE_BUILD=true`) flavours, and
  added store-safe web build & Python tool unit test checks to `.github/workflows/ci.yml`;
  added canonical `Author → Work → Language → Source/Variant` grouping (`work_identity.dart`),
  author-grouped `LibraryPage`, `By author` / `By source` toggle in `CollectionsPage`, and
  same-work parallel filtering in `ReaderController` (never offering unrelated authored works for
  alignment); registered permissive `LatinCy la_core_web_md` (70 MB, MIT), `LatinCy la_core_web_lg`
  (283 MB, MIT), and `DictaBERT-joint` (710 MB, CC BY 4.0); added pure-Dart MIT Classical/Quranic
  Arabic morphological segmenter & root extractor (`arabic_morph.dart`), wired into `DetailView`,
  dictionary stem/root fallback, and Arabic statistical word alignment (`wordStem`); fixed
  `_WordDetails` so morphological analysis aids and additional dictionaries are always available
  even when Wiktionary is installed; added `WordStudy` (`word_study.dart`,
  `folio study` / MCP `word_study`, and `DetailView` dialog); added selectable word aligners
  (`Choose word aligner…`) and per-language Precision/Recall/F1/AER benchmark harness
  (`align_benchmark.dart`, `tool/benchmark_aligners.dart`); updated `PLAN.md`, `README.md`,
  EN/DE/FR i18n, and unit tests.
- **Word usage (DID-02)**. Counts of forms and lemmas, recorded analyses of the same
  form and frequent adjacent tokens with links to examples. Optional counts across
  installed texts report coverage. Dictionary articles share two columns when space permits.
- **Parallel search evaluation (DID-01)**. A local benchmark runs the four modes on
  Greek and Latin references, scores distinct passages and reports control hits. See
  [the archived parallel search guide](#checking-parallel-search) for scope and interpretation.
- **Places in dictionaries open the text**: a tap on `Il. 1.1` in the complete Liddell-Scott-Jones or in Lewis
  and Short shows the line and a translation from the library, or offers the text for download. Of 700,000
  citations with an address in the files of Perseus, 9 of 10 belong to works that the collections have. The
  packs keep them in the layer `places`; `folio define --places yes` lists them. Dictionaries count differently
  from texts in places (Cicero, Pliny, Plautus, songs in tragedies, single numbers after a full citation), which
  `PerseusPlaces` and `findCitedPlace` settle. Tried on 24 works: 97 to 100 % of the places are found where
  the edition is complete and has the numbers by which it is cited. Details in [DESIGN](DESIGN.md).
- **Inspect parallel passages (DID-01)**. Tap a match in either excerpt to highlight
  its partner. Both headings open the respective editions. The app, CLI and MCP share
  automatic, exact token, normalised spelling and strict lemma modes. Strict lemma
  matching skips texts without lemma layers and individual words without a lemma.
- **Parallel passages (DID-01)**. The command line now shows paired words and reference
  ranges. Structured results include both source records, token positions and the spelling
  key used for each form or lemma. Repeated keys pair in reading order. Ranking is unchanged.

- **Aristotle in Greek, English and German**: added the `aristotle` collection and
  `mirror_aristotle.py`: 47 works (including Porphyry's *Isagoge*) from The Aristotle Reader's
  CC0 line corpus; English facing translations for all 47 works (Reader primaries where
  worldwide PD clearance was verified, Perseus TEI CC BY-SA 4.0 for Metaphysics, Politics,
  Nicomachean Ethics, Poetics, Rhetoric and other unsafe primaries, and the Reader's
  column-aligned public-domain secondaries: Owen for *Categories*, *De Interpretatione* and
  *Posterior Analytics*, Wallace for *De Anima*); and three Project Gutenberg German
  translations by Rolfes (*Topik*, *Erste Analytik*) and Gudemann (*Poetik*). Rows are aligned
  per Bekker column with canonical line milestone annotations (`1094a1`, …); Greek lines are
  dehyphenated. Derived JSON and raw PG files are mirrored under
  `authors/<author>/works/<work>/<source>/`; snapshot `tool/aristotle_works.json`;
  HF commit `f6bef50` (1,835 variants, 767.5 MB). English packs are download-only; Greek and
  German are store-safe. Extended Aristotle citation patterns beyond the five original works
  (Categories, Analytics, Topics, Poetics, Rhetoric, Eudemian/Magna Moralia, natural works and
  more).
- **Arabic words read by a model are no longer all doubtful**: the share that the reader sees for
  `marks-arabic` and `marks-hebrew` is now how often such words were right, measured on texts that
  the models did not learn from. Before, 998 of 1,000 Arabic words were grey. The marks themselves do
  not change. Texts that were marked before keep their old shares until marks are added again, which
  the app offers for them (or `folio add-marks`). Greek and older Hebrew are as they were. Details in [DESIGN](DESIGN.md).
- **Downloads that did not work**: the STEPBible lexicons `lsj` and `tbesg` could not be downloaded since
  24 December, because their address was encoded twice; a test asks all addresses of the catalogue now.
  94 of the new works after Migne had no packs, without which browsers cannot have them. They are at
  Hugging Face now.
- **The complete Liddell-Scott-Jones and Lewis and Short** (`lsj-full`, `lewis-short`): 116,000 Greek
  and 51,000 Latin words with their places, from the files of the Perseus Digital Library (CC BY-SA 4.0,
  not in store builds). Until now the app had full articles for the 5,624 Greek words of the Bible only,
  and for Latin a list of words. Each meaning has its line, vowel lengths are kept, and other spellings
  such as `adclamo` lead to their article. As long articles begin with forms and places, dictionaries now
  show the first translation of each main meaning above them (`gloss` in the answer of `define`). `PerseusLexicon` reads the
  files; `folio_tools/tool/dictionaries.dart` makes the packs, which are at Hugging Face.
- **Books of Project Gutenberg with their chapters** (`importGutenberg`): the 21 philosophical works
  had come in as paragraphs in a row, Kant's Critique of Pure Reason as 1,461 of them. Parts, books,
  chapters and sections are now told by their headings, also where an introduction or appendix
  stands between them, so that a paragraph has a reference such as `2.4.1` and headings stand above
  the text. Lucretius has his verses line by line, printed page numbers are marks, and tables of
  contents and the notes of those who made the files are left out. Checked on all 21 files: nothing
  else is lost, and every passage is in its place. Hume no longer has a translator.
- **Lexicon and phrases over many texts reviewed**: the lexicon of the app and of the command line
  is now one (`Lexicon` in `folio_core`). It took words that differ only in their accents or points
  for the same: εἰς and εἷς, עִם and עַם; 1,340 entries of the Hebrew Bible were such mixtures. They
  are apart now, each leads to its own places, and the page can be searched by meaning too, with the
  screen keyboard. It reads one text after the other and shows how far it is. Phrases over several
  texts are counted by the same code as those of one (`PhraseStatistics.of`, which replaces
  `PhraseCorpus`): the SBL New Testament, Herodotus and the Septuagint in 0.6 instead of 5.6 seconds,
  the King James Bible with Clarke's commentary in 3.5 instead of 28.
  A search for an exact form (`lemma=λαός`) also finds the words that a text encodes in another way.
  It had left them out where the text has both: 11 of 8,984 times καί in the SBL New Testament.
- **CLI/MCP `phrases` and `lexicon` commands, `Shelf.canHold` store-safety, and 14-column `Work` layout**:
  added `phrases` (MCP `find_phrases`, single-text, comparative `--against`, and multi-text
  `PhraseStatistics.of`) and `lexicon` (MCP `corpus_lexicon`, cross-corpus lemma frequency, work coverage,
  POS, and diacritic-insensitive filtering) to `folio_tools`; separated `Work.group`/`description`
  (columns 12–13) from single-book Bible `book`/`numbering` (columns 10–11) so Plato shelves and
  single-book Bibles coexist cleanly; enforced `LocalModel.storeSafe` inside `Shelf.canHold`;
  localised `LexiconPage` language dropdown via `trLanguage`; and added unit tests across
  `folio_core`, `folio_import`, `folio_tools`, and `app`.
- **Philosophy translations, lexicon, corpus phrases and licence audit**: added
  `philosophy-translations` (21 Project Gutenberg public-domain translations of Aristotle,
  Epictetus, Marcus Aurelius, Seneca, Lucretius, Descartes, Spinoza, Kant, Hume and Nietzsche,
  plus six Schleiermacher German Plato OCR volumes from Internet Archive; 27 works, 14.8 MB,
  HF commit `8e8c398`). Added a corpus-wide lexicon page over installed analysed texts, corpus
  scope for the recurrent phrase index (`PhraseStatistics.of`), and grouped Plato collection shelves
  with blurbs and disputed-work labels. Corrected greCy model licences to CC-BY-NC-SA 4.0
  (code MIT; treebank-derived weights; non-store, store builds hide NC/SA model offers), and
  documented Morpheus (MPL-2.0 via perseids-tools/ikelos; PerseusDL CC BY-SA 3.0 US) and LSJ
  (Perseus CC BY-SA 4.0 full; STEPBible TFLSJ CC BY 4.0 subset).
- **Multi-column comparison for all parallel works & comprehensive unit/widget tests**: generalized
  `ReaderController.toggleColumn` / `compareWith`, `_ViewBar`, and `_Reader` so simultaneous
  three-or-more-column comparison and `/read/a,b,c/REF` deep links work for all parallel editions
  (e.g. Plato Burnet + Loeb + Jowett, Augustine, Idealism, Quran), not only Bibles; extracted pure
  `nativeTranslateRequest` in `folio_translate` with unit tests for Marian, MADLAD, and
  M2M-100/WMT21 payloads; added `machinesFor` and `allModels` metadata integrity unit tests in
  `folio_tools`; added widget tests for `TranslatePage`'s backend picker, `LibraryPage`'s
  quick-search bar, and 3-column non-Bible deep links; and added Python unit tests in
  `tool/test_mirror_assets_to_hf.py`.
- **Localised library filter, translated doubt reasons, and CrispEmbed pin (`4757079d`):**
  updated `LibraryPage` quick-search (`app/lib/pages/library_page.dart`) to match localised titles,
  editions, and language names (`trLanguage`) alongside original metadata and ISO codes; translated
  HTR/translation doubt reasons in `ScreenPage` (`app/lib/pages/screen_page.dart`) via `trMessage`;
  and bumped the CrispEmbed pin in `native/build.sh` and `native/build.bat` to `4757079d` (PR #352
  Medusa numpy fix, word-alignment registry entries, LightOnOCR-2 HF parity, and opt-in
  multi-threaded quantization).
- **Matching no longer fails at a long passage of its own**: a translation with more than some 160 sentences in
  one place that the source does not have, such as pages scanned twice, ended in an error.
- **Schleiermacher's Plato beside the Greek**: thirty works of the `plato` collection in German, as finished
  packs from `cstr/crispfolio-sources`, all but the Republic, whose scan can hardly be read.
- **Schleiermacher's Plato, divided like the Greek**: `tool/schleiermacher.sh` finds each dialogue in the scanned
  volumes and gives it the sections of Stephanus, linked word by word (`tool/match_volume.dart` does so for any
  volume, and tells if two works claim the same words). A translation keeps its first and last sentences if a
  scan has broken them to pieces.
- **The app matches sentences by their meaning too**: when a translation is divided differently, the app offers
  the model with the question whether to match, uses one that is there, and says if the result is doubtful. Between `reliable` and
  `doubtful` there is now `approximate`, for free translations whose places can be off by some sentences.
- **Translations find their place in a volume, and say how sure that is**: `folio align` finds a dialogue
  in one of Schleiermacher's volumes, or the New Testament in a whole Bible, and leaves the rest out. A
  model for the search by meaning helps where parts are missing (`--semantic`), known places too
  (`--anchors`). `reliable` is now tried out on sentences that were not learnt from, and doubtful stretches
  are named. Measured on Plato with hidden sections by `tool/alignment_benchmark.dart` (docs/DESIGN.md).
- **Eriugena's Dionysius, his opponents, and Boethius' Aristotle**: 94 more works in Latin after Migne, 1.9 million
  words. `migne-carolingian` (now 142 works) has Eriugena's translation of Dionysius the Areopagite, Prudentius, Florus,
  Hincmar and Ratramnus on predestination, Agobard, Lupus and Gerbert; `migne-fathers` (now 171) Boethius'
  translations of Aristotle, Marius Victorinus and Fulgentius. `importMigne` reads verses without brackets
  (`VERS. 3.--`), a Roman number after a missing one, and `CAPUT. VII`, by which *De civitate Dei* 12.7 and chapters
  of three other works of Augustine were not found.
- **Eriugena, Alcuin, Rabanus Maurus and Paschasius Radbertus in Latin, after Migne** (collection
  `migne-carolingian`): 74 works, 4 million words, with the columns of Migne and the pages of the editions of Froben
  and Sirmond. Packs for browsers in `cstr/crispfolio-sources`, with better ones of 17 works of the fathers. `importMigne` reads columns of
  volumes with three digits, counts paragraphs below numbers with long texts, keeps both versions of a letter that
  begin alike (Leo's 12th had lost a part of the first), and no longer takes a verse as in *Psal. XXXVIII, 2 et
  seq.* for the page of an older edition (125 verses were missing in Ambrose's *De officiis*).
- **On-device WMT21 & M2M-100 translation, backend picker, multi-column Bible URLs, in-app edition expander, and library quick-search**:
  wired optional `source` language forwarding through `Translator.translate` (`folio_translate`,
  `NativeTranslator` `m2m100` backend, and `translatePassages` in `folio_tools`) and registered
  `wmt21-en-x` (`WMT21 dense-24-wide en→x`, MIT), `wmt21-x-en` (`WMT21 dense-24-wide x→en`, MIT),
  and `m2m100` (`M2M-100 418M`, MIT) GGUF models; added a `Backend` selector dropdown with
  installed/size status and `(i)` `showModelAbout` metadata in `TranslatePage` plus a 1-tap
  `Machine translation` action in `ReaderPage`'s `AppBar`; extended `ReadRoute` / `readerRouteName`
  with comma-separated multi-column deep links (`/read/luther,vulgata,sblgnt/GEN.1.1`) synced live
  with open parallel Bible columns; added an in-app deterministic `Expand edition` dialog (`FH-3a`,
  long-s, ligatures, vocalic V, TSV abbreviations and spelling map) in `ScreenPage`; added a
  quick-search filter bar to `LibraryPage` with 1-tap jumps to full-text search and pre-filled
  `CollectionsPage`; updated EN/DE/FR i18n and unit/widget tests.
- **The Plato Reader corpus and parity features**: mirrored 36 Burnet Greek works (CC0),
  36 public-domain Loeb English translations (Perseus TEI, CC BY-SA 4.0) and Jowett's
  edition for 12 works, 84 variants at 13.1 MB, with row-level Stephanus section citations
  and printed speaker labels; catalog at HF commit `60ca162`. Added a recurrent phrase
  index (2–5 words, distinctiveness scoring, filters, sort, compare with another text) and
  an on-screen Greek keyboard with Beta Code input. Greek works are store-safe; translated
  rows are download-only.
- **Gregory the Great, Leo, Isidore, Boethius and Hilary in Latin, after Migne**: 50 more works, 1.7 million words,
  in the collection `migne-fathers`, now "Latin church fathers, after Migne" with 145 works; packs in
  `cstr/crispfolio-sources`, folder `packs/`. `importMigne` can leave out a Greek translation printed beside the
  Latin (`!grc`), prefers the number given for a page to a misprinted heading, no longer takes *Luc. II, 1-14.*
  for a paragraph and divides books printed as one paragraph. The 95 earlier packs stay byte for byte the same.
- **Scholarly reader UX, multi-column Bible comparison, source search, and technical metadata**:
  replaced the multi-row reader `SegmentedButton` + `_OptionsBar` chips with a single compact
  horizontal dropdown row (`Reading view`, `Compare` / `Translation`, `Display`) in
  `app/lib/pages/reader/view_bar.dart`; added direct multi-column Bible comparison (e.g.
  `Lutherbibel | Vulgata | GNT` aligned by versification, with column header bar and quick-install
  core source Bibles) in `controller.dart`, `row.dart`, and `body.dart`; shortened reader and
  library empty-state prose behind `(i)` help buttons; enriched `showAbout` and `showModelAbout`
  behind `(i)` buttons with Pack/Model ID, BCP 47 language code, reference scheme/versification,
  layers, annotation counts, SHA-256, and revision; replaced vague model descriptions (`Search by
  meaning in about a hundred languages`, etc.) with exact upstream model identifiers (`multilingual-e5-small`,
  `multilingual-e5-base`, `MiqraBERT`, `MADLAD-400-3B-MT`, `OPUS-MT`, `PhilBerta-WordAlignment`,
  `UGARIT`, `Ichkil 0.3.0`, `Nakdimon 2.0.0`, `odyCy`, `greCy`, `LatinCy`, `DictaBERT`, `spaCy`);
  upgraded `CollectionsPage` with unified catalogue+collections search, Collection/Language/Licence
  dropdown filters, and `(i)` provenance dialogs; updated EN/DE/FR translations and widget tests;
  and added `tool/mirror_assets_to_hf.py` for offloading heavy `gh-pages` assets to Hugging Face.
- **Manuscript doubt inspection in `ScreenPage` and `FolioScanView`:** Added a `Doubts (N)` tab to
  `ScreenPage` (`app/lib/pages/screen_page.dart`) whenever a pack carries `doubt` annotations (e.g.
  from `folio transcribe`, `folio expand`, or `folio translate`), listing passage ref, confidence,
  reason, and diplomatic text with tap-to-jump; added a cross-folio `Next doubt` button to
  `FolioScanView` (`app/lib/parts/folio_scan.dart`) that steps across folio boundaries directly to
  the next doubtful line; added German/French translations and widget tests in `screen_test.dart`
  and `folio_scan_test.dart`.
- **Catalog layout, unvocalized Greek and Hebrew, and hadiths**: merged `origin/main` and open
  PR #11 (Migne Greek works, Augustine/Ambrose/Jerome/Bede, citations/ witnesses/ manuscript
  review) with the medieval-sources lane; brought in the unmerged `FD-7` measurement commit.
  Rebuilt `cstr/crispfolio-sources` at `d531800` in the author/work/source/variant layout (1,627
  files, 716.1 MB) and added `idealism-edition` (305), `byzantine-nt` (27), `greek-nt-editions`
  (135), `ben-yehuda` (715), `tosefta` (33), `sefaria-classics` (10), `midrash` (21),
  `minor-tractates` (13) and the download-only `hadith` collection (9 unvocalized Arabic books,
  ODbL 1.0). Audited ghazali.org and excluded it: all rights reserved, no redistribution.
- **Native HTR, CrispEmbed pin (`429a63d2`), and CI fixes:** Updated `native/build.sh` and
  `native/build.bat` to CrispEmbed `429a63d2` (including `HTR-04` `ENC-PSL/Medusa0.2Line-4B`,
  diacritics/license-gate fixes, direct sentence-matching word alignment, and MSVC fixes); exported
  `qwen35_ocr_set_max_tokens` and `qwen35_ocr_is_medusa02` in `native/crispembed.cmake`; fixed
  `NativeHtrEngine` to pass `nullptr` when `--prompt` is empty (preserving `Medusa0.2Line-4B` and
  `OvisOCR2/3` trained default prompts), check exact recognizer/segmenter symbols upfront via
  `NativeHtrEngine.supports`, and list unset Qwen3.5/Medusa env gates on `qwen35_ocr_init` failure;
  skipped cache reads under `transcribeManuscript(..., redo: HtrRedoMode.all)`; and fixed
  `packages/folio_tools/test/latin_arabic_test.dart` package-relative fixture paths when run from
  the repository root in CI.
- **Orthography QA screen, edition-layer export, and QuotePage Arabic typing**: added `ScreenPage`
  (`app/lib/pages/screen_page.dart`) reachable from `ReaderBar` (`Check text`) to run `screenPack`
  and `spellingCandidates` (`FH-3a`) offline in the Flutter app with Diplomatic/Edition layer
  switching, per-category filters, jump-to-passage, and variant search; added `edition` layer
  support with provenance credits to `exportText`, `folio export --edition=yes`, and `ExportPage`;
  enabled Latin-to-Arabic typing on `QuotePage` when Arabic texts are installed; added German and
  French translations and tests in `tools_test.dart` and `screen_test.dart`.
- **Audit fixes after merging recent branches**: fixed `CitationMatcher._places` `FormatException`
  when a Latin `PL` edition specifies a column range (`ref.split('.').last`), fixed `RangeError` in
  `ArabicTyping` when clearing or shortening text past the active word start, made Arabic font and
  wordlist loading retryable after transient errors in `ArabicLetters` and `Shelf`, and preserved
  Arabic case endings when Poetry Kitab (`Metre`) is scanning a vocalised verse.
- **Arabic in Latin letters, vowel signs and metre**: search fields and the dictionary turn
  `mar7aba` into مرحبا and offer other spellings; the reader can show Arabic in Tashkeel Kitab
  (vowel signs by the rules of the font) or Poetry Kitab (metre of vocalised verses). See
  [DESIGN.md](DESIGN.md#app).
- **Words broken at the end of a line in TEI texts** are joined, as in texts read by OCR, also across marks of
  lines, columns and pages: in the Patrologia Latina selections one word in 25 was in two pieces (`Grego- rius`),
  so that neither search nor dictionaries knew it. Counted in 200 files of the five collections of CTS texts:
  29,000 words joined in the Patrologia Latina, 1,200 in First1KGreek, 600 in the Latin texts of Perseus.
  Hyphens that belong to a word stay (`twenty-two`). Texts downloaded before keep the old form until they are
  downloaded again.
- **Ambrose, Jerome and Bede in Latin, after Migne** (collection `migne-fathers`): 95 works, 3.2 million words
  in 22,800 passages. `importMigne` now also knows commentaries cited by chapter and verse of the Bible
  (*In Matth.* 1.18), poems cited by line, letters whose first paragraph has no number, and texts without
  numbers below the chapter, whose paragraphs it counts. It finds misprinted chapter numbers by their
  neighbours, turns the page numbers of Vallarsi and the Maurists into marks, and keeps once what a page has
  twice. Three more letters of Augustine have their paragraphs. Browsers get the packs from
  `cstr/crispfolio-sources` (`Collection.madeAt`), at a fixed commit.
- **Augustine in Latin, after Migne** (collection `migne-latin`): 97 works from fixed versions of the
  pages of Latin Wikisource, 4.2 million words in 18,600 passages, cited as usual: *Conf.* 1.1.1,
  *Trin.* 8.6.9, *en. Ps.* 32.2.1.1, *ep.* 105.3. New among them are the sermons on the Psalms,
  *De Trinitate* by book and chapter, *Contra Iulianum* and the late writings on grace. `importMigne`
  finds books, chapters and paragraphs by the words that Migne printed, as the pages have no
  markup for them; the columns, which fifteen of the works have, are
  marks (`32.661`). Phones and computers build a work from
  Wikisource if our site has no pack; browsers may not read that server, so `tool/dictionaries.dart`
  makes packs of all of them for the website (`Collection.alsoMade`).
- **Vetera Novis divided as it is cited**: 235 of the 321 works had passages of more than 1,000
  words, up to 42,387; all of Plato's *Apology* was one. `importVeteraNovis` makes a passage of each
  verse and each page of Stephanus (`2.4`, `17a`) and otherwise of each paragraph, and finds places in
  Aristotle by Bekker's lines (`402a5`): 305,000 passages instead of 50,000. Chapters have the
  number in their heading; the one used before was the place in the file, so Acts 2 was cited as 1.
  *City of God*, *Confessions* and *On the Trinity* are left out: their Latin files have no text.
  Texts downloaded before keep the old division until they are downloaded again.
- **Texts of the Bibliothek der Kirchenväter**: `importBkv` divides them by lines, which are their
  paragraphs; the *Légende dorée* was four passages, one of 446,872 words. In Benedict the page
  numbers and notes, which stuck to the words (`241Lausche`, `Herzens2`), are at their place again.
- **Words broken at the end of a line** are joined in texts read by OCR (Migne, Bonaventure,
  Cusanus): one word in thirty was in two pieces, so that neither search nor dictionaries knew it.
  Hyphens that the text also has inside a line stay (`lui-même`).
- **Our own mirror at a fixed commit**: the 360 works from `cstr/crispfolio-sources` could not be
  downloaded any more after its folders were rearranged; `_mirrored` in `collections.dart` names the
  commit. `generate_works.py` no longer deletes the lists of collections whose names begin alike.

- **Medieval, Migne, Cusanus, SCTA, and Vetera Novis collections + HF `cstr/crispfolio-sources`
  mirror**: integrated seven new collections (`bonaventure`, `public-domain` including Nicholas of
  Cusa’s Paris 1514 *Opera*, `vetera-novis`, `vetera-novis-sa`, `scta`, `patrologia-latina-migne`
  covering all 221 volumes, `patrologia-graeca-migne` covering all 161 volumes), SCTA TEI and OCR
  boilerplate importers (`scta.dart`, `ocr.dart`), `FOLIO_STORE_BUILD` store-safe licence filtering
  across catalogue, collections, and reading aids (preserving parallel `Future.wait` loading),
  German/French translations for all new collections, and transient peer-pack loading plus stale
  cache eviction in `app/lib/parts/citations.dart`.
- **Diplomatic/edition reader toggle and witness collation UI in the app**: added persistent
  `Shelf.showEdition` and an `Edition text` toggle in the reader options bar whenever a pack carries
  a deterministic `edition` layer (`FH-3a`), wired through `PassageText` and `WordDetails` (showing
  the diplomatic or edition counterpart beneath the headline whenever they differ); added
  `CollationPage` (`app/lib/pages/collation_page.dart`) reachable from `ReaderBar` (`Collate`) to
  run `collateWitnesses` (`COL-1`) offline between any two installed witnesses or between a pack's
  diplomatic `text` and `edition` layers, with agreement stats, spelling/punctuation toggles,
  per-kind filters, jump-to-passage, and witness opening; added German and French translations and
  widget tests in `app/test/collation_test.dart`.
- **FH-3, High-accuracy local HTR models, `--redo=doubtful`, and LLM/semi-diplomatic `folio expand`**:
  exported `math_ocr_*` (medieval TrOCR) and `qwen35_ocr_*` (`Medusa0.2Line-4B`) conditionally
  alongside Kraken BLLA and PP-OCRv6 in `native/crispembed.cmake`; extended `NativeHtrEngine`
  (`packages/folio_translate/lib/native.dart`, `src/htr.dart`) with GGUF `general.architecture`
  auto-detection (`ppocrv6`, `trocr`, `qwen35`) and targeted `HtrLineRecognizer.recognizeLines`
  without re-segmentation; added `--redo=doubtful`, `--engine`, and `--prompt` to `folio transcribe`
  (`transcribe.dart`, `cli.dart`); added model-backed `folio expand` (`--model` / `--recognizer`)
  and `expandManuscript` (`packages/folio_tools/lib/src/expand.dart`, `services.dart`) supporting
  both BYOK LLM services (`ServiceExpansionBackend`) and local semi-diplomatic HTR
  (`HtrExpansionBackend`, e.g. `tridis_v2`) to derive a separate, provenance-tagged linked pack
  with preserved `page`/`line` coordinates while leaving the diplomatic base pack byte-for-byte
  immutable (alongside FH-3a's deterministic rule-based `folio expand`). Verified with
  `packages/folio_tools/test/expand_test.dart`, the full `folio_tools` suite, and
  `dart run tool/licence_check.dart --require-app`.
- **CIT-2, Citation links and explorer in the app**: added app-level citation resolution,
  `Expando`-cached whole-pack graph index, and preview snippets (`app/lib/parts/citations.dart`);
  rendered verified inline citations in `PassageText` with category-coloured underlines (Scripture,
  Classical, Scholastic) and direct tap-to-open navigation to the cited passage while keeping word
  taps and text selection intact; added passage-level **Citations** and **Cited by** backlink
  sections with excerpts in `PassageDetails` (`app/lib/parts/details/citations.dart`); added the
  whole-text `CitationsPage` explorer (`app/lib/pages/citations_page.dart`) reachable from
  `ReaderBar` with Cites/Cited-by toggle, category and work filters, and jump-to-passage actions;
  added German and French translations and widget tests in `app/test/citations_test.dart`.
- **COL-1, General two-witness word collation**: added pure-Dart anchor-based two-witness word
  collation (`collateWitnesses`, `CollationReport`, `CollationFlag`, `CollationKind`) in
  `packages/folio_core/lib/src/collate.dart` using two-stage exact + historical `spellingKey`
  alignment over `sameWords` (handling 1-to-2 and 2-to-1 word splits, separate `text`/`edition`
  layers, and passage subsets) to report omissions, insertions, substantive substitutions, spelling
  variants, and opening quotation-mark / square-bracket (`[ ]` vs `( )`) mismatches; exposed via
  `folio collate` / MCP `collate_witnesses` in `packages/folio_tools`, with VM + Chrome unit tests.
- **FD-7, fewer doubts without case endings**: added `readingsWithoutArabicCaseEndings` and
  `caseEndings` handling in `AddedMarks.of` (`packages/folio_core/lib/src/marks_layer.dart`) so
  hiding Arabic case endings merges readings that differ only in final *iʿrāb*, combines their
  shares (without summing across separate model and text-lookup distributions), removes duplicate
  alternatives, and clears doubt once the merged share reaches `sureShare`. Wired through
  `folio marks`, `folio read`, `PassageText`, `InterlinearText`, and `WordDetails`, with unit and
  widget tests in `marks_test.dart`, `tools_test.dart`, and `points_test.dart`.
  Measured on words held out from learning: of the words with a reading, those with a share of at
  least 90 % rise from 60.7 to 73.5 % in four suras (right without endings: 99.3 % before and
  after), and from 54.6 to 63.6 % in Ruth, Jonah and Mark of Van Dyck (89.1 before, 90.0 % after).
- **FH-3a, Deterministic diplomatic → edition expansion and orthography QA screens**: added
  pure-Dart editorial tools (`parseAbbreviationTable`, `parseSpellingMap`, `parseAllowList`,
  `expandDiplomatic`, `screenPack`, `spellingCandidates`) in `packages/folio_core/lib/src/edition.dart`
  supporting literal/token/regex abbreviation tables, longest-match house spelling maps with `KEEP`
  shielding and proper-name allowlists, provenance-tagged `edition` layer generation (keeping `text`
  strictly diplomatic), mechanical QA checks (abbreviation marks, long s, typographic ligatures,
  mixed scripts, hyphen seams, vocalic `V` in all-caps Latin), and intra-text spelling-variant
  candidate discovery; exposed via `folio screen` / MCP `screen_text` and `folio expand` / MCP
  `expand_diplomatic` (including `--abbreviations=@file`, `--spelling=@file`, `--allow=@file`) with
  VM + Chrome unit tests.
- **CIT-1, Inline citation parser and "Who cites whom" backlinks**: added pure-Dart citation
  parsing and verified cross-pack link resolution (`findCitations`, `resolveCitations`,
  `citationGraph`) in `packages/folio_core/lib/src/citations.dart` covering biblical (Latin/Vulgate,
  English, German, French, Roman-numeral prefixes and chapters), scholastic (`Summa Theologiae`,
  `Summa Contra Gentiles` with attribution guards against Cajetan/Scotus), and classical/patristic
  (Aristotle with Averroes/Commentator guards, Augustine with explicit attribution for shared
  titles, Boethius, Anselm, Pseudo-Dionysius) references; exposed outgoing links and incoming
  "cited by" backlinks via `folio citations` / MCP `find_citations` in `packages/folio_tools`, with
  VM + Chrome unit tests.
- `folio transcribe` keeps earlier pages only if image, models and settings are the same, and says so
  if the installed CrispEmbed cannot read manuscripts. The apps ask for its functions only if the
  CrispEmbed they are built with has them.
- **FH-2, Native CrispEmbed HTR bridge and `folio transcribe`**: exported `crispembed_blla_*`,
  `ppocrv6_ocr_*`, and `stbi_load_from_memory`/`stbi_image_free` in `native/crispembed.cmake`;
  added pure-Dart HTR models (`packages/folio_translate/lib/src/htr.dart`) and persistent
  cancellable `NativeHtrEngine` worker isolate (`packages/folio_translate/lib/native.dart`)
  supporting `band` and `polygon-mask` line crops; added resumable, cancellable
  `transcribeManuscript` and `folio transcribe` (`packages/folio_tools/lib/src/transcribe.dart`,
  `cli.dart`) handling local images/folders and IIIF manifests and emitting strictly diplomatic
  packs with per-line coordinates, confidence, doubt annotations, and model provenance. Verified
  with unit/resume/IIIF tests and a live FFI run against `libfolio_crispembed.so` +
  `kraken-blla-base` F16 + `kraken-ppocrv6-small` F16.
- Comparing translations (`compareTranslations`) allows for the ways in which Bibles count verses.
- **Native engines on iOS come as frameworks**: the App Store refuses apps with single `.dylib`
  files. `native/build.sh ios` makes a `.framework`, which Xcode embeds and signs. Not yet tried on
  a Mac.
- **Translation evaluation harness (`evaluate_translation.dart`)**: added pure-Dart
  `compareTranslations`, `chrfScore` (chrF-4), and `wordF1Score` in
  `packages/folio_tools/lib/src/evaluate_translation.dart` evaluating translation packs against a
  source text and printed reference using CrispFolio's `Doubt` checks (with reference baseline,
  per-doubt breakdown, and clean vs doubtful chrF calibration) plus Markdown and JSON output, a CLI
  runner (`packages/folio_tools/tool/compare_translations.dart`), and unit tests in
  `packages/folio_tools/test/evaluate_translation_test.dart`.
- **Search by meaning finds topics of one to three words**: the passages that have the words, also
  in other translations, show where to look (`Meaning.directionIn`). French topics in Luther's
  Bible: 38 % of the first ten verses are right, before 9 %; English ones 32 %, before 12 %.
- **FH-4, Folio image viewer in the app**: added `FolioScanView` and folio geometry parser
  (`app/lib/parts/folio_scan.dart`) reading `page`, `line`, `doubt`, and marginal `note`
  annotations from ALTO/PAGE XML (and future HTR) packs, with interactive zoom/pan, line-polygon
  and baseline overlays, low-confidence doubt highlighting, IIIF/HTTP and local scan image loading,
  and bidirectional line sync; integrated side-by-side (desktop) and top-split (phone) into
  `ReaderPage`, rendered recognition-confidence doubts in `row.dart` and `passage_details.dart`,
  excluded line geometry from `†` marks, added German and French translations, and added unit and
  widget tests in `app/test/folio_scan_test.dart`.
- **Native engines build and bundling for iOS, Windows, and macOS**: added `WIN32` (`.def` exports,
  MSVC/MinGW flags, `PREFIX ""`) and Apple `@rpath` install-name support in `native/library.cmake`
  and `native/crispembed.cmake`; added `ios` (`iphoneos`/`iphonesimulator`) and `windows` targets
  to `native/build.sh` plus `native/build.bat` (auto-detecting MSVC via `vswhere`); wired optional
  native engine bundling into `app/windows/CMakeLists.txt` and `Embed Native Engines` build phases
  in `app/macos/Runner.xcodeproj/project.pbxproj` and `app/ios/Runner.xcodeproj/project.pbxproj`;
  added iOS library lookup (`nativeLibraryPath`) and multi-platform path tests in `folio_translate`.
- Fields for searches, quotations and notes run from right to left when Hebrew or Arabic is typed.
- **Search by meaning finds typed sentences better**: what a query says of its language and kind is
  taken away before it is compared (`withoutStyle`), and typed Hebrew and Arabic loses its vowel
  signs, as the texts do. The right verse comes first for 83 to 89 % between Luther and the King
  James Bible, before 59 to 80 %, and for 74 % between two Qur'an translations, before 53 %; the
  table is in DESIGN. The search takes a third of the time.
- **Search by meaning without the wait**: nine large Bibles (Hebrew Bible, Septuagint, Greek New
  Testament, Vulgate, Luther, King James, Segond, Reina-Valera, Van Dyck) no longer need 15 to 40
  minutes of preparation. Their directions are a download of 3 to 14 MB, and verses like one in
  such a text are found without a model. They serve only for exactly the same words.
- **Finished packs for the largest texts**: the Hebrew Bible is a download of 17 MB instead of 84,
  Swete's Septuagint 9.5 instead of 58, the Berean Bible 9 instead of 86 and the Heidelberg
  inscriptions 11.5 instead of 260. In a browser, the Hebrew Bible takes 3 seconds instead of 31, and
  220 MB of memory. Where the site has no pack, the sources serve as before.
- **Works of the Patrologia Graeca** (collection `patrologia-graeca-works`): 1,985 Greek works from 102
  volumes and parts, 21.9 million words, each with its author and cited by the columns of Migne:
  `585.2` is the second paragraph in column 585. "Go to" also takes `585 B`. Until now there were
  only whole volumes, cut into paragraphs without the columns. Lines that the text recognition was
  unsure of are marked as doubtful. Citations such as `PG 3, 585 B` and `PL 32, 661` in other texts
  lead to the passage, in Augustine after Migne too.
- **Citations and witnesses reviewed**: a tap on a passage opened every text of the library, up to 30
  seconds on the thread that draws. Now `canBeCited` tells from author and title which texts can be
  meant, they are opened one after the other, and the work is done in slices. Verses are mapped
  between ways of counting (Ps 50 of a Latin author is Ps 51), parts of the Summa and of *Contra
  Gentiles* are found, and Plato and Aristotle by the pages of Stephanus and Bekker. Witnesses are
  compared chapter by chapter; the page offers texts in the same language, shows how far it is, and
  says if two texts are not the same work. German quotation marks (`»…«`) are known.
- **Manuscripts reviewed**: Münster names verses in two ways (`B02K1V1`, `Mark.1.1`); both are read.
  ALTO and PAGE lines are counted per column, and PAGE tables and nested regions are kept. `folio
  transcribe` finds finished pages by their image, not by their place in the selection. `folio
  expand`: `--folios` takes ranges as `folio transcribe` does and keeps the other folios; another
  model, mode or corrected source expands again, with the right credit; `--id` never overwrites
  another text; rules also find letters whose marks are written apart.
- **Shelf, marks and models reviewed**: additions to one text wait for each other, where the later one
  undid the earlier. A resumed download must be of the same file, and models are checked by their
  SHA-256. What was prepared for the search by meaning goes with the words it was made for. In
  browsers the readings of a model for marks reach the worker. A store build never installs a text
  whose licence stores do not allow. Arabic: *huwa* and *hiya* keep their last vowel, tanwin is
  transliterated, and the text beside follows the choice of case endings. The files of
  `marks-older-hebrew` and `marks-greek` are on Hugging Face now, and all models for marks are
  taken from a fixed address.
- **SCTA and credits**: words with variant readings keep the reading of the edition, and words go on
  over the end of a line. Three SCTA files hold no text and are left out (210 works). Credits name
  the site a text comes from; the volumes of Migne's Patrologia Graeca from the Internet Archive are
  marked as Latin, since their text recognition knew no Greek.
- **Reader on phones**: all menus of the bar above the text are in sight at 320 px, as symbols where
  words have no room. A long text opens before it is checked. The menu of texts to compare with
  offers the Greek New Testament (its name was wrong, so it never did), no Hebrew Bible beside a
  Gospel, and a translation in the language of the app. The details of a text say in words how its
  places are named.
- **Single books of the Bible**: the 162 books of the Greek New Testament and the 73 of the Vulgate
  from Vetera Novis are cited like whole Bibles (`MAT.5.3`), so they are compared, searched and
  found like them. All 35,809 verses of the Vulgate match the Clementina; of the 39,768 Greek ones,
  39,696 are in Nestle 1904, and the others are differences of the editions.
- **Menus in place of rows of buttons**: the screen keyboard has no buttons for languages above the
  keys. A globe beside the space bar opens a menu with the keyboards, Beta Code and the switch for
  Arabic in Latin letters, which had a row of its own under every search field; the space bar names
  the keyboard. `ChoiceMenu` (`app/lib/parts/common.dart`) is one small button for a choice of
  several and replaces the chips on the pages for collation, checks, citations (now with all works,
  not only twelve), names, search in one text, manuscripts of a verse, translation and settings.
  The page for quotations has the screen keyboard too.
- **Screen keyboard for more scripts** (`app/lib/parts/script_keys.dart`): Hebrew, Arabic, Persian,
  Urdu, Ottoman, Syriac and Coptic as well as Greek, with the layouts of crisp-diacritics.
- **Phrases and the Greek keyboard reviewed**: phrases are counted once, in 0.6 seconds or less for a
  whole Bible, and then only sorted and searched, also by later words. In a comparison the search
  covers all of them, and shows how often the other text has them. Split words (King James, Hebrew)
  count as one. On the keyboard a breathing can follow the accent, and every key has a name for
  screen readers; its button is only there for Greek.
- **Edition Deutscher Idealismus by pages**: the numbers of its divisions only say how deep they are,
  so passages had places such as `1.head51` and up to 17,798 words. `importPaged` cites page and
  paragraph instead (`91.2`). Words, paragraphs and footnotes that a page cuts in two are whole
  again. Marked hyphens (93,100 in Jacobi, Maimon, Reinhold and Schulze) are no longer in the words,
  and running titles are no longer between them. Texts that are installed keep the old
  places until they are downloaded again.

## 2026-12-24

- **Words linked automatically**: a translation that is put beside a text gets its words linked
  without a tap, by the model for Greek and Latin if it is there; the models are finished files of
  116 and 272 MB, no longer downloads of 543 and 1,116 MB that are converted on the device; CrispEmbed
  does the work where its library knows single words (newer than 0.17.21), over four times as fast.
- **FD-3 and FD-6, Models for points and accents**: `folio get marks-arabic`, `marks-hebrew`,
  `marks-older-hebrew` and `marks-greek`, the last two trained by us in CrispEmbed. They read the
  words that the texts leave in doubt, in `marks`, `add-marks` and the app, with the native library
  or in Dart, also in browsers. Of the words of the Bible, 76.2 % are right instead of 71.8 %; of
  works by four Greek authors that were not learnt from, 96.9 % instead of 84.8 %. `mishnah` is a pointed
  Mishnah to learn from. Results are in [DESIGN.md](DESIGN.md#points-and-accents).
- **Big texts need less memory**: the tables of `wlc` and `bsb` are read line by line from their
  bytes (`Loader.lines`), and the builder of packs keeps equal values once (`SharedStrings`). The
  Hebrew Bible needs at most 668 MB in a browser, before 1,639, and 347 MB on a computer, before
  754; the Berean Bible 290, before 675. The packs are the same to the byte.
- **App languages, French (`fr`)**: added French (`Français`) as the third UI language across
  `app/lib/words/{french.dart,french_messages.dart,french_titles.dart}` (100 % parity for UI
  strings, package error/status messages, catalogue titles, and grammatical terminology),
  generalised `app/lib/words/words.dart` to table-driven language dispatch with French number
  formatting (`\u202F` thousands separator, comma decimal), added French biblical book names,
  reference formatting (`Jean 1,1–18`), and input aliases in `packages/folio_core/lib/src/refs.dart`,
  included `shelf.activeLanguage` in offered catalogue dictionaries on `LibraryPage`, and extended
  `words_test.dart`, `language_test.dart`, and `core_test.dart` to verify full German and French
  parity.
- **FD-5b, Arabic case endings in the app**: added persistent `Shelf.showCaseEndings` setting
  (`settings.json`), `Case endings` (`Kasusendungen`) `FilterChip` in the reader options bar for
  vocalised Arabic texts (leaving Persian/Urdu/Ottoman untouched via `hasCaseEndings`), wired
  `caseEndings` through `PassageText`, `InterlinearText` (Arabic text + transliteration), and
  `WordDetails`, added `Case endings` switch on `ExportPage`, and added phone/desktop widget tests
  in `app/test/points_test.dart`.
- **FH-1, ALTO/PAGE XML and IIIF importers**: added diplomatic ALTO v2–v4 and PAGE XML (`PcGts`)
  importers (`packages/folio_import/lib/src/alto.dart`) preserving folio/column/line references
  (`12ra.1`), line coordinates/polygons, low-confidence doubt annotations, and marginalia as
  anchored notes; added IIIF Presentation v2/v3 manifest parser (`iiif.dart`) with
  `manuscripta.at` helper and folio-range selection; wired `alto` and `page` auto-detection into
  `import_text.dart`, `CorpusImport`, and German UI messages.
- **Variants, Single-manuscript transcriptions from Münster**: added Gregory-Aland witness
  mapping (`manuscriptDocId`), NTVMR TEI transcription URLs (`manuscriptTranscriptAddress`),
  `teiraw` XML parser (`manuscriptTranscripts`) handling split verses, supplied text, and scribal
  corrections, and `importManuscriptTranscript` in `packages/folio_import/lib/src/manuscripts.dart`;
  added `--witness` to `folio manuscripts` / `manuscript_readings`, interactive witness chips and
  diplomatic transcription viewer beside the text in `app/lib/parts/details/passage_details.dart`,
  German translations, and unit/widget tests.
- **Correction to FD-5a**: the switch for case endings also took the final *i* that links Persian
  words. It is for Arabic only now (`hasCaseEndings`).
- **FD-5a, Arabic case endings (core, CLI)**: added `withoutArabicCaseEndings` in `marks_layer.dart`
  (stripping final Arabic case and mood vowels *iʿrāb*, including accusative tanwīn before bare alif
  and alif maqṣūra, while keeping shadda, sukūn, and single-letter particles), wired `caseEndings`
  through `shownWord`, `markedText`, `stretchText`, `transliterate`, `InterlinearUnit.transliteration`,
  `exportText`, `folio export --case-endings=no`, and `read`/`interlinear`/`marks` (`case_endings: no`),
  with VM and Chrome unit tests.
- **TUSTEP non-Latin scripts and footnotes**: fixed two-character combined marks after `%` in
  Arabic and Greek (such as shadda + kasra `%>//` and `%>""`, Greek `%)/..`), isolated script state
  inside inline footnotes, apparatus, and margin notes (`TustepDecoder.decodeIsolated`) so notes
  inside `#G+`/`#H+`/`#A+`/`#T+`/`#Y+` neither inherit nor leak script switches, fixed even-caret
  escaping (`^^@F+`) and hyphenation after combining marks, and added Greek, Hebrew, Arabic,
  Coptic, Syriac, and multi-line footnote tests in `packages/folio_import/test/tustep_test.dart`.
- **FH-0, Medieval HTR benchmark harness**: added `tool/htr_benchmark.py` with stdlib ALTO v4 /
  PAGE XML ground-truth extraction, IIIF Presentation v2/v3 folio fetcher (`manuscripta.at`
  support), leakage-aware Split A (ÖNB Cod. 4135 & 4680, Zenodo `14524944`) vs held-out Split B
  scoring (strict NFD/NFC/folded CER & WER, hallucination-loop rate), lazy runners for
  `kraken-ppocrv6`, `TrOCR_Manicule_2026`, `tridis_v2`, `Medusa0.2Line-4B` and optional BYOK
  expansion, plus offline unit tests (`self-test`).
- **Correction to IMP-07**: the page with all collections asked for its 16 lists one after another,
  3.5 s with 150 ms for each answer. They come side by side now.
- **FD-5, Added marks in files and Latin letters**: `folio export --marks=yes` and a switch in the
  app write a text with the points or accents that were added, and say who added them. The
  transliteration uses them, too: *al-ḥamdi* instead of *alḥmd*. `read --marks=yes` shows them on
  the command line, which it did not, and lists the doubtful words.
- **Correction to IMP-12**: a tile on the start page, the collections and the import page stayed in
  the old language after a switch. A test now opens every page at once and compares.
- **Corrections to IMP-09 and IMP-24**: a key that the secure storage refuses stays in
  `service.json`, where it was lost at the next start; on macOS the app uses the keychain that
  needs no entitlement, since the other refused every key. Ctrl+C ends the command line within a
  second again, also `folio mcp` and long computations, which had stopped to hear it.
- **IMP-25, Modularise `commands.dart` and `catalogue.dart`**: split `packages/folio_tools/lib/src/commands.dart`
  into core types/helpers (`commands.dart`), text/translation specs (`commands/text_commands.dart`),
  and study/reference specs (`commands/study_commands.dart`), and split `packages/folio_import/lib/src/catalogue.dart`
  into `CatalogueEntry`/assembly (`catalogue.dart`), biblical texts (`catalogue/biblical.dart`),
  lexicons/commentaries/forms (`catalogue/lexicons.dart`), and literary/epigraphic/Islamicate
  corpora (`catalogue/corpora.dart`), preserving exact command and catalogue ordering.
- **IMP-09, Secure API key storage and debounced settings**: added `SecretStore`
  (`app/lib/data/secrets.dart`, `secrets_io.dart`, `secrets_web.dart`) backed by
  `flutter_secure_storage` (BSD) on iOS, Android, macOS, Windows, and Linux; kept `service.json`
  keyless with one-time legacy plaintext key migration and serialised writes in `Shelf`; added
  `Shelf.previewService` and 400 ms debounced persistence (flushing on submit, provider change,
  and dispose) in `ServiceSettings` with German helper text and tests in `app/test/shelf_test.dart`.
- **IMP-24, CLI `SIGINT` cancellation and engine cleanup**: added `CancellationToken.current` /
  `runWithCancellation` zone binding in `cancel.dart` (shared with `McpServer`), wired
  `ProcessSignal.sigint` to cooperative cancellation in `cli.dart` (cancelling `folio get` HTTP
  transfers, batch `folio import`, and zone-aware commands with exit code `130`), and implemented
  `Closeable` (`FolderLibrary.close()`) in `folder.dart` to release cached native engines on exit,
  with unit tests in `packages/folio_tools/test/cancel_test.dart`.
- **IMP-23, Harden binary model and weight parsers**: added bounds checks, recursion/size caps,
  4-byte alignment checks, protobuf wire-type validation (VM and JS/Chrome-safe), pickle bounds/
  step limits, and safetensors header/offset validation across `msgpack.dart`, `model.dart`,
  `sentencepiece.dart`, `torch_file.dart`, `byte_input.dart`, `convert.dart`, and
  `convert_bert.dart`, with corrupt-input and fuzz tests in `folio_analysis` and `folio_translate`.
- **IMP-10b, Cancellable background jobs in the app**: wired `CancellationToken` and clean
  isolate/worker teardown through `build.dart`, `build_io.dart` (cooperative cancel for pack/model
  downloads and model-backed word linking; immediate isolate kill for CPU-only linking/additions;
  forwarded `cancel` to `analyseText`), `build_web.dart`/`office_web.dart`/`jobs_web.dart`/`worker.dart`,
  `Shelf` (`cancelDownload`, `cancelModelDownload`, `cancelLinking`, `cancelAdding`, and cleanup on
  `dispose`), and cancel controls in `StatusBar`, `OfferTile`, `ReadingAids`, `ModelOffer`, and
  reader `_OptionsBar`, ignoring `CancelledException` without error notices, with unit and widget
  tests in `app/test/shelf_test.dart`.
- **FD-4, Points and accents in the app**: "Add the vowel points that this text leaves out" among
  the aids of a Hebrew, Arabic or Greek text, `folio add-marks` and `store_marks` in the tools,
  and `read --marks=yes`. They are kept in two layers beside the text, with the edition and place
  they were copied from, or how likely each is. Doubtful words are grey, a tap shows the
  other readings, and a switch hides it all.
- **IMP-08, Decompose `Shelf` and stop rebuild storms**: added scoped `AppearanceNotifier`,
  `LibraryNotifier`, `MarksNotifier`, and per-task `TaskProgressNotifier` `ValueNotifier`s in
  `app/lib/data/shelf_notifiers.dart`; scoped `MaterialApp` in `app/lib/main.dart` to
  `Shelf.appearance`, routed intermediate download/model/linking/addition/translation/preparation
  progress ticks exclusively through `Shelf.progress` (`status_bar.dart`, `offers.dart`,
  `reader/body.dart`, `meaning_page.dart`, `translate_page.dart`), and added rebuild-isolation
  tests in `app/test/shelf_test.dart`.
- **IMP-12, Scoped localisation and pluralisation**: added `FolioWords` with
  `LocalizationsDelegate` (`FolioWords.delegate`, `FolioWords.of(context)`) and `plural`/`trPlural`
  helpers in `app/lib/words/words.dart`; removed the full-Element-tree rebuild walk in
  `app/lib/main.dart` and wired `Shelf.activeLanguage` into `MaterialApp.locale`; updated plural
  call sites (`home.dart`, `marks_page.dart`, `collections_page.dart`, `import_page.dart`),
  `PageFrame`, and `words_test.dart`.
- **IMP-10a follow-up**: a request that is stopped while the server prepares its answer ends at once
  and its connection too. Before, the whole file was still downloaded unseen (200 of 200 MB in the
  trial, now 4 MB).
- **IMP-10a, Cooperative cancellation in `folio_tools`**: added `CancellationToken` and
  `CancelledException` (`packages/folio_tools/lib/src/cancel.dart`) with `delay()` and stream
  `bind()` cancellation; wired cooperative cancellation through `persistently`/`answerTo`,
  `download` (rolling back reported bytes on abort), `downloadModel` and `FolderLibrary.getModel`
  (preserving resumable `.part` files), `analyseText` (killing spawned worker isolates immediately
  on cancel), and `McpServer`, with unit tests in `packages/folio_tools/test/cancel_test.dart`.
- **IMP-11b, Extract `ReaderController`**: extracted `ReaderController` (`app/lib/pages/reader/controller.dart`)
  from `app/lib/pages/reader/body.dart` covering anchor/current passage tracking, jump history,
  parallel text loading/compatibility, view mode resolution, word-link counterparts, and pack
  reload updates, with direct unit tests in `app/test/reader_controller_test.dart`.
- **IMP-11a, Modularise `services.dart` and `export.dart`**: split `packages/folio_tools/lib/src/services.dart`
  into core client (`services.dart`), provider registry (`services/providers.dart`), and protocol
  adapters (`services/adapters.dart`), and split `packages/folio_tools/lib/src/export.dart` into
  dispatcher/shared helpers (`export.dart`), plain-text/HTML/Markdown/CSV/JSONL formatters
  (`export/text_formats.dart`), TEI XML (`export/tei.dart`), and DOCX (`export/docx.dart`).
- **IMP-19, Web deep linking and URL routing**: added `FolioRoute` parsing and formatting in
  `app/lib/data/routes.dart`, wired `onGenerateInitialRoutes`/`onGenerateRoute` into `FolioApp`,
  synced tab, search (`#/search?q=...`), marks (`#/marks`), and reader (`#/read/<id>/<ref>`) URLs
  via `RouteSettings` and `SystemNavigator.routeInformationUpdated`, with unit and widget tests in
  `app/test/routes_test.dart`.
- **IMP-21, Importer and query hardening with corrupt-input tests**: added checksum verification
  (`verify: true`) and `FormatException` wrapping for decompression/XML errors plus binary bounds
  and Unicode scalar checks across `dictionary.dart`, `sword.dart`, `docx.dart`, `documents.dart`,
  `tei.dart`, and `tustep_file.dart`, along with `corrupt_input_test.dart` and randomized
  `Query.parse` fuzz tests.
- **IMP-18, Desktop and web keyboard shortcuts**: added `Shortcuts`/`Actions` bindings in
  `HomePage` (`Ctrl/Cmd+K` for Search, `Alt+1`–`5` for tabs) and `ReaderPage` (`Ctrl/Cmd+K` for
  Go-to, `Ctrl/Cmd+F` for in-text search, `Ctrl/Cmd+B` to toggle bookmark, `Alt+Left`/`Alt+Right`
  for jump history, `Esc` to close the detail pane), with widget tests in `reader_test.dart`.
- **IMP-19 and IMP-17 follow-ups**: an address with damaged characters (`#/read/x/%E0%A4%A`) opens
  the list of texts instead of an empty page. What goes wrong with files, backups, downloads and
  services is said in German; a test finds messages without it.
- **IMP-22, Hebrew prefixes by rule**: vowels of the prefixes follow the rules of grammar
  (`marks_prefixes.dart`) instead of words that begin with the same letter. On the test books 50 %
  of the words marked this way are right instead of 26 %, 71.8 % of all words instead of 70.7 % (68.8 %
  without them); the share shown is measured on the texts learnt from, and a guess that would mostly
  be wrong is not made.
- **IMP-17, Bookmarks and notes JSON backup and restore**: added versioned JSON export/import
  (`marksAsJson`, `marksFromJson`) in `app/lib/data/mark.dart`, merge-safe `Shelf.importMarksBackup`
  preserving existing notes and active reading places, backup/restore controls on `MarksPage` and
  `SettingsPage`, German translations, and round-trip/validation tests.
- **FD-1 & FD-2 follow-ups**: added Hebrew inseparable-prefix vocalisation fallback (learning
  prefix pointing and stripped stems in both directions, handling begadkefat dagesh lene and
  dagesh forte) in `marks.dart`, and spelling-variant quotation matching and mark transfer
  (Hebrew plene/defective `ו`/`י` and Arabic hamza variants) in `marks_quoted.dart`.
- **IMP-15, Web worker memory, streaming model storage, and crash recovery**: streamed 100 MB model
  chunks directly into IndexedDB via `ChunkedStorage`/`_ChunkedWorkshop` (`storage_web.dart`,
  `jobs_web.dart`) instead of buffering ~3x RAM; guarded missing chunks and wired `onerror` in
  `_DatabaseStorage`; cleared `Jobs._links` after `finish` and bounded `Jobs._engines` LRU;
  respawned crashed workers lazily in `Desk` (`office_web.dart`); transferred owned `ArrayBuffer`s
  zero-copy in `worker.dart`, `office_web.dart`, and `build_web.dart`.
- **IMP-14, Storage write serialisation, URL/entity safety, and export escaping**: serialised
  per-key writes/deletes with unique temp files in `_FolderStorage` (`storage_io.dart`) and
  persisted text size on `onChangeEnd` via `Shelf.previewTextSize`; encoded individual path
  segments in `woerterbuchAddress` and guarded Unicode scalar range in `decodeWoerterbuchText`
  (`commands/reference.dart`); quoted unsafe YAML frontmatter scalars in Markdown export and
  expanded CSV formula-injection guarding (`[-=+@\t\r]`) in `export.dart`.
- **Correction to IMP-16**: calls of an assistant that store something are done one after another
  again; an analysis taken over from another edition had been overwritten by a second call that ran
  at the same time. Calls that only read still run side by side.
- **IMP-16, MCP server hardening and progress/cancellation**: caught `Object` in `McpServer.handle`
  so Dart `Error`s return JSON-RPC `-32603`; marked `translate` (`machine_translate`) `online: true`
  and aligned `serverInfo.version` to `0.2.0`; added concurrent line dispatch in `folio mcp` with
  MCP `notifications/cancelled` and `notifications/progress` (`_meta.progressToken`) support for
  long-running commands (`prepare_meaning_search`, `translate_whole_texts`).
- **IMP-20, Corrections to IMP-03, IMP-05 and IMP-06**: `FolderLibrary` keeps one encoder for each
  model (each search by meaning had left a session of 170 MB behind); native sessions are given back
  after five minutes without work and opened again when needed, and closed before a model is removed
  (`Closeable`); one row of four attempts for a download (`persistently`), where attempts within
  attempts had made 128 requests and taken 35 s without a network; bytes of a broken attempt are not
  counted; a half-loaded model goes on only from the same address and as long as each attempt gets
  further; a text replaced while the old one is read no longer comes back from the cache.
- **IMP-13, Repo metadata, app CI formatting, and stricter app lints**: switched GitHub default
  branch to `main` and populated repo description, homepage, and topics; added `app/` formatting
  check to `.github/workflows/ci.yml`; enabled `strict-inference`, `cancel_subscriptions`,
  `close_sinks`, and `unawaited_futures` in `app/analysis_options.yaml` (fixing `shelf.dart`);
  added `.github/workflows/release.yml` for `gh-pages` web deployment and cross-platform CLI
  release binaries.
- **IMP-07, Per-collection deferred work indices**: converted `folio_import/lib/src/works/works.dart`
  (and `tool/generate_works.py`) to per-collection `deferred` imports so each collection's work
  index loads on demand instead of pulling the entire ~1.7 MB catalogue as one chunk.
- **IMP-06, Download resilience and integrity**: added request/stream timeouts and transient error
  retries in `download.dart` and `models.dart`, resumable `Range` downloads for `.part` model
  files via `ResumableWorkshop`/`FileWorkshop`, and optional SHA-256 verification for prebuilt
  packs and models.
- **IMP-05, Bounded Pack LRU cache**: added `Pack.byteLength`, a byte-budgeted `PackCache` LRU
  and `TransientLibrary` (`openTransient`/`openOnce`) in `folio_tools`, wired into `FolderLibrary`
  (256 MB cap) and `Shelf` (96 MB cap), and updated multi-text `search` to avoid retaining
  transiently scanned packs.
- **IMP-03, Native FFI lifecycle and safety**: kept persistent worker isolates with open native
  sessions in `NativeTranslator` and `NativeEncoder` (serialized per-unit requests, explicit
  `close()` + `Finalizer`, safe stream cancellation without killing mid-FFI, `onError` wiring),
  and added null-pointer guards in `native/crispasr/translate.cpp`.
- **IMP-04, Pack and archive performance**: binary-searched `Pack.page()` and indexed prefix
  lookups in `Pack.find()`; decoded zip archives once and enforced a 512 MB uncompressed size cap
  in `CorpusImport`; removed redundant `PackBuilder.from(pack).build()` serialization round-trips
  in `_lemmas`, `_analyse`, and `_meanings`.
- **IMP-02, CI gates and lints**: added `--app`/`--require-app` to `tool/licence_check.dart` and
  wired it into the CI `app` job so app dependencies are no longer skipped; added formatting,
  Chrome browser tests (`folio_core`, `folio_translate`), and web/worker build checks to
  `.github/workflows/ci.yml`; enabled `strict-inference`, `unawaited_futures`,
  `cancel_subscriptions`, and `close_sinks` in `analysis_options.yaml`.
- **IMP-01, Storage and binary safety**: fixed IndexedDB `_clear` inclusive upper-bound deletion
  bug (`storage_web.dart`), added filename and pack ID validation against path traversal in
  `_FolderStorage`, `PackInfo.fromJson`, and `FolderLibrary`, and added bounds/alignment checks
  with corrupt-input tests for `Pack.open`, `GgufFile`, and `MeaningIndex.read`.
- **TUSTEP footnotes** (`2015939`): footnote files (`%1` at the start of a line) are imported as
  notes, as the TUSTEP manual describes them.
- **Translate notes** (`03a8db7`): notes are translated alongside passages, including footnotes in
  Word documents.
- **German catalogue titles** (`3ec4648`): German titles and editions for all works in the
  catalogue (`app/lib/words/german_titles.dart`), verified by `app/test/words_test.dart`.
- **Named entities in Greek, Latin, German, English and French** (`dbcc01e`, `cc704f9`, `7671eab`):
  `NameTagger` (including `UGARIT/grc-ner-xlmr`), CLI/MCP commands, and `NamesPage` in the app.
- **FD-2, diacritics from an edition** (`46b6597`): words standing in an installed text with the
  same letters take its marks, naming the source edition and place.
- **FD-1, diacritics from the texts we have** (`6599654`): `folio marks` and MCP `add_marks`,
  measured in [DESIGN.md](DESIGN.md#points-and-accents).
- **Hebrew word links measured** (`746394b`): measured on aligned Bibles and learnt from linked
  Bibles (`folio_tools/tool/bible_links.dart`).
- **Word links with PhilBerta and Ugarit** (`b274a4f`): neural word alignment models converted
  on-device and integrated into `folio align` and the app.
- **Translations in Word layout and coarser divisions** (`7f7b779`, `8ea2545`, `2449849`):
  translations divided less finely than their source align sentence-by-sentence in the reader,
  CLI, MCP and Word exports, preserving formatting and layout.

## Earlier work consolidated from the plan

- **Releases and sources.** Tagged builds cover the web app, CLI and platform
  apps. Apple store builds filter share-alike and noncommercial resources.
  The catalogue includes 210 SCTA texts, Cusanus’s 1514 *Opera* volumes 1 and 3,
  221 Latin and 161 Greek Migne volumes, and the two Vetera Novis collections
  (238 permissive and 80 share-alike works). The mirror tools use the catalogue
  paths maintained by `tool/build_hf_catalog.py`.
- **Texts by tradition.** The catalogue added `byzantine-nt` (27),
  `greek-nt-editions` (135), `ben-yehuda` (715), `tosefta` (33),
  `sefaria-classics` (10), `midrash` (21), `minor-tractates` (13) and
  nine unvocalized Arabic hadith books under ODbL 1.0 outside store builds.
  Aristotle’s 47 Greek works have facing English translations. Three German
  translations use Bekker columns and line milestones.
- **Hebrew readings.** On five Bible books held out from training on the rest
  of `wlc` and `mishnah`, the rabbinic model scored 77.0% and `marks-older-hebrew`
  scored 76.7%. On seven rabbinic samples the model scored 76% and the rules
  scored 81%. Choosing among known forms accounted for 55% of errors.
  [Reweighting the candidates](DESIGN.md) did not improve the result.
- **Morphology.** The store review covered LatinCy, the small Greek odyCy model,
  MACULA Hebrew and both DictaBERT joint models. Converted greCy models remain
  non-store downloads. In the [Arabic pilot](../tool/arabic_camelbert/README.md),
  retaining candidate lists helped coverage more than the encoder improved
  first choices. Marked case forms of `النبوة` became unknown tokens. The
  part-of-speech model suggested a tag for `من` absent from the candidate list.
- **Scholarly tools.** The shared work hierarchy connects the catalogue, installed
  texts and facsimiles. The reader gained multi-column links, dictionary citations,
  independent morphology suggestions, offline Arabic root search, aligner selection,
  on-device translation, edition expansion and phrase statistics.
  [Reader benchmarks](READING_BENCHMARKS.md) cover parallel search and word usage.
  Cited ranges and EpiDoc gained round-trip tests. The
  [metre checks](HEXAMETER.md#plato-and-printed-pauses) include suggested and
  alternative pauses.
- **Medieval witnesses.** The [acquisition inventory](MEDIEVAL_ACQUISITION.md),
  [publication log](MEDIEVAL_TEXTS.md) and [Munich audit](MED_MUNICH.md) record
  four codices, 1,344 scans and 34 fragment images. Clm 26897 has anchors at
  scans 92–93. MED-13/14 added 60 historical OCR files at revision
  `66d7ade7dfa9a2a1c9a4dc119eae75a3b9d42579` and verified three Latin Dionysius
  variants. [Albert XIII and XIV](MED_ALBERT.md) have 63 outline entries and
  17 reversible heading corrections. Sentences I has 46 checked openings and
  two entries after gaps. [MED-17–23](MEDIEVAL_ETEXTS.md) records edition-level
  evidence and pinned TEI for four additional sources.
- **OCR and contributions, phases 1 and 2a.** On-device and provider OCR,
  proofreading with protected bulk changes, contribution archives, the companion
  service and [OCR model integration](LECTOR_CRISPEMBED.md) are detailed in
  the dated entries above.

---

## Archived development notes and reference walkthroughs (moved from README.md and PLAN.md)

The detailed snapshots, command recipes, and feature walkthroughs below were moved out of `README.md` on 2026-12-29 to keep the top-level README focused and scannable while preserving every historical detail and reproducible check.

### Dataset snapshots and historical collection notes

- The library includes [140 Arabic reading texts](hq-arabic-etexts.md) and [14 Hebrew and Aramaic editions](hq-hebrew-etexts.md) (e.g. search for إخوان الصفا for all four volumes or Narboni for his commentary on Maimonides).
- Edition-specific pins on `cstr/crispfolio-sources`:
  - [Source snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/76acb123673ed714576ae4ca84b9eb70591af9f9) (also preserves Galen’s original scholarly TEI and twelve vocalized Arabic CSV editions, including the three [Thaqalayn texts](ARABIC_THAQALAYN.md)).
  - [Classical supplement](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/660d2884fd8702ae64c0862a62ff211a5e475a20).
  - [Dense supplement](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/8346d7ae9212e6d7517a0836b02aa7cea7e69278): nine independently byte-verified CC BY 4.0 e-texts (131,964 Arabic words), including six modern Arabic translations with named translators/reviewers and 91–98% marked words (not classical prose gold).
  - [Graeco-Arabic Studies collection](DCGAS-ARABIC.md): 15 original scholarly TEI editions (255,645 reader-counted Arabic words) at a separately verified HF revision, optional Tier B downloads only.
  - [Scholarly TEI collection](SCHOLARLY-TEI.md): twelve HumaReC trilingual manuscript witnesses (CC BY 4.0) and two paired CERES dialectical-logic editions (CC BY-SA 4.0), independently byte-verified at HF revision `28c0237b6077a7f6321ed44fddd5b1fbfd0e802a`; reader rows retain supplied passage references and source rights.
  - [Verified historical snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/d11db1a9ffda71abe68f26daa5afb88e03022364): 37 pointed Hebrew editions from Sefaria, 35 historical Arabic and Judaica OCR witnesses, seven PDF facsimiles under “Medieval manuscripts and early prints”, and 68 Arabic source variants (including scripture and speech transcriptions); rights and provenance in [historical sources guide](historical-arabic-hebrew-sources.md).
- `folio works` searches Perseus, First1KGreek, GLAUx, Diorisis, the Latin and Greek church fathers (Ambrose, Jerome, Augustine, Leo, Boethius, Gregory the Great, Isidore, Bede, Eriugena, Alcuin, Hincmar and others by book, chapter and paragraph, councils, the Mozarabic liturgy, 1,985 Greek works by the columns of Migne), fragments of the Greek historians, papyri, inscriptions, LacusCurtius, The Latin Library, Syriac, Coptic, the Mishnah, and both Talmuds.
- Transferring GLAUx morphology/syntax onto Perseus texts:
  ```sh
  ./folio get glaux.0059-027
  ./folio analyse tlg0059.tlg027.perseus-grc2 --from=glaux.0059-027
  ./folio syntax tlg0059.tlg027.perseus-grc2 530
  ```
- Bible aids include the SBLGNT apparatus, the Hebrew Old Testament Text Project (`hottp`), parallel passages, study notes in four languages, and dictionaries of meanings, people, places, animals, plants, and things (`folio aids sblgnt`).

### Reading plans, comparative topics, and passage evidence walkthrough

- Reading plans & comparative topics ([guide](SCRIPTURE_PARITY.md)):
  ```sh
  ./folio usage sblgnt
  ./folio plan sblgnt --days=30
  ./folio themes creation
  ```
- **From a passage to its evidence:** Open **Texts → Browse → Religious scriptures and sources** (filter by source type, language, title, or **Downloaded only**; under **Hadith** choose **Vocalized** or **Unvocalized**, e.g. `vocalized Bukhari`). The home shelf keeps the last five texts at hand.
- In a Bible or Quran, **Study current passage** follows reading position on wide screens (**Pin passage** holds it) and stays anchored on phones, remembering the last study task per edition:
  - **Words:** Analysis in the current edition, lexical lookup with **Back to passage**, single-verse stepping within ranges, **Inspect words in another edition**, and **Bible dictionaries** (single dictionary or **All dictionaries**).
  - **Compare:** Matching passages, **Inspect words** using the parallel edition’s verse numbers, **Side by side**, and **Find editions**.
  - **Notes:** Separates personal notes, installed commentaries, and embedded edition material; starring sets group priority; **Browse chapter notes** filters by reference (source or reader numbering) or text and follows one source across chapters.
  - **Readings:** Textual evidence (some Greek manuscript readings require an explicit online request).
  - **Related passages:** **Find similar passages** (shared words) or **Search by meaning** (excludes selected verses from the same edition).
- **Build word search** & **Word study → Full concordance:** Match lemma, Strong’s number, root, or parsing with **Match on one token** on/off; Arabic possible root matches stay separate from lexical entries; exact morphology ranks first, then exact spelling (or text order). JSON export preserves query, filters, source, zero-based token indices, one-based positions, and up to five context tokens per side:
  ```sh
  ./folio study sblgnt G3056 --section=JHN --samples=25 --offset=0
  ```
  Use a bracketed token index as `--anchor`, plus `--form` and `--morph` (same parameters in MCP `word_study`). **Export passage study (Markdown)** collects matching editions, commentary, readings, credits, single-verse cross-references, and (from **Words**) token analysis tables, keeping private bookmarks and personal notes out.

### Local Quran morphology

Choose **Import Quran morphology** from the Quran section of Texts or from a word in a translation or plain Arabic edition. Select the original [Quranic Arabic Corpus morphology 0.4 file](https://corpus.quran.com/download/) with both source notices. The reader indexes the file on-device for private study and excludes both file and index from the catalogue.

From a word, **Study this ayah** opens the indexed edition alongside the one being read (only the ayah reference carries over). Selecting a word displays prefixes, stems, suffixes, and original analysis. Addresses such as `112:1:1:1` identify 1-based sura, ayah, written word, and segment; concordance preserves addresses (e.g. `root:قول&morph:Mood=Imp`). Where an edition lacks supplied roots, see the [root benchmark](READING_BENCHMARKS.md#quran-root-estimates).

### Local Quran commentary

Choose **Notes → Find commentaries → Import tafsir** or open a UTF-8 file named `*.tafsir.json` in Texts, supplying title, language, and credit. Each entry covers one ayah or an inclusive range in one sura:

```json
[
  {"ref":"2:1-3","text":"Compare the opening of this sura with 3:1–3."},
  {"ref":"2:2","text":"Check the translation of the demonstrative."}
]
```

Entries can overlap; duplicate identical ranges, blank entries, or invalid ayah numbers abort import and name the row. The reader displays each matching entry once with its full reference; the file stays local on-device, and excerpts can appear in passage exports.

### Biblical dictionaries, church history, and cross-edition concordance

- Six optional historical English biblical reference works (CC BY 4.0; see [coverage audit](BIBLICAL_COVERAGE.md)):
  ```sh
  ./folio get bible-easton bible-smith bible-hitchcock bible-hastings bible-schaff bible-nave
  ./folio define Aaron --dictionary=bible-smith
  ./folio define Aaron --dictionary=bible-nave
  ```
  Smith’s 73 empty records are counted and skipped; shared verse lists for Easton and Smith cannot reliably attribute citations, so the reader keeps citations found inside individual definitions.
- Church history, councils, and canon law ([Church sources](CHURCH_SOURCES.md)): e.g. `./folio get church.friedberg-ii && ./folio read church.friedberg-ii X.3.5.12`.
- Cross-edition concordance (`folio kwic` / MCP `corpus_concordance`): compares installed texts offline without downloading; supports `all` or comma-separated IDs, default folded spelling or `--mode=exact|lemma|strong`, `--morph`, `--language`, `--section`, `--offset`, and `--limit` (`--limit=0` for counts alone). Rates per 10,000 use tokens having the requested layers before tag filtering; missing layers are reported as skipped and apparatus alternatives are excluded.

### Historical editions, TAGNT apparatus, and biblical evidence reproduction

- Example John 1,18 / Matthew 13,4 comparison, witness states, Münster manuscripts, custom TEI apparatus, witness genealogy, and Talmud commentaries:
  ```sh
  ./folio get tagnt tagnt-notes tr byz tischendorf tcgnt geneva1599 geneva-notes gill-mat
  ./folio compare JHN.1.18
  ./folio notes JHN.1.18 --sources=gill-mat,geneva-notes
  ./folio variants tagnt-notes --within=JHN.1.18 --witness=TR --strong=G5207
  ./folio variants tagnt-notes --within=MAT.13.4 --witness=Treg --morph=V-2AAI-3P
  ./folio variants tagnt-notes --within=JHN.1.18 --kind=spelling --limit=25 --offset=0
  ./folio states sblgnt --state=RP --ref=ROM.5.6
  ./folio manuscripts MRK.2.5 --whole=yes
  ./folio reading sblgnt MRK.2.5 --words=πίστιν --reading=ἀπιστίαν --witnesses="M P" --note="f. 12r"
  ./folio witness sblgnt --sign=Byz --transcript=byzantine-nt.matthew
  ./folio export sblgnt --format=tei --out=sblgnt.xml
  ./folio family sblgnt --original=yes --ref=ROM.5.6
  ./folio arose sblgnt ROM.5.1 --reading=ἔχωμεν --from=ἔχομεν
  ./folio get sefaria.bavli.berakhot talmud-commentaries.rashi.berakhot talmud-commentaries.tosafot.berakhot
  ./folio notes 2a.1 --text sefaria.bavli.berakhot
  ```
- [STEPBible TAGNT](https://github.com/STEPBible/STEPBible-Data/tree/5de0a47f35f0fc13dfe1430d104e5db8a4285f9c) notes: only `N`/`n` rows count towards word frequencies; original STEP word IDs retain alternate numbering; apparatus includes readings at 40 references absent from the base text, recording 3,932 meaning variants, 2,535 spelling variants, and 4,450 additional word rows (individual readings). `TR` and `Treg` are distinct; MCP `find_variant_readings` accepts `kind`, `within`, `strong`, `morph`, `offset`, and `limit` (use `tagnt-notes` for full coverage); a `base` object records the reading on the exact same STEP word row; only explicit support is searchable.
- Historical commentary pack counts (`*` = `gen`, `jos`, `job`, `isa`, `lam`, `mat`, `rom`):
  | Historical commentary | Pack IDs | Imported entries |
  | --- | --- | ---: |
  | Matthew Henry, complete | `mhc-*` | 5,360 |
  | Matthew Henry, concise | `mhcc` | 4,059 |
  | John Gill | `gill-*` | 31,102 |
  | John Calvin | `calvin-*` | 11,063 |
  | Geneva Bible notes | `geneva-notes` | 14,847 |
  | Jamieson–Fausset–Brown | `jfb` | 16,945 |
  | Scofield | `scofield` | 3,214 |
  | Lightfoot | `lightfoot` | 847 |
- Catalogue tier notes (`packages/folio_import/lib/src/catalogue/critical.dart`): Tier A covers PD CrossWire/SermonIndex modules, 36 PD eBible editions, and CC BY 4.0 TCENT & STEPBible; Tier B adds `fbv` and `ulb` (CC BY-SA 4.0) outside store builds; Turkish YTC (ND) and the Burmese archive with conflicting territorial terms are excluded; browser users blocked from direct requests can use **Publisher ZIP** + **Verify and install ZIP**.
- Reproducing TAGNT and publisher-ZIP coverage checks locally:
  ```sh
  cd packages/folio_tools
  dart run tool/check_tagnt.dart Mat-Jhn.txt Act-Rev.txt
  dart run tool/biblical_coverage.dart gill-mat sigill.zip
  ```

### Search, import, translate, align, export, and analysis recipes

- Search & comparison examples:
  ```sh
  ./folio search sblgnt '"εν αρχη"'
  ./folio search wlc 'strong:H7225'
  ./folio search all 'iustitia~'
  ./folio search all 'Vernunft~1'
  ./folio quote 'Ἐν ἀρχῇ ἦν ὁ λόγος'
  ./folio woerterbuch Vernunft
  ./folio get lxx-brenton && ./folio parallels sblgnt --with=lxx-brenton --mode=spelling
  ./folio words sblgnt --within=Heb
  ./folio get meaning && ./folio prepare sblgnt
  ./folio meaning sblgnt 'Vertrauen auf das, was man nicht sieht'
  ```
  Semantic search (`--model=meaning-hebrew` uses MiqraBERT for Hebrew) gives hints, never mixed with exact search results.
- Corpus import options:
  ```sh
  ./folio import republic.xml
  ./folio import corpus/ --language=la --licence=CC-BY-4.0 --prefix=thomas-
  ./folio import corpus.zip --manifest=titles.csv
  ./folio import pairs.csv
  ./folio import collation.xlsx --base=M
  ```
  Manifest column `file` plus optional `id`, `title`, `author`, `edition`, `language`, `licence`, `attribution`, `source`; TEI supports `--entities=table.ent`; TUSTEP supports exchange format (`#UMWANDLE, …, MODUS=TX`), UTF-8 exports, `--codes=table.txt`, `@F+ … @F-`, and `--footnotes=notes.tf`; SWORD supports `.zip` or `~/.sword` (excluding locked modules); PDF files should be converted to Word or text first.
- Translation, alignment, and layout-preserving Word export:
  ```sh
  ./folio get munqidh quran arabic-german
  ./folio translate quran 1 --to=de
  ./folio translate-text munqidh --to=de --model=claude,arabic-german \
    --glossary=@words.txt --wishes='Technical terms in brackets'
  ./folio translate-text munqidh --to=de --model=claude --redo=doubtful
  ./folio check munqidh munqidh-de-machine
  ./folio get links links-ugarit
  ./folio align tlg0059.tlg003.perseus-grc2 tlg0059.tlg003.perseus-eng2 --model=links
  ./folio align tlg0059.tlg012.plato-grc philosophy-translations.schleiermacher-1-1
  ./folio export munqidh --with=munqidh-de-machine --into=essay.docx --out=essay-de.docx
  ./folio export munqidh --with=munqidh-de-machine --by=sentences --out=munqidh.tmx
  ```
  Providers with own keys: OpenAI, Anthropic, Google, Mistral, Groq, Cerebras, OpenRouter, Together, Nebius, Scaleway, Poe, DeepL, LibreTranslate, and OpenAI-compatible servers; keyless options: MyMemory and Lingva. Doubts flag missing numbers, untranslated source words, repetition, length outliers, wrong script, glossary misses, and semantic drift.
- Analysis, NER, local inspection, Crisp Arud, and CrispNLP setup:
  ```sh
  ./folio get vulgata words-la && ./folio analyse vulgata
  ./folio get ubs-greek && ./folio meanings sblgnt && ./folio search sblgnt 'domain:trust'
  ./folio get names-grc && ./folio analyse republic --model=names-grc && ./folio names republic --kind=place
  ./folio inspect ar 'وَالْكِتَابُ' --json
  ./folio inspect grc 'μῆνιν ἄειδε θεὰ Πηληϊάδεω Ἀχιλῆος'
  ./folio inspect la 'Arma virumque cano Troiae qui primus ab oris' --mixed=yes
  ./folio metre BOOK REF --mixed=yes
  ./folio word BOOK REF --readings=classical
  ```
  - **Crisp Arud:** Build `arud/scan.cpp` in [`crisp-diacritics`](https://github.com/CrispStrobe/crisp-diacritics) with `bash arud/build.sh`, export `CRISP_ARUD_EXECUTABLE="$PWD/build/arud/crisp-arud"`, and pipe `#`- or triple-space-separated vowelled verses (up to 64 KiB) to `./folio arud` (returns JSONL with `exact`, `matches`, `review`, `needs_vowels`, `separator`).
  - **CrispNLP:** Bundle with `JOBS=1 nice -n 19 sh native/build.sh nlp macos` (append `'-DCMAKE_OSX_ARCHITECTURES=arm64;x86_64' -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0` for universal macOS; reuse checkout via `CRISPNLP_SOURCE`), or build standalone `crisp-ar` from [CrispEmbed `tools/arabic_nlp`](https://github.com/CrispStrobe/CrispEmbed/tree/feature/crisp-arabic/tools/nlp) and set `CRISPNLP_EXECUTABLE`. CLI usage: `folio get nlp-ar-v3-continued nlp-grc-v3-expanded nlp-he-v3-distilled nlp-fa-v3-distilled nlp-la-v3-distilled`, pipe ≤ 64 KiB UTF-8 text to `folio nlp <ar|grc|he|fa|la>` (add `--without-vowels` for vocalized Arabic, `CRISPNLP_REFINED=0` for original models, or `nlp-ar-v3-tafsir-encoder` / `folio nlp ar-tafsir-encoder` for Qurʾanic Arabic).

### Points, accents, and Arabic CAMeL Morph / Pages staging

- Vocalization & mark-transfer recipes:
  ```sh
  ./folio get wlc && ./folio marks 'בראשית ברא אלהים'
  ./folio get marks-older-hebrew-rules && ./folio marks --model=mishnah 'רבי אינו הלל'
  ./folio marks --accents=yes 'בראשית ברא אלהים את השמים'
  ./folio marks --case-endings=no 'ذهب الرجل إلى السوق'
  ./folio add-marks <text> && ./folio export <text> --marks=yes --out=marked.docx
  ./folio correct <scan> --from=<text>,<text>
  ./folio expand <old Latin print> --from=all
  ./folio get marks-arabic marks-hebrew marks-older-hebrew-rules marks-rabbinic-hebrew marks-greek marks-tashkeel
  ./folio marks --model=marks-tashkeel --json 'ذهب الرجل إلى السوق'
  ```
  - **CrispTashkeel:** Experimental Q8_0 model (3,081,536 bytes, CC BY 4.0, trained on al-Mawardi ClArTTS and al-Kulayni Thaqalayn); opt-in per run; outputs `uncalibrated: true` without `share`.
  - Recommended Hebrew reference packs for rabbinic pointing: `mishnah`, `sefaria-vocalized.sefer-hachinukh`, `bible-commentaries.or-hachaim`, *Sefer HaAggadah* (`ben-yehuda-pointed.pby-19690`, `pby-20104`, `pby-21166`, `pby-20266`, `pby-23825`, `pby-22661`), and Bible commentaries (`rashi`, `ramban`, `sforno`, `kli-yakar`, `or-hachaim`, `bahya-genesis`).
  - Zero-download Arabic shaping fonts by ieasybooks: [Tashkeel Kitab](https://github.com/ieasybooks/tashkeel-kitab) and [Poetry Kitab](https://github.com/ieasybooks/poetry-kitab).
- Offline CAMeL Morph pre-ranking and noncommercial Pages staging:
  ```sh
  dart run packages/folio_tools/tool/arabic_camel.dart \
    /path/to/crispembed-ar-morph /path/to/database/manifest.json \
    /path/to/model/manifest.json munqidh.folio munqidh-with-candidates.folio --classical
  dart run packages/folio_tools/tool/munqidh_readings.dart \
    munqidh-with-candidates.folio build/arabic/munqidh.folio
  python3 tool/stage_arabic.py
  ```
  Requires CrispEmbed commit `488a42a4` or later for `--classical`; `stage_arabic.py` checks the six IDs, credits, and licences and writes SHA-256 digests to `readings/v1/manifest.json` before `tool/deploy_web.sh`.

### Checking parallel search

Reproducible comparison across `sblgnt`, `lxx-brenton`, and `vulgata` (see [reading benchmarks](READING_BENCHMARKS.md)):

```sh
cd packages/folio_tools
dart run tool/benchmark_parallels.dart tool/parallel_cases.tsv > results.jsonl
python3 ../../tool/review_parallels.py < results.jsonl > review.json
```

- Modes (`folio parallels --mode=…` / MCP `find_parallel_passages`): `auto` (lemmas when available, fallback to ≥5-token continuous phrases with an uncommon word, 6–16-token reordered quotations at ≥80% agreement and ≥5 distinct keys, and possible single-ending Latin inflection near an uncommon word), `exact`, `spelling`, `lemma`.
- Starter cases (`parallel_cases.tsv`, 10 pairs), transfer cases (`parallel_transfer.tsv`, 16 pairs), Latin cases (`parallel_latin.tsv` and `parallel_letters.tsv`, 12 Vulgate checks each), and optional Augustine check (`parallel_augustine.tsv`, *Confessions* 8.12.29–30). Precision divides known hits by 10 (max 0.1 for one known target); use recall and reciprocal rank alongside control-hit flags.
- Word-usage profiling: from `packages/folio_tools`, run `dart run tool/profile_usage.dart wlc 0` or `dart run tool/profile_usage.dart sblgnt 0 lxx-brenton` (JSON reports first-call + seven warm timings in μs, neighbour counts, per-book lookup time, OS/Dart version, edition metadata, and peak RSS).

### Hexameter benchmark archive and references

Reproducible fixtures (no downloaded packs required; 21 Latin hexameters + 6 prose controls; 17 manually divided Greek lines from *Iliad*, *Odyssey*, and *Hymn to Hermes*):

```sh
cd packages/folio_tools
dart test test/benchmark_metre_test.dart
dart run tool/benchmark_metre.dart
```

Archived evaluation milestones summarized in [HEXAMETER.md](HEXAMETER.md):
- Additional 2,895 Latin verses: 2,731 exact foot patterns (2,669 mixed); 4,020 Greek verses: 3,933 exact (3,886 mixed); revised filter raised Greek exact recall from 94.23% to 96.67% and cut suggestions in 84,015 narrative windows from 3.39% to 1.46%.
- Earlier audit on 3,454 Latin and 713 Greek lines: 3,285 and 699 exact foot patterns; full pause found on 578/593 marked Latin lines and 10/11 printed examples.
- 32,827 annotated Latin lines: 31,254 exact scans (up from 31,247); 18,037 prose windows from 1–2 Kings: 384 accepted (2.13%, down from 406 / 2.25%).
- Six-author passage experiment: offline model recovered 24 correct scans and added 7 wrong suggestions when supplementing mixed mode (defaults unchanged).
- 4,361-verse frequency tie-break trial: lost 7 exact Latin readings and gained 1 Greek reading (original ranking retained).
- Updated Latin quantity hints across 38,305 verses: +27 ordinary and +29 mixed exact scans with zero regressions.
- Optional learned dictionary on 10,459 verses: raised mixed exact scans from 9,903 to 10,029; experimental mixed screen removed 98/3,320 prose matches across 155,761 windows with zero new false positives; guarded dictionary on 4,560 verses gained 55 exact mixed readings with zero losses.
- External references: [Michigan Homer exhibit](https://apps.lib.umich.edu/online-exhibits/exhibits/show/translating-homer--from-papyri/translating/listening-to-homer), [Dickinson metre handout](https://dcc.dickinson.edu/sites/default/files/The%20Dactylic%20Hexameter-%20Greek_0.pdf), [Homer reading notes](https://jeffapierson.com/journal_tools/languages/78-classical-greek/21-readings.html).
