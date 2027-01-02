# Digital Humanities & Corpus Linguistics Workbench

This guide covers corpus statistics, text reuse, treebank annotation, collation and critical publishing. The reader, CLI, Workbench Console and MCP share many operations. Check the [command mapping](CLI_REFERENCE.md) for interface availability. When comparing results, record the edition, annotations, model versions and analysis settings.

See [Reproducible corpus studies](RESEARCH.md) for shared GUI and CLI recipes, layer coverage, statistical export and directed reuse review.

[Browse the handbook by research question](dh/README.md) · [Study designs](CASE_STUDIES.md) · [Methods](METHODOLOGY.md) · [Command index](COMMAND_INDEX.md)

The section numbers below preserve links from earlier versions. The detailed commands and tables now live in individual chapters. Names such as `aug` and `scope:patristics` refer to local texts and saved collections.

## 1. TEI Structural Search, CQP Queries & Tag Aggregation

- [Corpus search](dh/CORPUS_SEARCH.md) — Does a writer use deus outside quotations?

## 2. Concordances, Word Sketches, Keyness, Matrices & Stylometry

All corpus-statistics tools accept single texts, comma-separated IDs, `all`, or saved search scopes (`scope:<name>`), and can slice corpora by TEI element (`--structure=quote` or `--structure=-quote`) or CorpusGraph node (`--graph_node='clause[typ=WayX]'`).

### Using Statistics & Word Sketch in the Reader App
Open **Statistics** from the main navigation to access all charts interactively: TTR/MATTR summary, TEI tag & 2D cross-tabulation explorer, **Correspondence Analysis** scatter plot, **Word trends** line chart (with OLS slope/$R^2$ and Pettitt change-point shift badges), **Diachronic** corpus explorer (with bin-width chips, gap & undated-text disclosure, 95% confidence intervals, expandable passage links into the Reader, and CSV/SVG export), **Keywords** table with interactive **Volcano plot**, **Document-Feature Matrix & R / Python Export** card, **PCA & Document Clustering** card (with clickable PC1 feature-loading chips that brush straight into KWIC), **N-grams & bundles**, **Stylometry (Delta)** with **Rolling Stylometry** window strip and Newick/CSV export, clickable **Word cloud**, **Vocabulary growth** chart, and visual **Dispersion barcode + sortable KWIC**. Use the top toolbar shortcuts to jump straight to **Word Sketch**, **Text reuse**, **Research recipes**, or the **Workbench Console** (`</>`).

Selecting a **Part** or **TEI tag** filters richness, collocation association metrics, hit dispersion, brushed KWIC, Correspondence Analysis, and Word Sketch to those original tokens without bridging across excluded gaps. Use **Copy JSON receipt** (in the **Statistics** toolbar, **Collocation association metrics**, **Correspondence Analysis**, **DFM**, **Keywords**, **N-grams**, or **Word Sketch**) to copy a `folio.statistics-receipt` v1 JSON record binding the edition's SHA-256 byte digest, engine version, active scope token counts, exclusion list, settings, and output digest (`output_sha256`).

- [Concordances](dh/CONCORDANCES.md) — What does the concordance leave out?
- [Collocations and word sketches](dh/COLLOCATIONS.md) — Is puer always the agent of its verb?
- [Keyness and lexical distributions](dh/KEYNESS.md) — Does one passive make the target distinctive?
- [Stylometry and clustering](dh/STYLOMETRY.md) — Does grouping follow authorship or vocabulary shared by a genre?
- [Document-feature matrices](dh/MATRICES.md) — Which texts contribute to each feature?
- [Diachronic analysis](dh/DIACHRONIC_ANALYSIS.md) — Does an apparent change survive a different date boundary?

## 3. Text Reuse, Unattributed Citations, Heatmaps & Evaluation (`folio reuse`, `folio eval-reuse`, `folio citation-graph`)

- [Text reuse and review](dh/TEXT_REUSE.md) — Which known parallels does the retrieval method miss?
- [Semantic retrieval](dh/SEMANTIC_SEARCH.md) — Can a translation help locate a passage without shared words?
- [Intertextuality and networks](dh/INTERTEXTUALITY.md) — Could two passages share an earlier source?

## 4. Universal Dependencies Treebanking & External NLP (`folio tag-external`, `folio correct-token`, `folio eval-ud`, `folio prosody-overlay`)

- [Treebanks and annotation review](dh/TREEBANKING.md) — Where do two analyses of the same words diverge?

## 5. Multi-Witness Collation, Stemmatology & Critical Publishing

- [Collating witnesses](dh/COLLATION.md) — Do spelling variants obscure an omission?
- [Witness relationships](dh/STEMMATOLOGY.md) — Which groupings depend on a single reading?
- [Preparing a critical edition](dh/CRITICAL_EDITIONS.md) — Can a reader reconstruct the decision at each locus?

## 6. Reproducible Workbench Scripts, CLI REPL & GUI Console (`folio run`, `folio shell`)

- [Research notebooks and scripts](dh/RESEARCH_NOTEBOOKS.md) — Can a colleague reproduce the sequence of decisions?

## 7. Local R / Python Data Bridge, Zenodo Methods Appendix & Visual Brushing (`folio serve-data`, `folio appendix`)

- [R and Python exchange](dh/R_AND_PYTHON.md) — Can the external analysis recover the original counts?

## 8. Persistent Multi-Pack Sidecar Indexes & Background Workers (`folio index`)

- [Indexes and background jobs](dh/INDEXES.md) — Does the index describe this version of the corpus?

## 9. Unsupervised Topic Modeling (`folio topic-model`)

- [Topic modelling](dh/TOPIC_MODELLING.md) — Does a topic recur across works or just one chapter?

## 10. Authorship Verification & Craig’s Zeta (`folio authorship`)

- [Authorship verification](dh/AUTHORSHIP.md) — How often does the procedure reject a known author?

## 11. Morphosyntactic & Dependency Grammar Profiling (`folio grammar-profile`)

- [Grammatical profiles](dh/GRAMMAR.md) — Are differences in dependency length due to tokenisation?
