# CrispFolio

An offline-first toolkit for classical, biblical, Islamic, Judaic, and historical texts: read, search, compare, analyse, proofread, translate, and learn vocabulary — in Greek, Latin, Hebrew, Arabic, Persian, Sanskrit, German, and other languages.

**[Open the web app](https://crispstrobe.github.io/CrispFolio/)**, or run the desktop/mobile app, the command-line tool (`folio`), or an MCP server for AI assistants. All interfaces share the same pure-Dart engine and keep texts on your device. Licensed under [GNU AGPLv3 with an app marketplace exception](LICENSE).

---

## Highlights

| Area | Capabilities |
|---|---|
| **Read & Compare** | Author → Work → Language/Edition hierarchy; simultaneous multi-column parallel reading (e.g. `Lutherbibel \| Vulgata \| SBLGNT` or Plato Burnet + Loeb + Jowett) with deep links (`/read/a,b,c/REF`); sentence, line-by-line, and word-by-word interlinear views; sentence trees; folio scans; bookmarks, notes, reading plans, and comparative topics; `Crisp Diacritics` OpenType shaping fonts (`Tashkeel Kitab`, `Crisp Tashkeel Prose`, `Poetry Kitab`, `Crisp Arud`, `Niqqud Noto`, `Polytonic Gentium`) |
| **Offline-First Storage** | Installable PWA and local device storage with favorites, resumable downloads, usage/licence screening (`folio usage`), and private local backups |
| **Study & Lexicons** | [Latin word and sentence analysis](docs/LATIN_WORDS.md), Synchronized passage study pane (**Words**, **Compare**, **Notes**, **Readings**, **Related passages**); full concordance (`folio study`, `folio kwic`); 500-concept 11-language **Philosophical Terminology Registry** (`folio terms`, opt-in inline reader highlights, clickable canonical loci & reception chains, Work & Subcorpus Concept Index with co-occurring concepts, one-tap **Markdown** & TSV single-concept/glossary/single-work/subcorpus/cross-work reports `--format=markdown`, clickable conceptual progression sparklines, edition × concept CSV/TSV matrices, language-independent cross-edition conceptual similarity ranking `--similar=yes` & clickable neighbor chips, GraphML/DOT network export, cross-work & `scope:` subcorpus profiling, cross-edition audit, TSV export, and 11-language flashcards/Anki export — [`docs/SCHOLARLY_TOOLS.md`](docs/SCHOLARLY_TOOLS.md)); structured multi-witness critical apparatus extraction, overlap filtering, TSV/Markdown export & witness agreement matrices (`folio apparatus --agreement=yes --format=tsv\|markdown`); 46 classical, biblical, Arabic, Ottoman Turkish, Hebrew, Syriac, Persian, and Sanskrit historical dictionaries (LSJ, Pape 1864, Bretschneider 1840, Strong’s, BDB, Gesenius–Buhl, Jastrow, Lane, Freytag, Kazimirski, Qāmūs, Lisān al-ʿArab, Wahrmund, Redhouse, Zenker, Smith & Hall, Forcellini, Ingerslev, Döderlein, Steingass, Vullers Vols. I–II, Ramdhun Sen, Barb, Payne Smith, Monier-Williams, Grimm, etc.) with citation-to-work resolution & TSV/Markdown/JSON export (`folio historical-dict`); corpus-based vocabulary learning & Anki export ([`docs/LEARNING.md`](docs/LEARNING.md)) |
| **Textual Criticism & Reception** | Critical apparatus & witness reconstruction (`folio apparatus`, `folio states`, `folio manuscripts`, `folio family`, `folio reading`, `folio witness`); interactive 4-stream apparatus editing (`folio annotate-apparatus` & study-pane dialog); multi-witness variant-graph collation (`folio collate-multi` → TEI, GraphML, DOT, CSV); CBGM + phylogenetic stemmatology (`folio stemma`: Neighbor-Joining, UPGMA, Fitch parsimony, Felsenstein bootstrap clade support, witness agreement CSV, Split Decomposition contamination networks, NEXUS/Newick, direct CollateX/Stemmaweb GraphML import); diplomatic vs. normalised EpiDoc/TEI switching & TSV/Markdown offset reports (`folio expand`, `folio diplomatic --format=tsv\|markdown`); canonical 4-level scholarly identity with TSV/Markdown/JSON export (115 authors, 175 works — `folio identity`), manuscript shelfmark reconciliation with conflict filtering & Markdown/TSV/JSON reports (`folio shelfmarks`), 150-link translation & reception chains with Gephi GraphML / Graphviz DOT / Markdown / TSV export (`folio reception --trace --terms --format=graphml\|dot\|markdown\|tsv` + one-tap **Copy TSV** / **Markdown** / **GraphML** in `AuthorsPage`), MT ↔ LXX Septuagint correspondence (`folio lxx`), historical commentaries & Talmudic supercommentaries; **Quranic scholarly workbench** (`folio quran`, `folio tafsir`, `folio qiraat`, `folio quran-witnesses`, `folio quran-parallels`: 7 *manzil*, 15 *sajdah*, 29 *muqaṭṭaʿāt*, Kufan ↔ Flügel 1834 crosswalks, paleographic dotless *rasm*, canonical 7/10/14 *qirāʾāt* apparatus & TEI `<listApp>` export, *tafsīr* authority/*isnād*/*šawāhid* extraction, 30 comparative loci, BnF Gallica / QDL-BL / Corpus Coranicum / CUDL IIIF codices, QAC GPL-3.0 stand-off `.folio-layer` overlays, OpenITI MAKHZAN / Kraken HTR specs, and OpenSLR SLR132 / QUL audio cues — [`docs/QURAN_WORKBENCH.md`](docs/QURAN_WORKBENCH.md)); Greek/Latin hexameter & Arabic arūḍ scanning |
| **Search & Corpus Lab** | Exact, folded, lemma, morphology, Strong’s numbers, proximity (`NEAR/n`), fuzzy/OCR-tolerant (`~`), Arabic Latin-script input (`mar7aba`), TEI structural scoping (`in:quote`, `in:cit[type=biblical]`, `-in:quote`), full NFA CQP queries (`/regex/`, grouped alternation `([pos="ADJ"]|[pos="DET"])+`, labeled agreement `a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case`, `within s|clause|<tag>`, and `dep(a,b,rel)` `CorpusGraph` bridge), `CorpusGraph` node/feature slicing (`--graph-node=clause[typ=WayX]`), structured tag/citation counting & 2D $\chi^2$/Cramér’s $V$ cross-tabulation (`folio aggregate --col-by`), sortable KWIC concordances with GDEX ranking, deterministic `--sample`/`--seed` thinning, `L3..R3` breakdowns, scholarly coding & AntConc dispersion barcode plots (`folio concordance`), vocabulary growth curves & word clouds (`folio vocab-growth`: Heaps’s Law, Zipf α), textometry, dispersion-aware keyness/specificities with Welch’s $t$ & Volcano plots (`folio keyness`), Document-Feature Matrices & R (`quanteda`) / Python (`pandas`) bundles (`folio matrix`), declarative Word Sketches (2-hop `obl`/`nmod`+`case`, active/passive split, symmetric `conj`, GDEX examples, `--over_time` diachronic shifts), distributional thesaurus, word trends with Mann–Kendall $\tau$ / Spearman $\rho$, N-grams/skip-grams & Burrows’s Delta stylometry (`folio textometry`, `folio sketch`, `folio sketch-diff`, `folio thesaurus`, `folio trends`, `folio ngrams`, `folio stylometry`: MATTR, Juilland’s D, Gries’s DP, LogDice/MI/G², Log Ratio, Correspondence Analysis, Cosine Delta), Passim/Text-PAIR/TRACER-style corpus reuse with character $k$-grams, banded affine-gap & word-by-word diff alignment, `--unattributed` masking, `--common-source` tagging, batch *apparatus fontium* promotion, cross-lingual `MeaningIndex` paraphrase matching & Gephi citation networks (`folio reuse`, `folio citation-graph`), unified offline scripting DSL (`folio run`, `folio shell`, and GUI `ConsolePage`), recurrent phrases, unmarked parallels, quotation & paraphrase dependence checks (`folio quote`, `folio dependence`), and cross-lingual semantic search (`folio meaning`) |
| **Analyse & Vocalize** | Pure-Dart spaCy pipelines (`odyCy`, `LatinCy`, `spaCy`, plus `greCy` in full open builds), `DictaBERT`, offline Arabic clitic/root inspection (`folio inspect`), optional desktop `CrispNLP` (`folio nlp`), lossless Universal Dependencies CoNLL-U & TEI `<w>` round-trip, offline UD treebank evaluation (`folio eval-ud`: UPOS/UFeats/Lemma/UAS/LAS), interactive UD treebank correction (`folio correct-token` & study-pane editor), stdio external-NLP bridge with non-destructive `.folio-layer` overlay emission & UPOS/lemma/UAS/LAS tagger agreement reports (`folio tag-external`: `combo`, `udpipe`, `stanza`, `spacy`, `cltk`, `treetagger`, `--as-overlay`), and diacritics/vocalization transfer (`folio marks`, `folio marks-evidence` via corpus transfer, rules, Ichkil, Nakdimon, rabbinic/Greek models, and experimental `CrispTashkeel`) |
| **OCR & Proofreading** | Local native OCR (`CrispEmbed` / `Lector`), browser Wasm OCR, side-by-side scan proofreading, and ALTO/PAGE XML support ([`docs/LOCAL_OCR.md`](docs/LOCAL_OCR.md), [`docs/WEB_OCR.md`](docs/WEB_OCR.md)) |
| **Import, Translate & Export** | Import TEI (preserving `<cit>`, `<quote>`, `<bibl>`, `<persName>`, etc.), CoNLL-U, TUSTEP, OpenITI, DOCX, EPUB, HTML, Markdown, CSV/XLSX, TMX, ALTO/PAGE XML, StarDict/TEI Lex-0, and SWORD; translate via on-device models (Opus-MT, MADLAD via CrispASR, Ollama) or your own API keys with word alignment (`PhilBerta`, `Ugarit`, Strong’s) and portable alignment exchange (`folio alignment-export`); export DOCX (including layout-preserving in-place translation), HTML, Markdown, CSV, JSONL, TMX, CoNLL-U, TEI (`tei`, `tei-ms`, `tei-ling`) with critical apparatus, print-ready **Typst** & LaTeX **`reledmac`** critical editions, and standalone interactive HTML5 web editions (`folio publish`) |

---

## Quick Start

### Study a passage

1. Open [the reader](https://crispstrobe.github.io/CrispFolio/) and use **Texts** to install an edition. For Arabic, install Lane as well. Tap a word such as **الرحمن** and choose **Show the whole article** for the entry in context.
2. Open **Customize study pane**. Move the sections you use most to the top. Set **Suggested analyses** to **Collapsed** or **Hidden** to keep predictions out of the way. Use **Show hidden sections** to restore a single tool in its old position.
3. Switch to **Word by word**. Open **Translation** or the current edition name and select a translation. **Glosses** identifies the edition supplying its own glosses. Use **Choose word aligner** to change how the two texts are linked. The information button beside the statistical method opens [evaluation results](docs/ALIGNMENT_BENCHMARKS.md) for supported directions.
4. For two editions, open either column heading and choose **Independent parallel panes**. Start at [two different passages](https://crispstrobe.github.io/CrispFolio/#/read/vulgata,luther/GEN.1.3?parallel=GEN.3.8) or scroll each side to the passage you want. Open **Save or share both panes** to save a session or copy a link with both references. Reopen the session from **Sessions and downloads** and use **Update active session** to save new positions.
5. To scroll the two panes together, turn on synchronization and open **Scroll options**. Choose whether the second text follows visible words during a drag or waits until scrolling stops. Estimated paragraph matches are optional.

### Translate a verse or study note

Select a verse and open **Translate** in the study pane to check the edition, passage and target language. Expand a commentary such as the *Glossa ordinaria* and choose **Translate this note** to translate just that note. Opening either control sends no request.

Choose a compatible on-device model, Lingva or MyMemory, or use **Set up a service** for LibreTranslate, Ollama or a provider with your own key. Online services receive the requested text. Language models may also receive preceding passages for context. Results appear in the same pane. A new translation of a verse replaces its saved machine translation for that language. Individual study note results stay in the pane.

### Web App & Releases

- Install the web reader for offline use. The Release workflow can publish a verified web build on its own.
- [Tagged releases](https://github.com/CrispStrobe/CrispFolio/releases) build the CLI and apps.
  - **Full open builds** offer optional Tier B downloads (`CC BY-SA`, `CC BY-NC-SA`, etc.) alongside Tier A.
  - **App Store builds** (`--dart-define=FOLIO_STORE_BUILD=true`) restrict the catalogue to `Licence.storeSafe` (Tier A) entries only.

Both scheduled workflows are opt-in. Set the repository variable `SCHEDULED_PAGES=true` to check for changes every eight hours or `NIGHTLY_BINARIES=true` to build binaries overnight when the code changes.

### Run from Source

Requires Dart SDK `^3.12.0` (workspace) / `^3.14.0` (app) and Flutter `3.50+` for the app. On Linux, install `libsecret-1-dev` for keyring storage of optional API keys.

```sh
# 1. Install workspace dependencies and compile the CLI
dart pub get
dart compile exe packages/folio_tools/bin/folio.dart -o folio

# 2. Run the Flutter app locally (EN / FR / DE interface)
(cd app && flutter run)

# 3. Build the web app (Wasm + worker) locally
./tool/build_web.sh
```

### CLI Quick Start (`folio`)

```sh
./folio get                             # list downloadable texts, dictionaries, and models with licences
./folio get sblgnt lsj wlc bdb          # install texts and dictionaries
./folio works galen usu                 # search 14,000+ works across collections
./folio corpus plato republic           # list every edition and translation of a work
./folio read sblgnt Joh 1,1-5           # read a passage
./folio compare Gen 1,1                 # compare installed editions
./folio search sblgnt 'lemma:λεγω NEAR/3 lemma:κυριος'
./folio study sblgnt G3056 --section=JHN
./folio kwic all θεος --language=grc --limit=3
./folio aggregate all --tag=cit --group-by=bibl/@corresp
./folio sketch sblgnt λόγος
./folio matrix all --unit=pos --weighting=tfidf --format=csv
./folio reuse all --mode=all --feature=char --unattributed=yes --cluster=yes
./folio run --expr '$r = reuse all mode=verbatim feature=char; $r | count by=tier'
./folio shell                           # interactive offline workbench REPL
./folio stemma apparatus --method=splits
./folio terms "active intellect"        # 11-language philosophical terminology lookup & attestations
./folio reception "work:aristotle/de-anima" --trace=yes --terms="active intellect"
./folio profile n1904 --format=markdown # offline corpus graph schema & verified query recipes
./folio graph-search n1904 'clause <> verse' --count_only=yes
./folio quran --ref="2:255" --rasm=yes --roots=yes
./folio tafsir --ref="1:1" --analyze=yes --format=markdown
./folio qiraat --readers=yes --agreement=yes --format=tei
./folio quran-witnesses --year_ce=700
./folio quran-parallels --ref="5:32" --tradition=rabbinic
./folio quran-research --ref="2:255" --format=markdown
./folio mutashabihat --ref="55:13" --by_rasm=yes
./folio tajwid --ref="1:1"
./folio isnad --ref="1:1" --format=graphml
./folio semitic-cognates --text_a="قرآن فرقان صلاة" --lang_a=ar --text_b="ܩܪܝܢܐ ܦܘܪܩܢܐ ܨܠܘܬܐ" --lang_b=syr
./folio intertext-graph --ref="112:1" --chains=yes --format=turtle
./folio help                            # list all commands (use `folio help <cmd>` for details)
```

#### Core Command Groups

| Group | Commands |
|---|---|
| **Library & Discovery** | `get`, `works`, `corpus`, `aids`, `usage`, `plan`, `themes`, `topics`, `identity` |
| **Reading & Parallel Views** | `read`, `compare`, `interlinear`, `notes`, `renderings`, `lxx`, `commentary-map`, `quran`, `tafsir`, `qiraat`, `quran-witnesses`, `quran-parallels`, `mutashabihat`, `tajwid`, `isnad`, `quran-research`, `semitic-cognates`, `intertext-discover`, `intertext-graph` |
| **Search, Textometry, Reuse & Terminology** | `search`, `index`, `research`, `study-job`, `study`, `study-benchmark`, `kwic`, `concordance`, `phrases`, `lexicon`, `lexicon-search`, `lexicon-senses`, `terms`, `aggregate`, `tei-extract`, `tei-network`, `sketch`, `sketch-diff`, `thesaurus`, `keyness`, `trends`, `diachronic`, `ngrams`, `vocab-growth`, `matrix`, `stylometry`, `cluster`, `rolling-style`, `textometry`, `reuse`, `eval-reuse`, `adjudicate`, `intertext-network`, `citation-graph`, `quote`, `dependence`, `parallels`, `words`, `meaning`, `prepare`, `define`, `woerterbuch`, `historical-dict` |
| **Corpus Graph & Text-Fabric** | `profile`, `features`, `values`, `graph-search`, `node`, `traverse`, `graph-aggregate`, `doc`, `overlays`, `import-overlay` |
| **Workbench Scripting, Bridge & Assistant** | `run`, `shell`, `notebook`, `hypotheses`, `appendix`, `serve-data`, `mcp` |
| **Analysis & Diacritics** | `analyse`, `inspect`, `word`, `syntax`, `meanings`, `names`, `metre`, `arud`, `prosody-overlay`, `nlp`, `tag-external`, `eval-ud`, `correct-token`, `marks`, `add-marks`, `marks-evidence`, `choose-reading`, `correct`, `expand`, `diplomatic` |
| **Textual Criticism, Reception & Publishing** | `states`, `variants`, `manuscripts`, `reading`, `witness`, `annotate-apparatus`, `collate`, `collate-multi`, `family`, `stemma`, `stemma-diagnostics`, `arose`, `shelfmarks`, `reception`, `publish` |
| **Import, Translate & Export** | `import`, `import-overlay`, `align`, `alignment-export`, `services`, `translate`, `translate-text`, `check`, `export` |

For detailed command recipes and workflows, run `./folio help <command>` or read [`docs/GETTING_STARTED.md`](docs/GETTING_STARTED.md), [`docs/CLI_REFERENCE.md`](docs/CLI_REFERENCE.md), [`docs/DH_WORKBENCH.md`](docs/DH_WORKBENCH.md), [`docs/RESEARCH.md`](docs/RESEARCH.md), [`docs/CORPUS_GRAPH.md`](docs/CORPUS_GRAPH.md), [`docs/MCP_SERVER.md`](docs/MCP_SERVER.md), and [`docs/SCHOLARLY_TOOLS.md`](docs/SCHOLARLY_TOOLS.md).

### MCP Server (AI Assistants)

Expose CrispFolio’s local library, corpus graphs, resources, and tools over Model Context Protocol:

```json
{ "mcpServers": { "crispfolio": { "command": "/path/to/folio", "args": ["mcp"] } } }
```

An assistant can query installed editions, inspect schemas (`folio://corpus/{id}/schema`, `docs`, `features/{feature}`), and use services configured via `folio services`, without being able to view your API keys or add external endpoints. See the full [MCP Server Guide & API Reference](docs/MCP_SERVER.md).

---

## Architecture & Packages

| Path | Role |
|---|---|
| [`packages/folio_core`](packages/folio_core) | Core pack format, reference parsing, folding, search (CQL + TEI structural scoping), annotated corpus graph (`CorpusGraph`, `GraphQuery`, `CorpusProfile`, `LazyPackReader`), quotation checks, word alignment, parallels & text reuse, multi-witness collation, apparatus/CBGM/phylogenetic stemmatology, philosophical terminology, reception graph, CoNLL-U, critical edition publishing, learning, and textometry. Zero dependencies; no `dart:io`. |
| [`packages/folio_import`](packages/folio_import) | Format importers (Text-Fabric `.tf` & overlays, TEI, TUSTEP, OpenITI, DOCX, EPUB, SWORD, ALTO/PAGE, StarDict, Lex-0, etc.), source catalogue (`CatalogueEntry`), and collection index. |
| [`packages/folio_translate`](packages/folio_translate) | Translation engines, cross-lingual semantic search, Hebrew analysis, and vocalization/diacritics models. |
| [`packages/folio_analysis`](packages/folio_analysis) | Lemma, POS, morphology, NER, and dependency syntax via pure-Dart spaCy and transformer pipelines. |
| [`packages/folio_tools`](packages/folio_tools) | Unified command registry backing the CLI, MCP server, and app; API services, corpus helpers, and exporters. |
| [`app`](app) | Flutter application (Web/PWA, desktop, mobile). Kept outside the root Dart workspace so packages remain Flutter-free. |
| [`server`](server) | Optional zero-dependency Python companion API (IIIF CORS proxy, contribution intake, proofreading locks, optional CPU OCR). See [`server/README.md`](server/README.md). |
| [`native`](native) & [`tool`](tool) | Native library build scripts (`native/build.sh`), web packaging (`tool/build_web.sh`, `tool/deploy_web.sh`), HF asset staging (`tool/publish_assets.py`), and benchmark/verification tools. |

### Local Verification

```sh
dart analyze .
# Run package tests in each packages/* directory, plus:
(cd app && flutter test)
dart run tool/licence_check.dart
./tool/coverage.sh
```

---

## Native Libraries & Optional Helpers

CrispFolio works in pure Dart out of the box (using a small Wasm math module in browsers). Optional native helpers accelerate heavy workloads on desktop and mobile:

- **CrispASR & CrispEmbed** (`$CRISPASR_LIBRARY`, `$CRISPEMBED_LIBRARY`): Needed for on-device MADLAD translation and local native OCR (`Lector`), and accelerate semantic search and diacritic models. Build into the app before `flutter build` with `native/build.sh <linux|macos|android|ios>`.
- **CrispNLP** (`$CRISPNLP_EXECUTABLE` or `native/build.sh nlp <macos|linux|windows>`): Optional desktop helper for on-demand Universal POS tags, grammatical splits, and dependency trees in Arabic, Greek, Hebrew, Persian, and Latin. Models download only on request with SHA-256 verification and run offline. See [`docs/crispnlp.md`](docs/crispnlp.md).
- **Crisp Arud** (`$CRISP_ARUD_EXECUTABLE` or `crisp-arud` on `PATH`): Optional offline C++ Arabic classical metre scanner built from [`crisp-diacritics`](https://github.com/CrispStrobe/crisp-diacritics) (`folio arud`).
- **Private On-Device Scripture Imports:** Users can import the original [Quranic Arabic Corpus morphology 0.4 file](https://corpus.quran.com/download/) or custom `*.tafsir.json` commentaries locally on-device; both stay private and excluded from the catalogue.

---

## Documentation Map

Start with [`docs/README.md`](docs/README.md) for the full documentation hub.

### User Guides
| Document | Contents |
|---|---|
| [`docs/GETTING_STARTED.md`](docs/GETTING_STARTED.md) | New-user walkthrough: installing texts & dictionaries, parallel reading, search syntax, importing/exporting files, and setting up MCP |
| [`docs/CLI_REFERENCE.md`](docs/CLI_REFERENCE.md) | Complete reference for all 156 `folio` CLI commands, parameters, defaults, output formats, and MCP tools |
| [`docs/SCHOLARLY_TOOLS.md`](docs/SCHOLARLY_TOOLS.md) | 11-language Philosophical Terminology Registry, canonical identity, Arabic names, quotations, shelfmarks, diplomatic sync, historical dictionaries, apparatus, and reception chains |
| [`docs/DH_WORKBENCH.md`](docs/DH_WORKBENCH.md) | TEI structural search & CQP queries, sortable KWIC, Word Sketches, keyness & Volcano plots, Document-Feature Matrices, PCA & document clustering, rolling stylometry, OLS/Pettitt trends, diachronic corpus explorer (`folio diachronic`), local R/Python bridge & Zenodo Methods Appendix, interactive research notebooks (`folio notebook`), assisted research hypotheses (`folio hypotheses`), n-grams, text reuse, Tesserae allusions, Passim consensus alignment, borrowing heatmaps & `eval-reuse`, blinded multi-reviewer adjudication & IAA (`folio adjudicate`), multi-evidence intertextuality networks (`folio intertext-network`), persistent sidecar indexes, citation graphs, UD treebanking, multi-witness collation, stemmatology, critical publishing, and the Workbench Console |
| [`docs/RESEARCH.md`](docs/RESEARCH.md) | Reproducible JSON corpus-study recipes (`folio research` and **Statistics → Research recipes**) with coverage-aware UD feature tables, KWIC, keyness, directed reuse review, and methods reports |
| [`docs/CORPUS_GRAPH.md`](docs/CORPUS_GRAPH.md) | How-to guide & API reference for Text-Fabric (`.tf`) import/export, stand-off `.folio-layer` overlays, `GraphQuery` syntax, node traversal, auto-documentation, and Dart APIs |
| [`docs/MCP_SERVER.md`](docs/MCP_SERVER.md) | Setup guide & API reference for connecting AI assistants via `folio mcp` (tools, `folio://corpus/…` resources, guided prompts, privacy & licence rules) |
| [`docs/LEARNING.md`](docs/LEARNING.md) | Corpus-based vocabulary & grammar learning, [Anki sync](docs/LEARNING-ANKI.md), and [pronunciation & read-aloud](docs/LEARNING-SPEECH.md) |
| [`docs/SCRIPTURE_PARITY.md`](docs/SCRIPTURE_PARITY.md) | Multi-day reading plans, cross-device progress transfer, comparative topics, and usage screening |
| [`docs/QURAN_WORKBENCH.md`](docs/QURAN_WORKBENCH.md) | Two-tier Quranic datasets, divisions, paleographic *rasm*, multi-format importers (Tanzil, QUL, AlQuran Cloud, QAC, EQTB, Shamela, KITAB `passim`), *qirāʾāt* apparatus, *tafsīr*/*isnād*/*mutašābihāt*/*taǧwīd*, 10-stage audited research dossier, IIIF codices, MAKHZAN/Kraken HTR, OpenSLR/QUL audio, and CLI/MCP/GUI workflows |
| [`docs/INTERTEXT_RECEPTION.md`](docs/INTERTEXT_RECEPTION.md) | 4-layer cross-lingual textual reception workbench across Hebrew Bible, Apocrypha, Rabbinic, Syriac/Patristic, Christian-Arabic, Quran, and Tafsīr: motif/translation-pivot discovery, Semitic cognate alignment (`ar`/`hbo`/`arc`/`syr`/`gez`), typed intertext graphs (RDF/TEI/GraphML/DOT), TUK/Sefaria/Syriaca/BIBLINDEX importers, 3 methodological guardrails, and `CrispEmbed`/Colab fine-tuning roadmap |
| [`docs/crispnlp.md`](docs/crispnlp.md) | Offline NLP (CrispNLP & external CoNLL-U taggers), Arabic/Hebrew/Greek vocalization, and verse scansion |
| [`docs/LOCAL_OCR.md`](docs/LOCAL_OCR.md) | Native offline OCR/HTR and scan proofreading (see also [`docs/WEB_OCR.md`](docs/WEB_OCR.md)) |
| [`docs/CORPUS_LICENCE_TIERS.md`](docs/CORPUS_LICENCE_TIERS.md) | Tier A (store-safe) vs. Tier B (open opt-in) licensing policy and private imports |

### Roadmap, Architecture & Provenance
| Document | Contents |
|---|---|
| [`PLAN.md`](PLAN.md) | Active roadmap ahead ([manual device checklists](docs/PLAN.md)) |
| [`docs/HISTORY.md`](docs/HISTORY.md) | Completed milestones, past benchmarks, and archived development notes |
| [`docs/DESIGN.md`](docs/DESIGN.md) | Architecture, pack format, and design decisions |
| [`docs/SOURCES.md`](docs/SOURCES.md) | Corpora, editions, provenance, and licences (see also [`ARABIC-LEXICAL-SOURCES.md`](docs/ARABIC-LEXICAL-SOURCES.md), [`LEXICON_SOURCES.md`](docs/LEXICON_SOURCES.md), [`BIBLICAL_COVERAGE.md`](docs/BIBLICAL_COVERAGE.md), [`MEDIEVAL_SOURCES.md`](docs/MEDIEVAL_SOURCES.md)) |

---

## Data Assets, Licences & Attribution

### Prebuilt Assets & Catalogue Tiers

Prebuilt text packs, `greCy` models, and semantic search vector sets are hosted at pinned revisions of the Hugging Face dataset [`cstr/crispfolio-sources`](https://huggingface.co/datasets/cstr/crispfolio-sources) (referenced via `CatalogueEntry.ourFiles`). Maintainers can verify a staging directory locally without uploading via `python3 tool/publish_assets.py FOLDER`.

- **Tier A (store-safe):** Public-domain, CC0, and permissive CC BY texts and lexicons eligible for all builds, including App Store builds (`Licence.storeSafe`).
- **Tier B (optional, full open builds only):** Openly licensed resources under share-alike or noncommercial terms (`CC BY-SA`, `CC BY-NC-SA`, `ODbL`, etc.). Always check the licence displayed on each resource.
- **Excluded:** No-derivatives (`ND`), research-only, and unresolved-rights materials are excluded from redistribution.

### Software Licence & Source Availability

CrispFolio’s first-party software and documentation are licensed under the **[GNU AGPL version 3 with an additional Section 7 permission](LICENSE)**. This covers the reader, CLI, Dart packages, native and server code, build tools, and Arabic lookup. The additional permission follows [WordUniverse](https://github.com/CrispStrobe/WordUniverse/blob/1a22b8effbd65f4093481159ee28d970c6f4527c/LICENSE) and permits distribution through app marketplaces whose terms would otherwise conflict with Section 10; all other AGPLv3 obligations remain in force.

- Distribute the licence and notices with binaries and provide recipients with the complete Corresponding Source for the actual build (including modifications, build scripts, and installation information).
- For network use of modified versions, comply with AGPLv3 Section 13.
- In the app, **About** links to the build’s source revision and displays the software licence offline. [Tagged releases](https://github.com/CrispStrobe/CrispFolio/releases) include source archives for builds produced by the release workflow.
- [`NOTICE`](NOTICE) retains earlier MIT attribution and third-party credits (earlier MIT releases keep their terms). External texts, dictionaries, examples, models, and fonts retain their own licences; see [`docs/SOURCES.md`](docs/SOURCES.md) and [`docs/ARABIC-LEXICAL-SOURCES.md`](docs/ARABIC-LEXICAL-SOURCES.md).
