# CrispFolio Documentation

Welcome to CrispFolio — an offline-first reading, research, and analysis workbench for classical, biblical, Islamic, Judaic, Sanskrit, and historical texts across Web/PWA, Desktop, Mobile, CLI (`folio`), and AI assistants (`folio mcp`).

Every guide below focuses on **how to use the tools, parameters, and workflows**. Release history, past milestones, and archived development notes live in [HISTORY.md](HISTORY.md).

---

## Start Here

| Guide | What You Will Learn |
|---|---|
| **[Getting Started](GETTING_STARTED.md)** | Install texts and dictionaries, read in parallel columns, search across scripts, import your own files, export documents, and connect an AI assistant via MCP |
| **[CLI & MCP Reference](CLI_REFERENCE.md)** | Complete parameter-by-parameter reference for every `folio` command, flag, output format, environment variable, and MCP tool |

---

## Core User Guides

| Area | Guide | Covers |
|---|---|---|
| **Scholarly Research & Terminology** | **[Scholarly Tools & Terminology](SCHOLARLY_TOOLS.md)** · **[Commentary Maps](COMMENTARY_MAPS.md)** | 11-language Philosophical Terminology Registry, canonical author/work identity, quotation detection, manuscript shelfmarks, diplomatic/normalized sync, historical dictionaries, multi-witness apparatus, translation & reception chains, and universal declarative bidirectional commentary maps (`folio commentary-map`, e.g. Maimonides, Avicenna, Averroes, Plato, Proclus) |
| **Corpus Linguistics & Critical Editions** | **[Digital Humanities Workbench](DH_WORKBENCH.md)** | TEI structural search & CQP queries, sortable KWIC concordances, Word Sketches & Sketch Diff, dispersion-aware keyness & Volcano plots, Document-Feature Matrices (R/Python), PCA & document clustering (`folio cluster`), n-grams, Burrows’s Delta & rolling stylometry (`folio rolling-style`), OLS & Pettitt change-point trends, diachronic corpus explorer (`folio diachronic`), text reuse, Tesserae allusions, Passim consensus alignment, borrowing heatmaps & reuse evaluation (`folio eval-reuse`), blinded multi-reviewer adjudication & IAA (`folio adjudicate`), multi-evidence intertextuality networks (`folio intertext-network`), citation graphs, persistent multi-pack sidecar indexes (`folio index`), local R/Python data bridge (`folio serve-data`), Zenodo Methods Appendix (`folio appendix`), interactive research notebooks (`folio notebook`), assisted research hypotheses (`folio hypotheses`), multi-witness collation, phylogenetic stemmatology, critical edition publishing (Web/Typst/LaTeX `reledmac`), and the offline scripting console (`folio run` / `folio shell`) |
| **Reproducible Corpus Studies** | **[Reproducible Research Recipes](RESEARCH.md)** | Versioned JSON study recipes shared across GUI, CLI (`folio research`), Workbench Console, and MCP (`corpus_research`), resumable checkpointed background study jobs (`folio study-job`), reproducible expected-vs-observed benchmark suite (`folio study-benchmark`), verification checks, coverage-aware grammatical feature counts, R/Python matrix scripts, directed reuse review, and optional offline Stanza annotation |
| **Annotated Corpus Graphs** | **[Corpus Graphs & Overlays](CORPUS_GRAPH.md)** | Text-Fabric (`.tf`) import/export, stand-off `.folio-layer` annotation overlays, structural & topological `GraphQuery` syntax, node traversal, TSV/CSV exports, schema profiling, auto-generated corpus documentation, and Dart APIs |
| **AI Assistants (MCP)** | **[MCP Server Guide](MCP_SERVER.md)** | Connect Claude Desktop, Cursor, VS Code, or custom MCP clients to your local library (`folio mcp`), 139 scholarly & graph tools, `folio://corpus/…` resources, guided prompts, and privacy/licence guarantees |
| **Language & Vocabulary Learning** | **[Corpus-Based Learning](LEARNING.md)** | Frequency-ranked vocabulary decks, coverage tracking, guided practice, spaced repetition, grammar & syntax drills, reader overlays, [Anki export & sync](LEARNING-ANKI.md), and [offline speech](LEARNING-SPEECH.md) |
| **Reading Plans & Comparative Study** | **[Reading Plans & Topics](SCRIPTURE_PARITY.md)** · **[Quranic Workbench](QURAN_WORKBENCH.md)** · **[Cross-Tradition Reception](INTERTEXT_RECEPTION.md)** | Multi-day reading plans, cross-device progress transfer, comparative Bible/Quran topics, Quranic divisions/rasm/qirāʾāt/tafsīr/mutašābihāt/taǧwīd/isnād/IIIF/HTR/audio workflows, and 4-layer cross-lingual textual reception (`folio semitic-cognates`, `intertext-discover`, `intertext-graph`) with anti-parallelomania, orality, and dating-strata guardrails |
| **NLP, Morphology & Vocalization** | **[Offline NLP & Diacritics](crispnlp.md)** | On-device POS/lemma/dependency parsing (`CrispNLP` & external UDPipe/Stanza/spaCy/CLTK/TreeTagger bridges), Arabic/Hebrew/Greek vocalization (`folio marks`), Arabic metre (`folio arud`), hexameter scansion (`folio metre`), and prosody overlays (`folio prosody-overlay`) |
| **OCR, Facsimiles & Historical Witnesses** | **[Local OCR & Transcription](LOCAL_OCR.md)** · **[Browser OCR](WEB_OCR.md)** · **[Witness Workflows](DUX_WITNESS_PIPELINE.md)** | Offline print & manuscript transcription (PaddleOCR-VL, Lector, Qari, Eynollah, Kraken, Tesseract), browser Wasm OCR, side-by-side scan proofreading, baseline editing, multi-witness facsimile collation, and TEI/ALTO/PAGE export |
| **Licences & Editions** | **[Licence Tiers & Rights](CORPUS_LICENCE_TIERS.md)** | How Tier A (store-safe) vs. Tier B (open opt-in) licensing works, private imports, and how to check edition rights |

---

## Reference & Background Material

- **[Roadmap](../PLAN.md)** — Active upcoming work.
- **[Manual Verification Checklists](PLAN.md)** — Device and browser QA checklists.
- **[Change History](HISTORY.md)** — Completed milestones, past benchmarks, and archived notes.
- **[Architecture & Design](DESIGN.md)** — Pack format, storage, and internal design choices.
- **[Sources & Provenance](SOURCES.md)** — Editions, dictionaries, attribution, and licences (see also [ARABIC-LEXICAL-SOURCES.md](ARABIC-LEXICAL-SOURCES.md), [LEXICON_SOURCES.md](LEXICON_SOURCES.md), [BIBLICAL_COVERAGE.md](BIBLICAL_COVERAGE.md), and [MEDIEVAL_SOURCES.md](MEDIEVAL_SOURCES.md)).
