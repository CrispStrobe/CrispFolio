# Digital Humanities & Corpus Linguistics Workbench

CrispFolio combines four digital-humanities workflows in one offline tool — **corpus search & statistics**, **text reuse & citation networks**, **Universal Dependencies treebanking**, and **multi-witness collation, stemmatology & critical publishing** — with identical results in the **Reader App**, the **CLI (`folio`)**, the **Workbench Console (`folio run` / `folio shell`)**, and **MCP (`folio mcp`)**.

See [Reproducible corpus studies](RESEARCH.md) for shared GUI and CLI recipes, layer coverage, statistical export and directed reuse review.

---

## 1. TEI Structural Search, CQP Queries & Tag Aggregation

When you import a TEI XML file (`folio import book.xml`), CrispFolio automatically preserves structural elements (`<cit>`, `<quote>`, `<q>`, `<bibl>`, `<ref>`, `<persName>`, `<placeName>`, `<foreign>`, `<term>`, `<title>`, `<rs>`, `<date>`, `<said>`) and their key attributes (`type`, `subtype`, `corresp`, `target`, `ref`, `key`, `source`, `who`, `xml:lang`, `xml:id`, `ana`, `when`, `n`, `role`) so you can filter and count them without writing XQuery.

### Structural Scoping & CQP Query Syntax
Use these patterns in the Reader **Search** page, `folio search`, `folio concordance`, and `folio matrix`:

```sh
# Restrict to (or exclude) a TEI element or attribute value
folio search aug 'in:quote lemma:deus'
folio search aug '-in:quote lemma:deus'
folio search aug 'in:cit[type=biblical] "in principio"'
folio search aug 'in:cit/bibl JHN'

# CQP token sequences, wildcards, regex literals (/pat/), alternation, and quantifiers
folio search aug '[pos="ADP"] [pos="NOUN"]{1,2}'
folio search aug '([pos="ADJ"]|[pos="DET"])+ [lemma=/^de.*/i]'

# Labeled grammatical agreement constraints, sentence boundaries, and dependency edges
folio search my-tb 'a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case within s'
folio search my-tb 'v:[pos="VERB"] n:[pos="NOUN"] :: dep(v, n, "obj") within s'
```

### Counting TEI Tags & Explicit Citations (`folio aggregate`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--tag` | `*` | TEI element selector (e.g. `cit`, `quote`, `persName`, `cit[type=biblical]`, `cit/bibl`) |
| `--group_by` | `tag` | Grouping key: `tag`, `text`, `part`, `ref`, `@attr`, or `child/@attr` (e.g. `bibl/@corresp`) |
| `--col_by` | *(none)* | Optional second grouping key for a 2D cross-tabulation with $\chi^2$ & Cramér’s $V$ (e.g. `part`, `pack`, `@type`) |
| `--limit` / `--samples` | `50` / `3` | Maximum groups (up to `200`) and sample spans per group (up to `10`) |
| `--format` | `text` | `text`, `csv`, or `markdown` (use global `--json` for JSON) |

```sh
folio aggregate aug                                                   # list all TEI tags
folio aggregate all --tag=cit --group_by=bibl/@corresp --format=markdown # top cited works
folio aggregate plato --tag=persName --group_by=@ref --format=csv     # prosopography table
folio aggregate aug --tag=cit --group_by=@type --col_by=part --format=csv
```

### Structured TEI Element Extraction & Entity Networks (`folio tei-extract`, `folio tei-network`)
Extract complete BaseX/eXist-db-style tabular rows for any TEI element — capturing nested child tags (`quote`, `bibl`, `ref`), child attributes (`@corresp`, `@target`, `@ref`), enclosing `<said @who>` speaker attribution, and optional regex filtering — or build undirected weighted co-occurrence networks of `<persName>`, `<placeName>`, or `<bibl>` entities for Gephi (`graphml`), Graphviz (`dot`), or CSV:

```sh
# Extract all biblical citations with nested <quote> & <bibl> and enclosing <said @who> speakers
folio tei-extract scope:patristics --selector='cit[type=biblical]' --children=quote,bibl --where_attr='bibl/@corresp' --where_pattern='JHN' --format=csv > john_cits.csv

# Build a passage-level <persName> co-occurrence network for Gephi
folio tei-network plato --tag=persName --group_by=auto --unit=passage --min_weight=2 --format=graphml > speakers.graphml
```

---

## 2. Concordances, Word Sketches, Keyness, Matrices & Stylometry

All corpus-statistics tools accept single texts, comma-separated IDs, `all`, or saved search scopes (`scope:<name>`), and can slice corpora by TEI element (`--structure=quote` or `--structure=-quote`) or CorpusGraph node (`--graph_node='clause[typ=WayX]'`).

### Sortable KWIC Concordance & Dispersion Barcode (`folio concordance`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `query` *(required)* | — | Plain word, phrase, `in:<tag>`, or full CQP query |
| `--sort` | `right1` | `document`, `node`, `left1`..`left3`, `right1`..`right3`, or `gdex` (good-example ranking) |
| `--window` | `5` | Context tokens on each side (`1`–`20`) |
| `--structure` / `--graph_node` | *(none)* | Optional TEI or CorpusGraph subcorpus filter |
| `--sample` / `--seed` | `0` / `42` | Deterministic random thinning (`0` = keep all hits) |
| `--breakdown` | *(none)* | Frequency breakdown of a context slot, e.g. `R1.pos` or `L1.lemma` |
| `--limit` | `50` | Maximum KWIC lines (`1`–`500`) |
| `--format` | `text` | `text`, `json`, `csv`, or `tsv` |

```sh
folio concordance scope:patristics 'in:quote lemma:deus' --sort=left1 --format=csv
folio concordance my-tb '[pos="VERB"]' --sort=gdex --sample=50 --seed=7 --breakdown=R1.pos
```

### Word Sketches, Sketch Diff & Distributional Thesaurus (`folio sketch`, `folio sketch-diff`, `folio thesaurus`)
Groups collocates by Universal Dependencies grammatical relation (active/passive split, 2-hop prepositional `obl/nmod + case` constructions, symmetric coordination) ranked by LogDice, with GDEX-scored illustrative examples, optional diachronic tracking (`--over_time=yes`), and 2-hop collocation networks.

| Parameter (`folio sketch`) | Default | Description |
|---|---|---|
| `text` *(required)* / `word` *(required)* | — | Text selector and target word/lemma |
| `--pos` | *(all)* | Filter target by UPOS (`VERB`, `NOUN`, `ADJ`, …) |
| `--structure` / `--graph_node` | *(none)* | Optional TEI or CorpusGraph filter |
| `--grammar` | *(built-in UD)* | Custom declarative Sketch Grammar rules (semicolon- or newline-separated) |
| `--gdex` | `yes` | Pick illustrative examples by GDEX quality score (`yes`/`no`) |
| `--over_time` / `--bins` | `no` / `3` | Track collocate shifts across texts or `2`–`12` sequential slices |
| `--network` | `no` | 2-hop collocation network: `no`, `yes`, `dot`, or `graphml` |
| `--limit` | `15` | Maximum collocates per relation (`1`–`50`) |

```sh
folio sketch scope:patristics deus --limit=15 --network=graphml > deus_net.graphml
folio sketch my-tb amo --pos=VERB --over_time=yes --bins=4
folio sketch-diff sblgnt λόγος σοφία
folio thesaurus scope:patristics mundus --limit=15
```

### Keyness, Textometry, Vocab Growth, Trends, N-Grams & Stylometry

```sh
# Dispersion-aware keywords (Dunning G², Log Ratio, %DIFF, BIC, Range %, Gries DP, Welch's t)
folio keyness aug --reference=scope:chronicles --unit=morph --sort=welcht --limit=30

# Lexical richness (TTR, MATTR, hapax), 5-metric collocations, dispersion & 2D Correspondence Analysis
folio textometry scope:patristics --structure=quote --query='lemma:deus' --metric=logdice --ca=yes

# Cumulative Vocabulary Growth Curve V(N), hapax V1(N), Heaps's Law (K, β) & Zipf α
folio vocab-growth scope:patristics --steps=20 --format=csv > growth.csv

# Multi-word frequency trajectories with Mann–Kendall τ, Spearman ρ, OLS slope/R², and Pettitt change-point shift
folio trends aug deus,gratia,fides --segments=10

# Contiguous n-grams and k-skip lexical bundles
folio ngrams scope:patristics --n=3 --skip=1 --min_freq=3 --format=csv > bundles.csv

# Burrows's Delta authorship attribution (cosine, classic, or quadratic) + Newick tree
folio stylometry scope:patristics --target=aug --metric=cosine --mfw=100 --format=newick
```

Keyness uses the signed, **uncorrected full 2×2 likelihood-ratio statistic**
(term and all other features across both corpora). To compare to quanteda,
select `measure = "lr", correction = "none"`, not its default Williams
correction. This supersedes the earlier occurrence-only calculation:
historical G², BIC and rankings can differ, even with unchanged counts.
The log-ratio smoothing rule is unchanged. The STUDY-01 synthetic fixture
now checks exact signed G² and log ratio, both corpus sizes and term counts;
`tool/study12_quanteda_keyness.R` independently evaluates the same fixture
in both corpus orientations using pinned quanteda source revisions. It compares
all raw (unrounded) CrispFolio observations after independently matching
the fixture's Latin v-to-u normalization with the independently calculated
four-cell statistic and log ratio, and the quanteda result with its documented
numerical convention. The pinned quanteda implementation adds 1e-9 inside its
logarithms even with `correction = "none"`; the exact statistic does not. Its
numerical difference is bounded by 2e-9 times the combined token count (plus
roundoff). Equal-rate and zero-frequency cases are included; a zero column
margin yields no finite quanteda G² and is reported as unsupported rather than
silently mapped to a score. These are synthetic regression checks, not a
held-out corpus benchmark. See the [reconciliation notes](research/study12-keyness.md).

### PCA, Document Clustering & Rolling Stylometry (`folio cluster`, `folio rolling-style`)
Run multivariate modeling directly on any corpus Document-Feature Matrix without leaving CrispFolio:

| Command | Key Parameters | What It Computes |
|---|---|---|
| `folio cluster` | `text*`, `--method=ward\|average\|complete\|kmeans\|pca`, `--k=3`, `--unit=auto`, `--weighting=tfidf`, `--by_part=no`, `--max_features=250`, `--seed=42`, `--format=text\|json\|csv\|newick` | Principal Component Analysis (coordinates, explained variance %, top positive/negative feature loadings), K-Means++ or hierarchical clustering (`ward`, `average`, `complete`), Silhouette quality score, distinctive features per cluster, and Newick dendrogram |
| `folio rolling-style` | `target*`, `--references*`, `--window=500`, `--step=250`, `--mfw=100`, `--metric=cosine\|classic\|quadratic`, `--format=text\|json\|csv` | R `stylo`-style sliding-window authorship attribution across a long target text, reporting per-window closest reference, runner-up margin, attribution share %, and detected stylistic/authorship shift breakpoints |

```sh
# Hierarchical Ward clustering + Silhouette score + Newick dendrogram
folio cluster scope:patristics --method=ward --k=3 --weighting=tfidf --format=newick

# PCA coordinates & feature loadings for plotting
folio cluster scope:patristics --method=pca --format=csv > pca_coords.csv

# Sliding-window rolling attribution to detect composite sections or interpolations
folio rolling-style pseudo_aristotle --references=aristotle,alexander,proclus --window=400 --step=200 --format=csv > rolling.csv
```

### Document-Feature Matrix & R / Python Export (`folio matrix`)
Export any corpus directly into **R (`quanteda`, `stylo`)** or **Python (`pandas`, `scikit-learn`)**:

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--unit` | `auto` | `auto`, `lemma`, `word`, `pos`, `morph`, `deprel`, `bigram`, or `trigram` |
| `--weighting` | `raw` | `raw`, `per10k`, or `tfidf` |
| `--by_part` | `no` | `yes`: make each structural book/part a separate matrix row |
| `--min_freq` / `--max_features` | `1` / `250` | Frequency threshold and column cap (up to `5000`) |
| `--queries` | *(none)* | Semicolon-separated CQL queries to count as custom feature columns |
| `--format` | `summary` | `summary`, `csv`, `tsv`, `mtx` (Matrix Market), `docvars`, `r`, or `python` |

```sh
folio matrix scope:patristics --unit=lemma --weighting=tfidf --format=csv > dfm.csv
folio matrix scope:patristics --format=docvars > docvars.csv
folio matrix scope:patristics --format=r > starter_quanteda.R
folio matrix scope:patristics --queries='[pos="VERB" & morph="*Pass*"];in:quote lemma:deus' --format=csv
```

### Diachronic Corpus Explorer (`folio diachronic`)
Track words, lemmas, or CQP grammatical constructions across chronological bins without hiding missing centuries or fabricating dates for undated editions:

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `queries` *(required)* | — | Comma- or semicolon-separated words, lemmas, or CQP queries to track |
| `--bin_years` | `100` | Chronological bin width in years (`1`–`1000`) |
| `--from_year` / `--to_year` | *(auto)* | Optional inclusive start and end year filters (e.g., `1000` to `1500`) |
| `--language` / `--author` | *(all)* | Optional ISO language code or author/title substring filter |
| `--contrast_split` | *(none)* | Optional split year computing early (`<year`) vs. late (`>=year`) signed Dunning $G^2$ and Log Ratio |
| `--format` | `text` | `text`, `json`, `csv`, or publication-ready `svg` (with shaded empty gaps and 95% confidence error bars) |

Empty periods between dated works are rendered explicitly as chronological **gap bins**, undated texts are isolated and reported separately (never imputed), approximate dates (`c.`, `circa`, century spans) are flagged per bin, and every non-empty bin reports document-level 95% confidence intervals alongside clickable sample passages.

```sh
# Track vocabulary shift across centuries with an early-vs-late contrast at 1200
folio diachronic scope:latin --queries=ratio,gratia --bin_years=100 --contrast_split=1200

# Export publication-ready SVG chart (with shaded gaps & 95% CI error bars) or CSV table
folio diachronic scope:latin --queries='[pos="VERB" & morph="*Pass*"]' --bin_years=50 --format=svg > passive_shift.svg
folio diachronic scope:latin --queries=ratio,natura --from_year=1000 --to_year=1500 --format=csv > diachronic.csv
```

### Using Statistics & Word Sketch in the Reader App
Open **Statistics** from the main navigation to access all charts interactively: TTR/MATTR summary, TEI tag & 2D cross-tabulation explorer, **Correspondence Analysis** scatter plot, **Word trends** line chart (with OLS slope/$R^2$ and Pettitt change-point shift badges), **Diachronic** corpus explorer (with bin-width chips, gap & undated-text disclosure, 95% confidence intervals, expandable passage links into the Reader, and CSV/SVG export), **Keywords** table with interactive **Volcano plot**, **Document-Feature Matrix & R / Python Export** card, **PCA & Document Clustering** card (with clickable PC1 feature-loading chips that brush straight into KWIC), **N-grams & bundles**, **Stylometry (Delta)** with **Rolling Stylometry** window strip and Newick/CSV export, clickable **Word cloud**, **Vocabulary growth** chart, and visual **Dispersion barcode + sortable KWIC**. Use the top toolbar shortcuts to jump straight to **Word Sketch**, **Text reuse**, **Research recipes**, or the **Workbench Console** (`</>`).

---

## 3. Text Reuse, Unattributed Citations, Heatmaps & Evaluation (`folio reuse`, `folio eval-reuse`, `folio citation-graph`)

Find verbatim borrowings, OCR-noisy character-level matches, rare-word and **Tesserae** literary/conceptual allusions (distance-penalized inverse-frequency + phonetic trigram echo + cross-lingual philosophical concept bridge), and dense semantic paraphrases (across texts prepared with `folio prepare`). Overlap-density community clustering prevents single-linkage transitive drift across unrelated spans, orders cluster witnesses chronologically, and optionally produces Passim-style multi-sequence consensus alignments, section-by-section borrowing heatmaps (CSV/SVG), and licence-screened AI triage prompts.

### Parameters (`folio reuse` / MCP `corpus_text_reuse`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--against` | *(all pairs)* | Optional target text ID(s) to compare against |
| `--mode` | `hybrid` | `verbatim`, `allusion`, `tesserae` (distance-penalized rare-word + phonetic + concept-bridge), `paraphrase`, `hybrid`, or `all` |
| `--feature` | `auto` | `auto`, `char` (OCR/clitic-resilient character $k$-grams), `surface`, `spelling`, `lemma`, or `domain` |
| `--min_tokens` | `4` | Minimum aligned tokens per match |
| `--unattributed` | `no` | `yes`: hide matches already marked inside TEI `<quote>`/`<cit>` or *apparatus fontium* |
| `--common_source` | *(none)* | Comma-separated canonical anchor IDs (e.g. `vulgata,sblgnt`) to flag secondary shared-source matches |
| `--min_cosine` | `0.72` | Cosine similarity cutoff (`0..1`) for `paraphrase` / `all` |
| `--cluster` | `yes` | `yes`: group overlapping reused passages into overlap-density transmission communities |
| `--min_overlap` | `0.35` | Minimum community density (`0..1`) for clustering |
| `--cluster_align` | `no` | `yes`: compute Passim-style multi-sequence consensus alignment (ASCII, Markdown, JSON) for each cluster |
| `--verify_ai` | `no` | `yes`: emit licence-screened AI triage prompts (blocks ND / no-AI sources; outputs marked `ai-generated / unreviewed`) |
| `--align` | `no` | `yes`: include word-by-word alignment diff (`exact`, `fuzzy`, `substitute`, `insert`, `delete`) |
| `--promote` | `no` | `yes`: batch-promote matches into target packs’ *apparatus fontium* |
| `--heatmap` | `no` | Section-by-section borrowing heatmap export: `no`, `csv`, or `svg` |
| `--use_index` | `no` | `yes`: incrementally build/reuse persistent `.folio-ridx` sidecar index and include reuse stats |
| `--limit` | `30` | Maximum matches (`1`–`200`) |

### Evaluating Reuse Pipelines Against Gold Pairs (`folio eval-reuse`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--gold` *(required, `@file`)* | — | Gold-standard pairs as CSV/TSV (`source_id,source_ref,target_id,target_ref`) or JSON array |
| `--mode` / `--feature` | `hybrid` / `auto` | Reuse detector mode (`verbatim`, `allusion`, `tesserae`, `hybrid`, `all`) and feature level |
| `--min_tokens` / `--directed` | `4` / `no` | Minimum aligned tokens and whether to require exact source → target direction |
| `--limit` / `--format` | `100` / `text` | Maximum ranked predictions to evaluate (`1`–`500`) and output format (`text`, `json`, `markdown`) |

```sh
# Find unattributed, OCR-tolerant reuse with Passim cluster consensus alignment & guarded AI triage
folio reuse vul,aug,thom --mode=hybrid --feature=char --unattributed=yes --common_source=vul --min_overlap=0.35 --cluster_align=yes --verify_ai=yes

# Tesserae literary & cross-lingual conceptual allusions + SVG borrowing heatmap
folio reuse aristotle,aquinas --mode=tesserae --heatmap=svg > borrowing_heatmap.svg

# Cross-lingual semantic paraphrase + lexical fusion
folio reuse grc.aristotle,ar.averroes,la.averroes --mode=all --min_cosine=0.72

# Evaluate detector Precision, Recall, F1, and MRR against gold pairs
folio eval-reuse virgil,lucan --gold=@gold_allusions.csv --mode=tesserae --format=markdown > eval.md

# Export combined explicit TEI citations + detected reuse network for Gephi
folio citation-graph scope:patristics --include_reuse=yes --format=graphml > citations.graphml
```

### Blinded Review, Inter-Annotator Agreement & Adjudication (`folio adjudicate`)
Evaluate candidate text reuse rigorously across two or more independent offline scholars without leaking detector scores or overwriting anyone’s judgments:

| Parameter | Default | Description |
|---|---|---|
| `--action` | `agreement` | `blind` (export shuffled blinded JSONL packet), `merge` (conflict-preserving merge + edition-drift check), `agreement` (compute IAA metrics), or `export-gold` (versioned held-out gold set) |
| `--text` | *(optional)* | Text ID(s), `all`, or `scope:<name>` (required for `blind`; used for SHA-256 edition-drift verification and licence receipts) |
| `--reviews` / `--other_reviews` | *(none)* | Independent reviewer decision files (`@file` supported) in JSONL, JSON array, or CSV/TSV format |
| `--mode` | `hybrid` | Detector mode when `--action=blind` (`verbatim`, `allusion`, `tesserae`, `hybrid`, or `all`) |
| `--seed` | `42` | Deterministic seed for blinded packet shuffling and work-pair stratified `train`/`dev`/`test` splits |
| `--include_notes` | `no` | `no` strips private reviewer notes from exported gold sets; set `yes` only for internal review bundles |
| `--format` | `text` | `text`, `json`, `markdown`, `csv` (directly compatible with `folio eval-reuse --gold=@file`), or `jsonl` |

```sh
# 1. Export a deterministically shuffled blinded packet (detector scores hidden, SHA-256 digests stamped)
folio adjudicate --action=blind --text=aug,thom --mode=hybrid --seed=42 --format=jsonl > review_packet.jsonl

# 2. Merge two offline reviewers' decisions and compute Raw %, Cohen's κ, Fleiss's κ, Krippendorff's α & Span IoU
folio adjudicate --action=agreement --text=aug,thom --reviews=@alice.csv --other_reviews=@bob.csv --format=markdown > iaa.md

# 3. Export a versioned held-out gold set (work-pair stratified train/dev/test, private notes stripped)
folio adjudicate --action=export-gold --text=aug,thom --reviews=@adjudicated.json --format=csv > gold_eval.csv
folio eval-reuse aug,thom --gold=@gold_eval.csv --mode=tesserae --format=markdown
```

### Multi-Evidence Intertextuality Network (`folio intertext-network`)
Combine explicit TEI citations / *apparatus fontium*, candidate lexical reuse, literary/conceptual allusions, cross-lingual semantic paraphrases, and human-reviewed adjudications into one filterable directed network while keeping every evidence channel strictly distinct:

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--evidence` | `all` | Comma-separated evidence channels to retain: `all`, `explicitCitation`, `lexical`, `allusive`, `semantic`, `reviewed` |
| `--mode` | `hybrid` | Reuse detection mode (`hybrid`, `verbatim`, `allusion`, `tesserae`, or `all`) |
| `--common_source` | *(none)* | Optional comma-separated canonical anchor IDs (e.g., `vulgata,sblgnt`) to flag competing common sources |
| `--reviews` | *(none)* | Optional reviewer/adjudication decisions file (`@file` supported) to incorporate `reviewed` links |
| `--min_weight` | `0.0` | Minimum edge weight/score filter |
| `--uncertain_only` | `no` | `yes`: keep only edges with uncertain, contemporary, or reversed chronological direction |
| `--include_unmatched` | `yes` | `yes`: surface external cited works/passages not installed in your library as unmatched bridges |
| `--format` | `text` | `text`, `json`, `csv` (with `# filter=...` metadata), `graphml` (for Gephi/Cytoscape), or color-coded `dot` |

```sh
# Build a full multi-evidence network (explicit + lexical + allusive + reviewed) and export GraphML
folio intertext-network vul,aug,thom --mode=hybrid --common_source=vul --reviews=@adjudicated.csv --format=graphml > intertext.graphml

# Export only human-reviewed and explicit citations to CSV (preserving filter metadata)
folio intertext-network vul,aug,thom --evidence=reviewed,explicitCitation --reviews=@adjudicated.csv --format=csv > reviewed_edges.csv
```

In the Reader App, open **Text reuse** from Statistics or Phrases to toggle **All languages**, **Unattributed only**, **Common-source anchor** chips, `tesserae` allusion mode, inline color-coded **word alignment diffs**, Passim **Consensus MSA** multi-witness views with **Copy MSA** in the Clusters tab, the interactive section-by-section **Heatmap** tab (with **Copy Heatmap SVG** and **Copy Heatmap CSV**), the multi-evidence **Network** tab (filtering Explicit, Lexical, Allusive, Semantic, and Reviewed links separately, flagging competing common sources, uncertain/reversed chronology, and unmatched external bridges, jumping straight to side-by-side aligned readings, and copying filter-preserving CSV/GraphML), the toolbar **Blinded Review & Adjudication** dialog (one-tap blinded JSONL export, paste-to-merge IAA calculator with Cohen’s $\kappa$ / Fleiss’s $\kappa$ / Krippendorff’s $\alpha$ / edition-drift alerts, conflict-preserving adjudication chips, and held-out gold CSV export), the toolbar **Corpus Sidecar Indexes** dialog, licence-guarded **AI triage prompt** / **AI blocked** controls, automatic **OCR uncertainty** banners when provisional OCR packs are included, **Record fontium** / batch **Record all fontium** / **False positive** triage actions, and one-click CSV or GraphML export.

---

## 4. Universal Dependencies Treebanking & External NLP (`folio tag-external`, `folio correct-token`, `folio eval-ud`, `folio prosody-overlay`)

CrispFolio round-trips Universal Dependencies CoNLL-U (`FORM`, `LEMMA`, `UPOS`, `XPOS`, `FEATS`, `HEAD`, `DEPREL`, `SpaceAfter=No`, `NER`) and linguistic TEI `<w>` without data loss.

- **Tag with external pipelines:** Pipe any pack through **UDPipe**, **Stanza**, **spaCy**, **CLTK**, **TreeTagger**, **COMBO**, or any custom CoNLL-U command (`--cmd`). Add `--as-overlay` to store predictions as a non-destructive `.folio-layer` overlay (reporting UPOS/lemma/UAS/LAS agreement against existing tags) instead of modifying the base pack.
- **Correct tokens interactively:** Use `folio correct-token` or **Edit UD treebank** inside the reader’s **Word details** pane.
- **Evaluate tagger accuracy offline:** Use `folio eval-ud` to score UPOS, XPOS, UFeats, Lemma, AllTags, UAS, LAS, per-deprel F1, and UPOS confusion pairs against a gold treebank pack or CoNLL-U file.
- **Prosody overlays & CQP queries (`folio prosody-overlay`):** Compile Greek/Latin hexameter scansion or Arabic *arūḍ* JSON reports (`--arud_json=@arud.json`) into non-destructive `.folio-layer` `CorpusGraph` overlays (`verse_line metre=hexameter`, `verse_line arud_meter=al-tawil`), and optionally pass `--materialize=yes` to add queryable CQP token layers (`[metre_kind="dactyl"]`, `[metre_foot="5" & metre_caesura="yes"]`, `[arud_hemistich="first"]`).

| Parameter (`folio prosody-overlay`) | Default | Description |
|---|---|---|
| `text` *(required)* | — | Installed text ID to scan (Ancient Greek `grc` or Latin `la` for hexameter, or Arabic with `--arud_json`) |
| `--overlay_id` | `<text>.prosody` / `<text>.arud` | Custom stand-off overlay ID |
| `--mixed` | `no` | `yes`: apply stricter prose filtering when scanning mixed prose/verse texts |
| `--arud_json` | *(none)* | JSON array or JSONL output from `folio arud` (`@file` supported) |
| `--attach` | `yes` | Attach the built `.folio-layer` overlay to your library without modifying base pack bytes |
| `--materialize` | `no` | `yes`: also write queryable CQP token layers (`metre_foot`, `metre_kind`, `metre_caesura`, `arud_meter`, `arud_hemistich`) onto the pack |

```sh
folio import treebank.conllu --id=my-tb --title="Latin Treebank" --language=la --licence=CC0-1.0 --attribution="Editor"
folio tag-external my-tb --backend=udpipe --model=latin-perseus.udpipe --as-overlay --overlay-id=udpipe-run
folio correct-token my-tb --token=1 --lemma=optimus --pos=ADJ --relation=amod
folio eval-ud --predicted=my-tb --gold=gold-tb --format=markdown
folio export my-tb --format=conllu --out=corrected.conllu
folio export my-tb --format=tei-ling --out=annotated.xml

# Compile hexameter scansion into a stand-off overlay + queryable CQP layers
folio prosody-overlay aeneid --attach=yes --materialize=yes
folio graph-search aeneid 'verse_line metre=hexameter'
folio search aeneid '[metre_foot="5" & metre_kind="dactyl"]'

# Compile Arabic arūḍ scansion reports into a stand-off overlay
folio arud < qasida.txt > arud.json
folio prosody-overlay qasida --arud_json=@arud.json --attach=yes --materialize=yes
folio graph-search qasida 'verse_line arud_meter=al-tawil'
```

For Arabic news review, import one blank CoNLL-U pack per contributor partition and reviewer. The CrispEmbed token index maps Reader and CLI written POS edits to original UTF-8 byte ranges. Record clitic components in the matching review JSON. Export the edited pack as CoNLL-U and use the collector to recover written tags and component annotations for adjudication. This flow uses a CrispFolio build with `correct-token`. [Arabic review workflow and Colab verification](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/arabic-joint-review/README.md#written-pos-review-in-crispfolio)

---

## 5. Multi-Witness Collation, Stemmatology & Critical Publishing

### Multi-witness collation (`folio collate-multi`)
Align 2 or more installed witnesses simultaneously into a variant graph with historical spelling normalization and transposition detection:

```sh
folio collate-multi wit-a,wit-b,wit-c,wit-d --format=table
folio collate-multi wit-a,wit-b,wit-c,wit-d --format=tei > apparatus.xml
folio collate-multi wit-a,wit-b,wit-c --format=graphml > collation.graphml   # Stemmaweb-compatible
folio collate-multi wit-a,wit-b,wit-c --format=csv > collation.csv
```

In the Reader App, open **Collate** and switch to **Multi-witness** mode to select witnesses, import external CollateX/Stemmaweb GraphML, interactively reclassify variant categories, toggle live stemmatology, and copy TEI, GraphML, CSV, Newick, or NEXUS.

### Phylogenetic stemmatology, PAUP* diagnostics & CBGM (`folio stemma`, `folio stemma-diagnostics`, `folio family`)
Complement editorial **CBGM** (`folio family`, `folio arose`) with Neighbor-Joining/UPGMA trees, outgroup or midpoint rooting, bootstrap clade support, NJ-vs-UPGMA Robinson–Foulds topology distance, PAUP* per-site & ensemble Consistency Index (`CI`) and Retention Index (`RI`) homoplasy detection, Bandelt–Dress **Split Decomposition**, and standalone publication-grade vector **SVG** stemma rendering:

```sh
folio stemma my-apparatus --method=splits --bootstrap=100
folio stemma wit-a,wit-b,wit-c,wit-d --export=nexus > witnesses.nex
folio stemma wit-a,wit-b,wit-c,wit-d --export=splits-nexus > splits.nex
folio stemma --graphml="$(cat external.graphml)" --method=nj --export=newick

# Root at an outgroup (or midpoint), inspect PAUP* CI/RI homoplasy, and render a vector SVG stemma
folio stemma-diagnostics my-apparatus --root=midpoint --bootstrap=100 --format=svg > stemma.svg
folio stemma-diagnostics my-apparatus --root=CodexA --format=csv > site_ci_ri.csv
```

In the Reader App, open **Family of the witnesses** and toggle **Phylogeny & splits** to switch rooting (**Midpoint**, **Unrooted**, or any **Outgroup** witness), view the phylogram canvas, Fitch parsimony score, PAUP* `CI`/`RI` & homoplastic site counts, NJ↔UPGMA Robinson–Foulds distance, bootstrap support, contamination metrics, and one-click **Copy Stemma SVG**, Newick, NEXUS, SplitsTree, and Agreement CSV buttons.

### Authoring & publishing 4-stream critical editions (`folio annotate-apparatus`, `folio publish`, `folio export`)
Combine four synchronized streams — *apparatus criticus*, *apparatus fontium*, *apparatus testimoniorum*, and *commentary* — via `folio annotate-apparatus` or the **Add apparatus entry** dialog in the reader study pane, then publish to:
- **Standalone HTML5 Web Edition** (`--format=web-edition`): interactive zero-dependency reader with toggleable apparatus streams, diplomatic/normalized view, **Witness Reconstruction switcher** (displaying each manuscript’s full reconstructed text per passage), optional side-by-side translation, live search across witness text and apparatus, and an embedded midpoint-rooted vector **SVG stemma** with PAUP* `CI`/`RI` diagnostics.
- **Typst** (`--format=typst`): print-ready source with line numbers, RTL support, Conspectus Siglorum, and multi-stream footnotes.
- **LaTeX `reledmac`** (`--format=reledmac`): compilable XeLaTeX/LuaLaTeX source with `\Afootnote`–`\Dfootnote`.

```sh
folio annotate-apparatus my-ed --stream=criticus --passage=1.1 --token=2 --body="fecit" --witnesses="B C"
folio publish my-ed --translation=my-trans --format=web-edition > edition.html
folio export my-ed --format=typst --out=edition.typ
folio export my-ed --format=reledmac --out=edition.tex
```

---

## 6. Reproducible Workbench Scripts, CLI REPL & GUI Console (`folio run`, `folio shell`)

Automate multi-step analyses in a lightweight offline scripting language shared identically between the CLI (`folio run`, `folio shell`) and the Reader App’s **Workbench Console** (accessible via the `</>` icon on Statistics, Reuse, and Word Sketch pages).

### Language features
- **Comments & multi-line statements:** `#` comments, `;` or newline separators, `\` line continuations.
- **Variables:** `$pool = "vul,aug,thom"`, referenced later as `$pool`.
- **Every `folio` command:** Invoke any registered command with positional or `key=value` arguments.
- **Built-ins:** `texts`, `vars`, `clear`, `help [command]`.
- **Composable pipes:**
  - `| filter <field><op><val>` (`==`, `!=`, `>=`, `<=`, `>`, `<`, `~`)
  - `| sort <field> [asc|desc]`
  - `| take <n>`
  - `| count [by=<field>]`
  - `| select <col1,col2,…>`
  - `| csv` / `| tsv` / `| json`

```sh
# Run an inline pipeline
folio run --expr '
  $pool = "vul,aug,thom"
  $r = reuse $pool mode=hybrid feature=char unattributed=yes common_source=vul
  $r | filter aligned_tokens>=5 | count by=tier
  $r | select tier,score,significance,common_source | csv
'

# Run a saved .folio script file or start the interactive REPL
folio run study.folio
folio shell
```

### Interactive Research Notebooks (`folio notebook`)
Combine ordered narrative prose, executable Console commands, passage citations, tables, named subcorpora (with explicit inclusion and exclusion counts), and private researcher notes into a single replayable notebook that round-trips cleanly between JSON and `.folio` scripts:

| Parameter | Default | Description |
|---|---|---|
| `--action` | `export` | `init` (scaffold a new notebook), `replay` (execute every command cell headlessly on a clean installation), `to-script` / `from-script` (`.folio` round-trip), `subcorpus` (save query hits as a named subcorpus with inclusion/exclusion counts), or `export` |
| `--notebook` | *(none)* | Notebook JSON or `.folio` script (`@file` supported) |
| `--text` | *(optional)* | Text ID(s), `all`, or `scope:<name>` for SHA-256 pack receipts, Methods Appendix, and subcorpus counts |
| `--title` | `Research Notebook` | Notebook heading when initializing or importing from a script |
| `--name` / `--query` | `selected_subcorpus` / *(none)* | Subcorpus name and query when `--action=subcorpus` |
| `--include_private` | `no` | `no` strips private note cells/notes and redacts passage bodies from restricted/NC/ND/private editions while preserving citations; set `yes` only for internal backups |
| `--format` | `text` | `text`, `json`, `markdown` (embeds cryptographic Methods Appendix), `folio`, or `bundle` (sanitized notebook + Methods Appendix + R/Python bridge clients) |

```sh
# Create a notebook, round-trip to a .folio script, and replay headlessly
folio notebook --action=init --text=vul,aug,thom --title="Creation Study" --format=folio > study.folio
folio notebook --action=replay --text=vul,aug,thom --notebook=@study.folio --format=markdown > STUDY_REPORT.md

# Save query hits as a named subcorpus with auditable inclusion/exclusion counts
folio notebook --action=subcorpus --text=vul,aug,thom --notebook=@study.folio --name=creavit_set --query=creavit --format=bundle > bundle.json
```

In the Reader App, open **Workbench Console** (`</>`) and tap the **Research Notebook** icon in the toolbar to compose ordered narrative, command, and private-note cells, tap **Replay All** to re-execute every command cell with recorded history, and copy sanitized **Public Markdown**, **`.folio` Script**, or **Public Bundle JSON** in one tap (with private notes and restricted texts automatically withheld).

### Assisted Discovery & Research Hypotheses (`folio hypotheses`)
Surface candidate unusual constructions, diachronic shifts, and possible literary allusions by comparing target texts against an **explicit reference corpus**, with statistical multiple-testing controls, alternative explanations, and a strict human-review gate:

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Target text ID(s), `all`, or `scope:<name>` |
| `--reference` *(required)* | — | Explicit reference corpus text ID(s), `all`, or `scope:<name>` |
| `--kinds` | `all` | Comma-separated suggestion kinds: `all`, `construction`, `shift`, `allusion` |
| `--fdr_alpha` | `0.05` | Benjamini–Hochberg FDR threshold (`0`–`1`; Bonferroni $p$ is also reported) |
| `--budget` | `20` | Maximum ranked suggestions to return (`1`–`100`) |
| `--bin_years` | `100` | Chronological bin width in years for diachronic shift checks |
| `--common_source` | *(none)* | Optional comma-separated canonical anchor IDs flagged in allusion counter-hypotheses |
| `--assistant_model` | *(none)* | Optional model version tag for permission-checked verification prompts (automatically blocked fail-closed on NC, ND, no-AI, or private/restricted editions) |
| `--gold_keys` | *(none)* | Optional unseen gold hypothesis keys (`@file` supported) to compute Precision@K, Recall@K, FDR@K, and MAP at fixed human review budgets |
| `--format` | `text` | `text`, `json`, `markdown`, or `csv` |

> **Human review required:** Every generated item is labeled `unreviewedSuggestion` and is never promoted automatically to a scholarly attribution. Always inspect the linked primary-source passages and alternative explanations (dispersion skew, chronological gaps, provisional OCR, or shared common sources) before confirming a hypothesis.

```sh
# Rank unusual constructions, chronological shifts, and possible allusions with BH-FDR control
folio hypotheses schol_treatise --reference=scope:patristics --fdr_alpha=0.05 --budget=20 --format=markdown > hypotheses.md

# Evaluate Precision@K and MAP on held-out unseen gold keys
folio hypotheses schol_treatise --reference=scope:patristics --gold_keys=@unseen_gold.txt --format=json
```

In the Reader App, tap the **Suggest research hypotheses** lightbulb icon in **Workbench Console** (`</>`) to pick an explicit reference corpus, inspect effect sizes, 95% confidence intervals, BH-FDR $q$-values, and alternative explanations, jump straight into the **Reader** for any cited passage, manually **Confirm / Defer / Reject** suggestions, and copy Markdown or CSV reports.

---

## 7. Local R / Python Data Bridge, Zenodo Methods Appendix & Visual Brushing (`folio serve-data`, `folio appendix`)

### Live loopback data bridge (`folio serve-data`)
Start a strictly local-only (`127.0.0.1`), read-only HTTP server so R or Python notebooks can query your installed library directly without exporting intermediate CSV files:

```sh
folio serve-data --port=7420 --token=local-secret
```

| Option / Endpoint | Details |
|---|---|
| `--port` *(default `7420`)* | Local TCP port (`127.0.0.1` loopback only — never binds to external network interfaces) |
| `--token` *(or `FOLIO_DATA_TOKEN`)* | Optional bearer token checked via `Authorization: Bearer <token>` or `?token=...` |
| `/health`, `/texts` | Server health check and installed corpus inventory |
| `/dfm`, `/keyness`, `/concordance`, `/reuse`, `/sketch`, `/appendix` | Read-only JSON/CSV endpoints mirroring the corresponding `folio` commands |
| `/client.R`, `/client.py` | Ready-to-source helper clients (`folio_quanteda_dfm()`, `folio_keyness()`, `folio_reuse()` in R; `FolioClient.dfm_dataframe()`, `FolioClient.keyness()` in Python) |

> **Security guarantees:** `folio serve-data` binds strictly to `127.0.0.1`, validates loopback-only `Host` headers (defending against DNS rebinding), rejects cross-site browser requests (`Origin` / `Sec-Fetch-Site: cross-site`), uses constant-time token verification, and enforces strict read-only `GET` access (mutating options such as `promote=yes` on `/reuse` are rejected with HTTP `403`).

```r
# In R (uses the live loopback server without exporting CSV files)
source("http://127.0.0.1:7420/client.R?token=local-secret")
dfm <- folio_quanteda_dfm(texts = "vul,aug,thom", token = "local-secret")
```

```python
# In Python (requests / pandas)
from crispfolio import FolioClient  # fetched from http://127.0.0.1:7420/client.py
client = FolioClient("http://127.0.0.1:7420", token="local-secret")
df = client.dfm_dataframe(texts="vul,aug,thom", unit="lemma", weighting="tfidf")
```

### Zenodo-ready Methods Appendix (`folio appendix`)
Generate a self-contained publication bundle recording every pack’s exact SHA-256 digest, licence/tier, attribution, provisional OCR notices, and `.folio` pipeline script:

| Parameter (`folio appendix`) | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--title` | `CrispFolio Reproducible Methods Appendix` | Heading for the generated appendix |
| `--script` | *(none)* | Optional `.folio` pipeline script to embed verbatim (`@file` supported) |
| `--format` | `markdown` | `markdown`, `zenodo` (Zenodo metadata JSON), `json`, `r-client`, or `python-client` |
| `--base_url` | `http://127.0.0.1:7420` | Base loopback URL embedded when generating `r-client` or `python-client` |

```sh
folio appendix vul,aug,thom --title="Patristic Reuse Study" --script=@study.folio --format=markdown > METHODS.md
folio appendix vul,aug,thom --format=zenodo > zenodo.json
folio appendix vul,aug,thom --format=r-client > crispfolio.R
folio appendix vul,aug,thom --format=python-client > crispfolio.py
```

In the Reader App, tap the **Methods Appendix** button in **Workbench Console** (`</>`) to copy the full Markdown appendix in one tap.

### Cross-linked visual brushing & OCR uncertainty warnings
- **Cross-linked brushing:** In **Statistics**, tapping any term in **Correspondence Analysis (2D)**, **Keywords ($G^2$)**, or **Word cloud** opens the **Brushed** term bar linking directly to inline **GDEX KWIC** (tap any line to jump straight into the **Reader**), **Word Sketch**, **Trends**, and **Full search**.
- **OCR uncertainty warnings:** Whenever an analyzed subcorpus includes provisional or flagged OCR packs, `folio textometry`, `folio keyness`, `folio matrix`, and `folio reuse` emit an `ocr_warning` summary, and **Statistics** and **Text reuse** display an inline caution banner.

---

## 8. Persistent Multi-Pack Sidecar Indexes & Background Workers (`folio index`)

For large libraries with dozens or hundreds of installed texts, CrispFolio can persist compact binary sidecar indexes under `<FOLIO_HOME>/indexes/` instead of re-scanning every `.folio` pack on every query. Each sidecar records every indexed pack’s **SHA-256 digest**, so subsequent runs incrementally index only new or modified packs and reuse unchanged ones automatically.

### Sidecar index formats
- **`corpus.folio-cidx` (Corpus Inverted Postings):** Delta-varint compressed multi-pack inverted postings across `lemma`, `word`, `pos`, `relation`, and **decomposed Universal Dependencies `feat.*` columns** (for example `feat.Case`, `feat.Voice`, `feat.Tense`, `feat.Number`, `feat.Gender`, `feat.Mood`). Enables fast conjunction queries such as `pos=VERB & feat.Voice=Pass` across your entire library.
- **`reuse_<feature>.folio-ridx` (Winnowing Shingles):** Persistent character $k$-gram (`--feature=char`) or token-shingle (`auto`, `spelling`, `lemma`, `surface`) index for fast text-reuse candidate retrieval.
- **`semantic.folio-ann` (HNSW Vector Index):** Pure-Dart Hierarchical Navigable Small World (HNSW) approximate nearest-neighbor graph over texts prepared with `folio prepare`, enabling sub-quadratic cross-lingual paraphrase matching.

### Parameters (`folio index` / MCP `manage_corpus_indexes`)

| Parameter | Default | Description |
|---|---|---|
| `--action` | `status` | `status` (inspect files, sizes, pack counts, and columns), `build` (incremental update), `rebuild` (force full refresh), `query` (conjunction search against `.folio-cidx`), or `clear` (delete sidecars) |
| `--kind` | `all` | Target sidecar(s): `all`, `cidx`, `ridx`, or `ann` |
| `--text` | `all` | Text ID(s), `all`, or `scope:<name>` (used by `build`, `rebuild`, and `query`) |
| `--query` | *(none)* | Conjunction query for `--action=query`, e.g. `pos=VERB & feat.Voice=Pass` or `lemma=creo & feat.Tense=Pres` |
| `--feature` | `auto` | Shingle feature for `.folio-ridx`: `auto`, `char`, `spelling`, `lemma`, or `surface` |
| `--limit` | `50` | Maximum hits returned by `--action=query` (`1`–`500`) |

```sh
# 1. Build all persistent sidecar indexes for your library
folio index --action=build --kind=all

# 2. Inspect sidecar status, sizes, and indexed UD feat.* columns
folio index --action=status

# 3. After adding a new text, update incrementally (unchanged packs are reused automatically)
folio index --action=build --kind=cidx

# 4. Query decomposed UD morphological features across the entire library
folio index --action=query --query='pos=VERB & feat.Voice=Pass' --limit=50

# 5. Build a character k-gram reuse index for OCR-noisy historical corpora (or run reuse with --use_index=yes)
folio index --action=build --kind=ridx --feature=char
folio reuse vul,aug --mode=tesserae --use_index=yes

# 6. Remove cached sidecar files (base .folio packs are never modified)
folio index --action=clear --kind=all
```

### Managing sidecar indexes & background workers in the Reader App
- **Corpus Sidecar Indexes dialog:** In **Text reuse**, tap the storage icon in the top toolbar to inspect `.folio-cidx` / `.folio-ridx` status and indexed UD `feat.*` columns, trigger an incremental **Build / Update**, run interactive `feat.*` queries (such as `pos=VERB & feat.Voice=Pass`), or **Clear** cached sidecars.
- **Background workers & cancellation:** Long-running workbench operations — such as corpus-wide **Text reuse** scans — run off the main UI thread (using native background isolates on desktop/mobile and cooperative chunked scheduling on Web/Wasm). While a scan is running, the Reader App displays a live progress bar with the current stage and percentage together with a **Cancel** button that terminates the background worker immediately.

---

## 9. Unsupervised Topic Modeling (`folio topic-model`)

Discover latent thematic structure across chapters, passages, token chunks, or entire collections with two deterministic, offline estimators equivalent to **MALLET**, **R `topicmodels` / `stm`**, and **Python `gensim` / `scikit-learn`**:

- **Collapsed Gibbs Sampling LDA (`--algorithm=lda`):** Symmetric Dirichlet-multinomial topic modeling with post-burn-in posterior averaging and training perplexity.
- **Multiplicative-Update NMF (`--algorithm=nmf`):** Non-Negative Matrix Factorization over L2-normalized TF-IDF document vectors with Frobenius reconstruction error — fast and sharp even on smaller philological subcorpora.
- **Interpretability & Evaluation:** Every topic reports both top probability terms $P(w \mid z)$ and **FREX** (FRequency-EXclusivity) distinctive terms, **NPMI** and **UMass** topic coherence, **representative passages** (clickable directly into the Reader), and automatic **Diachronic Topic Proportions** whenever editions carry date metadata.

**Stopword policy:** Language-specific conservative defaults are folded with each pack's language, not a pooled multilingual list. Custom terms remain active with `--stopwords=no`. The Reader Topics card exposes both settings independently. Copy the JSON receipt to record effective stopwords per language, token counts, and requested versus effective document-frequency bounds; compare models only with the same preprocessing policy.

### Parameters (`folio topic-model` / MCP `corpus_topic_model`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Comma-separated text IDs, `all`, or `scope:<name>` |
| `--algorithm` | `lda` | `lda` (Collapsed Gibbs LDA) or `nmf` (TF-IDF Multiplicative-Update NMF) |
| `--topics` | `5` | Number of topics $K$ (`2`–`50`) |
| `--unit` | `auto` | Document granularity: `auto`, `pack`, `passage`, or `chunk` |
| `--feature` | `auto` | Feature unit: `auto`, `lemma`, `word`, `pos`, `morph`, `deprel`, `bigram`, or `trigram` |
| `--chunk_tokens` | `120` | Tokens per slice when `--unit=chunk` (`15`–`5000`) |
| `--min_df` | `2` | Minimum document frequency for vocabulary inclusion |
| `--max_df_ratio` | `0.85` | Maximum fraction of documents in which a term may appear (`0.1`–`1.0`) |
| `--min_length` | `3` | Minimum character length for lexical terms |
| `--stopwords` | `yes` | Filter language-specific default function words (`la`, `grc`, `ar`, `he`, `en`, `de`, `fr`): `yes` or `no` |
| `--extra_stopwords` | *(none)* | Optional comma-separated corpus-specific stopwords to exclude |
| `--pos` | *(none)* | Optional comma-separated UPOS allowlist (e.g. `NOUN,VERB,ADJ`) |
| `--iterations` | `80` | Gibbs sweeps or NMF updates (`10`–`1000`) |
| `--seed` | `42` | Deterministic random seed for exact reproducibility |
| `--top_words` | `10` | Ranked terms per topic (`3`–`50`) |
| `--top_docs` | `5` | Representative passages retained per topic (`1`–`30`) |
| `--date_bin` | `100` | Chronological bin width in years for diachronic topic proportions (`10`–`500`) |
| `--format` | `text` | `text`, `markdown`, `topics_csv`, `docs_csv`, `r`, `python`, or `json` |

### Example workflow

```sh
# 1. Fit a 6-topic Collapsed Gibbs LDA model on nouns and verbs across a Latin collection
folio topic-model vul,aug,thom,anselm --algorithm=lda --topics=6 --unit=chunk --chunk_tokens=150 --pos=NOUN,VERB --seed=42 --format=markdown

# 2. Compare with fast TF-IDF NMF and export topic-word & document-topic CSVs plus a starter R script
folio topic-model vul,aug,thom,anselm --algorithm=nmf --topics=6 --format=topics_csv > topics.csv
folio topic-model vul,aug,thom,anselm --algorithm=nmf --topics=6 --format=docs_csv > topic_documents.csv
folio topic-model vul,aug,thom,anselm --algorithm=nmf --topics=6 --format=r > plot_topics.R
```

In the Reader App, open **Statistics → Topics** to toggle between **LDA** and **NMF**, adjust $K$ (`2`, `3`, `5`, `8`) and segmentation unit (`auto`, `pack`, `passage`, `chunk`), inspect corpus shares, FREX labels, NPMI coherence, and diachronic bins, tap any representative passage to open it in the Reader, or copy the CSV / R script.

---

## 10. Authorship Verification & Craig’s Zeta (`folio authorship`)

Investigate disputed, anonymous, or pseudepigraphic works and distinguish consistent stylistic preferences from single-chapter thematic bursts — matching **R `stylo::oppose`**, **R `stylo::imposters`**, and multi-MFW **Bootstrap Consensus Stylometry**:

- **Craig’s Zeta (`mode=zeta`):** Divides primary and secondary corpora into equal-sized token slices and scores every term by $\zeta = p_A - p_B \in [-1, +1]$ plus smoothed Log-Odds Zeta. Because Zeta counts *how many slices* contain a term rather than raw frequency, it resists single-chapter vocabulary spikes that distort raw keyness.
- **General Impostors (`mode=impostors`):** Runs deterministic random-subspace feature bagging (Koppel & Winter) comparing one disputed text against a candidate author’s works and a distractor pool of impostor texts. Reports a calibrated `0.0`–`1.0` verification score, an explicit **abstention / inconclusive zone** (default `0.35`–`0.65`), competing impostor win rates, and top discriminating style features.
- **Bootstrap Consensus Stylometry (`mode=consensus`):** Sweeps multiple MFW thresholds (for example `50,100,150,200,300`) with bootstrap feature resampling and flags whether the attributed author remains **stable** across vocabulary bands.

### Parameters (`folio authorship` / MCP `corpus_authorship`)

| Parameter | Default | Description |
|---|---|---|
| `mode` *(required)* | — | `zeta`, `impostors`, or `consensus` |
| `target` *(required)* | — | Disputed text ID (`impostors`/`consensus`) or primary corpus IDs/scope (`zeta`) |
| `candidates` *(required)* | — | Secondary corpus IDs (`zeta`), candidate author IDs (`impostors`), or `AuthorA=id1+id2,AuthorB=id3` / comma-separated IDs (`consensus`) |
| `--impostors` | *(all other texts)* | Comma-separated distractor text IDs for `impostors` mode |
| `--metric` | `cosine` | Distance metric (`impostors`/`consensus`): `cosine` (Würzburg Cosine Delta), `burrows` (Classic Delta), or `minmax` (Ruzicka) |
| `--feature` | `auto` | Feature unit: `auto`, `lemma`, `word`, `pos`, `morph`, `deprel`, `bigram`, or `trigram` |
| `--mfw` | `200` | Most-frequent features used in `impostors` mode (`5`–`5000`) |
| `--mfw_bands` | `50,100,150,200,300` | Comma-separated MFW thresholds swept in `consensus` mode |
| `--slice_tokens` | `200` | Equal slice size in tokens for `zeta` mode (automatically adapted with a disclosure note on short texts) |
| `--iterations` | `80` | Random-subspace iterations (`impostors`) or bootstrap draws per MFW band (`consensus`) |
| `--feature_fraction` | `0.5` | Fraction of MFW features sampled per `impostors` iteration (`0.15`–`1.0`) |
| `--low_threshold` | `0.35` | Lower score boundary below which `impostors` returns `likelyDifferentAuthor` |
| `--high_threshold` | `0.65` | Upper score boundary above which `impostors` returns `likelySameAuthor` (scores between `low_threshold` and `high_threshold` abstain as `inconclusive`) |
| `--limit` | `25` | Top preferred and avoided terms returned in `zeta` mode (`1`–`200`) |
| `--seed` | `42` | Deterministic RNG seed |
| `--format` | `text` | `text`, `markdown`, `csv`, or `json` |

### Example workflow

```sh
# 1. Find consistently preferred vs. avoided vocabulary across equal slices (Craig's Zeta)
folio authorship zeta thom aug --slice_tokens=250 --limit=20 --format=markdown

# 2. Test a disputed treatise against a candidate author and an impostor pool (General Impostors)
folio authorship impostors pseudo_work aquinas_1,aquinas_2 --impostors=albert,bonaventure,anselm,scotus --metric=cosine --mfw=200 --iterations=100 --format=markdown

# 3. Check attribution stability across MFW bands (Bootstrap Consensus)
folio authorship consensus pseudo_work "Aquinas=aquinas_1+aquinas_2,Albert=albert,Bonaventure=bonaventure" --mfw_bands=50,100,150,200,300 --iterations=40 --format=csv
```

In the Reader App, open **Statistics → Authorship** to switch between **Craig’s Zeta**, **General Impostors**, and **Bootstrap Consensus**, pick the contrast or candidate work, change the distance metric (`cosineDelta`, `burrowsDelta`, `minmax`), and copy the full Markdown report.

---

## 11. Morphosyntactic & Dependency Grammar Profiling (`folio grammar-profile`)

Measure grammatical complexity, morphological richness, syntactic branching, and verb valency across parsed corpora — comparable to **UDPipe / Stanza** syntax profiling, **R `udpipe`**, and **Sketch Engine Grammar Profiles**:

- **Explicit Coverage Disclosure:** Always reports exact `POS`, `Morph`, `Syntax`, and `Lemma` token coverage. When dependency heads or morphological layers are absent, metrics are explicitly withheld rather than reported as zero.
- **Morphological Complexity:** Computes Universal POS (`UPOS`) rates per 1,000 tokens, UPOS Shannon entropy $H(\text{UPOS})$, morphological feature-bundle entropy $H(\text{Morph})$, per-category distributions (`Case`, `Voice`, `Tense`, `Mood`, `Number`, `Gender`, `Person`, `VerbForm`), lexical density, noun-to-verb ratio, passive voice ratio, and finite verb ratio.
- **Dependency Tree Complexity:** Computes **Mean Dependency Distance (MDD)**, length-normalized **Normalized Dependency Distance (NDD)**, mean and maximum tree depth, **head-initial vs. head-final branching** (diagnosing SOV vs. SVO/VSO word-order shifts), **subordination ratio** (`advcl`/`acl`/`ccomp`/`xcomp`/`csubj` per clause), coordination ratio, and **non-projective (crossing) arc rate** (diagnosing poetic hyperbaton).
- **Verb Valency Frames & Comparative Syntactic Keyness:** Extracts attested argument frames per verb (for example `ccomp + nsubj:pass` or `nsubj + obj + obl`) with clickable primary-source passage examples, and when `--reference` is supplied, contrasts target vs. reference corpora across UPOS, morphological `Key=Value` features, dependency relations, and valency frames via signed Dunning’s $G^2$ and Hardie’s Log Ratio.

### Parameters (`folio grammar-profile` / MCP `corpus_grammar_profile`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Comma-separated text IDs, `all`, or `scope:<name>` |
| `--reference` | *(none)* | Optional reference corpus text ID(s), `all`, or `scope:<name>` for comparative syntactic & morphological keyness |
| `--verb` | *(none)* | Optional verb lemma filter to inspect all attested valency frames of a single verb |
| `--include_punct` | `no` | Include punctuation arcs in MDD/NDD and branching calculations (`no` or `yes`) |
| `--max_frames` | `20` | Maximum verb valency frames to return (`1`–`100`) |
| `--max_contrasts` | `25` | Maximum comparative keyness rows to return (`1`–`200`) |
| `--format` | `text` | `text`, `markdown`, `csv`, `r`, `python`, or `json` |

### Example workflow

```sh
# 1. Profile a scholastic Latin edition against a classical reference corpus
folio grammar-profile thom --reference=cicero --format=markdown

# 2. Inspect all attested valency frames for the verb lemma "dico"
folio grammar-profile thom --verb=dico --format=markdown

# 3. Export CSV plus a starter R ggplot2 script for multi-edition comparison
folio grammar-profile thom,aug,cicero --format=csv > grammar_profile.csv
folio grammar-profile thom,aug,cicero --format=r > plot_grammar.R
```

In the Reader App, open **Statistics → Grammar** to view annotation coverage, UPOS/morphological entropy, MDD/NDD, tree depth, branching, subordination, clickable **Top Verb Valency Frames** (tapping any example opens it directly in the Reader), optional **Contrast syntax with** chips for comparative syntactic keyness, and one-tap **CSV** / **Markdown** copy.




