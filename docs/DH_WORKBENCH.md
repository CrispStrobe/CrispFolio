# Digital Humanities & Corpus Linguistics Workbench

CrispFolio unifies the four core digital-humanities workflows — **TEI corpus analysis & citation counting**, **text reuse & unnamed-citation detection**, **Universal Dependencies morphology/syntax**, and **multi-witness collation, stemmatology & critical publishing** — on top of a single offline-first `FOLIO1` pack engine (`packages/folio_core`) shared identically by the CLI (`folio`), MCP server (`folio mcp`), and Flutter GUI (`app/`).

---

## 1. TEI Corpus Analysis, Textometry & Explicit Citations

*Replaces fragmented workflows across TXM, BaseX, Voyant Tools, AntConc/#LancsBox, and Sketch Engine.*

### Preserved TEI Structural Spans (`DH-01`)
Importing TEI XML (`folio import ... --format=tei`) automatically preserves semantic inline and cross-passage elements — `<cit>`, `<quote>`, `<q>`, `<bibl>`, `<ref>`, `<persName>`, `<placeName>`, `<foreign>`, `<term>`, `<title>`, `<rs>`, `<date>`, and `<said>` — together with key attributes (`type`, `subtype`, `corresp`, `target`, `ref`, `key`, `source`, `who`, `xml:lang`, `xml:id`, `ana`, `when`, `n`, `role`) as backward-compatible `tei` standoff annotations inside the `FOLIO1` pack. Passage footnote/apparatus views (`Pack.annotationsOf`) exclude `tei` spans automatically.

### Structural Query Scoping & CQL Sequences (`DH-02`)
`folio search` (and the app Search page) supports both structural scoping and CQL-style token sequences:

```sh
# Search only inside <quote> or exclude <quote>
folio search aug 'in:quote lemma:deus'
folio search aug '-in:quote lemma:deus'

# Attribute predicates and nested paths
folio search aug 'in:cit[type=biblical] "in principio"'
folio search aug 'in:cit/bibl JHN'

# CQL token sequences with quantifiers ({m,n}, ?, +, *), wildcards ([]), and negation (!=)
folio search aug '[pos="ADP"] [pos="NOUN"]{1,2}'
folio search aug '[lemma="deus"] []{0,2} [pos="VERB"]'
folio search aug 'in:quote [pos="NOUN" & lemma!="deus"]'
```

### Structured Tag, Citation Counting & 2D Cross-Tabulation (`folio aggregate`, `DH-02`, `DH-34`)
Count explicit TEI citations or cross-tabulate two structural axes (e.g. `bibl/@corresp` × `part` or `@who` × `@type`) with Pearson $\chi^2$, Cramér's $V$, and standardized residuals across one or more texts (with text, JSON, CSV, or Markdown output):

```sh
# Inventory of all preserved TEI tags in a text
folio aggregate aug

# Top cited sources inside <cit><bibl corresp="..."> across the whole library
folio aggregate all --tag=cit --group-by=bibl/@corresp --format=markdown

# 2D cross-tabulation with χ², Cramér's V, and residuals (CSV or Markdown)
folio aggregate all --tag=cit --group-by=bibl/@corresp --col-by=part --format=csv

# Prosopography counts exported as CSV
folio aggregate plato --tag=persName --group-by=@ref --format=csv
```

### Textometry, Sortable KWIC, Keyness, Word Sketches, Thesaurus, Trends, N-Grams, Vocab Growth & Stylometry (`DH-03`, `DH-17`, `DH-21`, `DH-24`–`26`, `DH-29`, `DH-31`–`32`)
- **Lexical richness, Vocabulary Growth & Dispersion:** TTR, length-independent MATTR, hapax legomena, Juilland's $D$, Gries's $DP$, and cumulative **Vocabulary Growth Curves** (`folio vocab-growth` / `vocabularyGrowth`: $V(N)$, $V_1(N)$, fitted Heaps's Law $K$/$\beta$, Zipf rank-frequency $\alpha$, CSV export) across works, parts, reusable `CAT-07` named subcorpora (`scope:<name>`), TEI structural subcorpora (`--structure=quote` / `--structure=-quote`), or **`CorpusGraph` node slices (`DH-32`)** (`--graph-node=clause[typ=WayX]` / `--graph-node=-phrase[function=Objc]`).
- **Sortable KWIC Concordance & Dispersion Barcode Plot (`DH-29`):** `folio concordance` (`corpus_kwic_concordance` / `kwicConcordance`) supports full CrispFolio queries (including CQL sequences and `in:<tag>`), `scope:<name>`, TEI/Graph subcorpus slicing, sorting by `L1`–`L3`, `R1`–`R3`, `node`, or `document`, AntConc-style dispersion barcodes (ASCII in CLI, visual tick strip in GUI), and CSV/TSV export.
- **Collocations:** Ranked by **LogDice**, **MI**, **MI3**, **t-score**, or Dunning **log-likelihood ($G^2$)**.
- **Keywords & Specificities (`folio keyness` / `corpus_keyness`):** AntConc/TXM-style subcorpus comparison using signed Dunning Log-Likelihood ($G^2$), Hardie's Log Ratio, %DIFF, and BIC (`scope:<name>`, `--structure`, and `--graph-node` supported).
- **Word Sketches, Sketch Diff, Collocation Networks & Distributional Thesaurus (`folio sketch`, `folio sketch-diff`, `folio thesaurus`):** Groups collocates by Universal Dependencies grammatical relation (`nsubj`, `obj`, `amod`, `obl`, `nsubj_of`, etc.) ranked by LogDice (falling back to immediate positional context when syntax layers are absent), compares two words via `sketchDiff` (`deltaLogDice`), builds 2-hop `#LancsBox` GraphColl-style collocation networks (`--network=yes|dot|graphml`), and computes Sketch Engine–style **Distributional Thesaurus** similarity (`distributionalThesaurus`) over shared dependency or collocate profiles.
- **Word Trends, N-Grams/Skip-Grams, Burrows's Delta Stylometry & Correspondence Analysis (`folio trends`, `folio ngrams`, `folio stylometry`, `--ca=yes`):** Voyant-style multi-series relative-frequency trajectories (`wordTrends`), AntConc/#LancsBox contiguous $n$-grams and $k$-skip lexical bundles with range & PMI (`corpusNgrams`), Würzburg Cosine / Classic / Quadratic **Burrows's Delta** authorship attribution with Neighbor-Joining Newick dendrogram (`burrowsDelta`), and pure-Dart Jacobi SVD Correspondence Analysis.

```sh
folio concordance scope:patristics 'in:quote lemma:deus' --sort=left1 --format=csv
folio vocab-growth scope:patristics --graph-node='clause[typ=narrative]' --steps=20
folio sketch scope:patristics deus --limit=15 --network=graphml
folio sketch-diff sblgnt λόγος σοφία
folio thesaurus scope:patristics mundus --limit=15
folio keyness aug --reference=scope:chronicles --sort=ll
folio trends aug deus,gratia,fides --segments=10
folio ngrams scope:patristics --n=3 --skip=1 --min-freq=3 --format=csv
folio stylometry scope:patristics --target=aug --metric=cosine --mfw=100
folio textometry scope:patristics --structure=quote --query='lemma:deus' --metric=logdice --ca=yes
```

In the Flutter GUI, **Statistics** (`StatisticsPage`) displays TTR/MATTR/hapax summaries, TEI structural tag filtering, grouped citation/tag aggregation (`aggregateStructure`), and 2D **Cross-tabulation ($\chi^2$ / Cramér's $V$)** with residual highlights & CSV export (`crossTabulateStructure`), a 2D **Correspondence Analysis** scatter plot across text parts, a Voyant-style multi-series **Word trends** line chart, a **Keywords ($G^2$)** subcorpus comparison panel (supporting reference editions and saved `CAT-07` `Scope:` subcorpora), an **N-grams & bundles** explorer (2–5-grams, 1-skip, CSV copy), a **Stylometry (Delta)** comparison panel (Cosine/Classic/Quadratic Delta + Copy Newick), a Voyant Cirrus–style clickable **Word cloud**, a **Vocabulary growth** ($V(N)$ / $V_1(N)$ Heaps/Zipf) chart with CSV export, and—on search hits—an AntConc-style visual **Dispersion plot** + sortable **KWIC concordance** (`L2`/`L1`/`Node`/`R1`/`R2`/`Ref` + Copy CSV) alongside Juilland's $D$ / Gries's $DP$ dispersion bars, a toggleable 5-metric collocation view, and toolbar shortcuts to **Word Sketch** (`WordSketchPage` — including side-by-side **Sketch Diff**, tap-to-pivot **Distributional Thesaurus**, and a radial **Collocation Network** canvas with GraphML/DOT copy) and **Text reuse** (`ReusePage`).

---

## 2. Text Reuse, Parallels, Unnamed Citations & Intertextual Citation Graph

*Unifies Passim, TRACER, text-matcher, Tesserae, Gephi citation graphs, and embedding paraphrase workflows offline.*

- **Winnowing Shingle Index + Local Alignment (`DH-04`, `DH-36`):** `ReuseIndex` indexes token or spelling-normalized (`spellingKey`) $n$-gram fingerprints across installed packs, aligns candidate windows with OCR-tolerant **Smith-Waterman** local sequence alignment (`smithWatermanTokens`), and provides word-by-word Needleman–Wunsch diff inspection (`alignReuseMatch` / `--align=yes`) distinguishing exact, spelling-normalized, substitution, insertion, and deletion tokens.
- **Configurable Hybrid Pipeline, Embedding Paraphrase Fusion & Batch Fontium Promotion (`DH-05`, `DH-18`, `DH-36`):** `ReuseRecipe` combines verbatim/fuzzy local alignment with Tesserae-style rare-word/lemma proximity (`ParallelFinder`), cosine-similarity paraphrase matching (`semanticParaphraseMatches`, `tier: 'paraphrase'`), RFC-4180 CSV export (`exportReuseCsv`), connected transmission clustering (`clusterReuses`), and deduplicated batch promotion into target *apparatus fontium* (`promoteReuseMatchesToFontium` / `--promote=yes`).
- **Intertextual Citation & Reuse Network (`DH-27`):** `folio citation-graph` (`corpus_citation_graph` / `buildCitationGraph`) unites explicit TEI `<cit>`/`<bibl>`/`<ref>` tags, persisted `fontes`/`testimonium` apparatus entries, and optional text-reuse edges into a directed weighted network with top-cited hub rankings and Gephi **GraphML**, **DOT**, and **CSV** exports.

```sh
# All-pairs reuse clustering with word-by-word diff alignment & batch fontium promotion
folio reuse vul,aug,thom --mode=hybrid --feature=spelling --cluster=yes --align=yes --promote=yes

# Scan one work against all installed editions
folio reuse thom --against=all --mode=verbatim --min-tokens=4

# Export combined TEI citations + reuse network for Gephi
folio citation-graph scope:patristics --include-reuse=yes --format=graphml > citations.graphml
```

In the Flutter GUI, **Text reuse** (`ReusePage`, opened from `StatisticsPage` or `PhrasesPage`) lets you select multiple installed texts (or tap a saved `CAT-07` `Scope:` chip), choose `hybrid`/`verbatim`/`allusion` and `auto`/`spelling`/`lemma`/`surface`, copy the reproducible JSON recipe, **Copy CSV**, or **Copy Citation GraphML**, batch-promote all detected parallels with **Record all fontium**, toggle **Align diff** on any match card for a color-coded word-by-word comparison strip, switch between tier-badged **Matches** and Passim-style **Clusters**, jump straight into `ReaderPage`, or click **Record fontium** on individual matches.

---

## 3. Universal Dependencies, CoNLL-U, Treebank Editing, Evaluation & External NLP Bridges

*Interoperates cleanly with UDPipe, Stanza, spaCy, CLTK, and TreeTagger alongside CrispFolio's built-in `CrispNLP` and pure-Dart spaCy pipelines.*

- **Lossless CoNLL-U Round-Trip (`DH-06`):** Maps `FORM`, `LEMMA`, `UPOS`, `XPOS`, `FEATS`, `HEAD` (canonical 0-based absolute token index, empty for root), `DEPREL` (`relation`), `SpaceAfter=No`, and `NER`/`Entity` cleanly to and from `Pack` layers.
- **Linguistically Annotated TEI (`tei-ling`):** Exports `<w xml:id="..." lemma="..." pos="..." msd="..." ana="#deprel" corresp="#head">`.
- **External Stdio NLP Bridge (`DH-07`, `DH-16`):** `folio tag-external` (backed by `runExternalConlluNlp`, with presets for `udpipe`, `stanza`, `spacy`, `cltk`, and `treetagger`, or a custom `--cmd="..."`) pipes a pack's tokens as CoNLL-U to an external CLI tool, merges returned UD layers back onto the pack with `nlp-provenance` metadata, and saves the updated pack. *(Planned offline `CrispNLP` GGUF expansion covers Syriac, Coptic, Sanskrit, Gothic, Old Norse, Early New High German, and Middle French; Old Church Slavonic is deferred for now.)*
- **Offline UD Treebank Evaluation Harness (`DH-33` / `DH-07`):** `folio eval-ud` (`evaluate_ud_annotations` / `evaluateUdPacks` / `evaluateConllu`) scores predicted UD packs or raw CoNLL-U output against held-out gold treebanks on CoNLL-2018 metrics (**UPOS**, **XPOS**, **UFeats**, **Lemma**, **AllTags**, **UAS**, **LAS**, per-DEPREL precision/recall/F1, UPOS confusion pairs, and token mismatches) in text, JSON, or Markdown.
- **Interactive UD Treebank Correction (`DH-23` / `DH-07`):** `folio correct-token` (`correct_ud_token` MCP tool) and the **Edit UD treebank** dialog inside the reader study pane (`WordDetails`) let scholars correct `lemma`, `UPOS`, `FEATS`, `HEAD`, `DEPREL`, and `NER` per token and persist provenance-tagged updates straight back into the `FOLIO1` pack for immediate CoNLL-U / `tei-ling` export.

```sh
folio import treebank.conllu --id=my.tb --title="My Treebank" --language=la --licence=CC0-1.0 --attribution="Editor"
folio tag-external my.tb --backend=udpipe --model=latin-perseus.udpipe
folio eval-ud --predicted=my.tb --gold=gold.tb --format=markdown
folio correct-token my.tb --token=1 --lemma=optimus --pos=ADJ --relation=amod
folio export my.tb --format=conllu --out=out.conllu
folio export my.tb --format=tei-ling --out=out.xml
```

---

## 4. Multi-Witness Collation, Stemmatology & Critical Publishing

*Covers CollateX, Stemmaweb, SplitsTree/PAUP*, Classical Text Editor (CTE), and TEI Publisher workflows.*

### Multi-Witness Variant-Graph Collation & GraphML Round-Trip (`DH-08`, `DH-15`, `DH-22`, `DH-28`)
`folio collate-multi` aligns 2 or more installed witnesses simultaneously into a variant graph with historical spelling normalization, editorial variant categorization (`orthographic`, `omission`, `addition`, `transposition`, `substantive`, `grammatical`, `lexical`, `nonsense`), transposition detection, and lossless CollateX/Stemmaweb GraphML import (`parseCollateGraphMl`, also accepted directly via `folio stemma --graphml=...`):

```sh
folio collate-multi wit.a,wit.b,wit.c,wit.d --format=tei
folio collate-multi wit.a,wit.b,wit.c --format=graphml    # Stemmaweb-compatible GraphML
folio collate-multi wit.a,wit.b,wit.c --format=dot        # Graphviz DOT
folio collate-multi wit.a,wit.b,wit.c --format=csv        # Alignment table CSV
```

In the Flutter GUI, **Collate** (`CollationPage`) includes a **Multi-witness** mode where you can select additional installed witnesses, **Import GraphML** directly from CollateX/Stemmaweb, step through passages, filter by `VariantCategory` or variants-only, interactively reclassify any variation place's `VariantCategory`, toggle **Run stemma** (live Neighbor-Joining Newick + Fitch parsimony + Split Decomposition contamination check excluding orthographic variants), and copy TEI parallel-segmentation XML, GraphML, CSV, Newick, or NEXUS directly.

### Phylogenetic Stemmatology, Bootstrap Support & Contamination Analysis (`DH-09`, `DH-19`, `DH-28`, `DH-35`)
Complements CrispFolio's existing **CBGM** genealogy (`folio family`) with undirected phylogenetic methods that work even without manual editorial priority judgements and explicitly expose **manuscript contamination**:

- **Character Matrix, NEXUS & Agreement Matrix CSV:** Excludes orthographic-only sites by default; exports `TAXA`, `CHARACTERS`, and `DISTANCES` NEXUS blocks readable by SplitsTree, PAUP*, and RAxML, plus pairwise witness agreement percentage CSV (`--export=agreement-csv` / `witnessAgreementCsv`).
- **Trees, Parsimony & Felsenstein Bootstrap (`DH-35`):** Saitou–Nei **Neighbor-Joining**, **UPGMA**, **Newick** round-trip, exact **Fitch (1971) maximum parsimony**, and deterministic **Felsenstein non-parametric bootstrap** (`--bootstrap=100` / `bootstrapSupport`) scoring clade robustness (%) and emitting bootstrap-annotated Newick trees.
- **Split Decomposition:** Bandelt–Dress split network computation reporting incompatible split pairs and reticulation ratio (`--export=splits-nexus` for SplitsTree).

```sh
folio stemma my.apparatus --method=splits --bootstrap=100
folio stemma wit.a,wit.b,wit.c,wit.d --export=nexus
folio stemma wit.a,wit.b,wit.c,wit.d --export=agreement-csv
folio stemma --graphml="$(cat external_collation.graphml)" --method=nj --bootstrap=100
```

In the Flutter GUI, **Family of the witnesses** (`FamilyPage`) includes a **Phylogeny & splits** toggle rendering a visual Neighbor-Joining phylogram canvas alongside bootstrap-annotated Newick, mean & top clade bootstrap support (%), Fitch parsimony score, contamination check, weighted non-trivial splits, **Copy Newick** / **Copy NEXUS** / **Copy SplitsTree** / **Copy Agreement CSV** buttons, and a one-click **Publish edition** shortcut into `ExportPage`.

### Multi-Layer Critical Editions, Interactive Apparatus Editing & Publishing (`DH-10`–`DH-12`, `DH-30`)
`CriticalEdition` unites four synchronized apparatus streams — *apparatus criticus*, *apparatus fontium* (from `<cit>`/`<bibl>` and confirmed reuse matches), *apparatus testimoniorum*, and commentary — which can be authored directly via `folio annotate-apparatus` (`edit_critical_apparatus` MCP tool) or the **Add apparatus entry** dialog inside the reader study pane (`WordDetails`), and exported to:

- **Typst (`--format=typst`):** Print-ready source with line numbering, RTL support, Conspectus Siglorum, and tagged footnote streams.
- **LaTeX `reledmac` (`--format=reledmac`):** Compilable XeLaTeX/LuaLaTeX source using `\Afootnote`–`\Dfootnote` (`series={A,B,C,D}`).
- **Standalone Interactive Web Edition (`--format=web-edition`):** Zero-dependency HTML5/CSS/JS scholarly reader with toggleable apparatus streams, diplomatic/normalized toggle, optional side-by-side translation, live filtering, canonical `#ref` deep links, and embedded stemmatology panel.

```sh
folio annotate-apparatus my.edition --stream=criticus --passage=1.1 --token=2 --body="fecit" --witnesses="B C"
folio publish my.edition --format=web-edition > edition.html
folio publish my.edition --translation=my.trans --format=web-edition > bilingual_edition.html
folio export my.edition --format=typst --out=edition.typ
folio export my.edition --format=reledmac --out=edition.tex
```

---

## MCP Tool Mapping

Every CLI command is exposed identically over `folio mcp`:

| CLI Command | MCP Tool Name |
|---|---|
| `folio aggregate` | `aggregate_tei_structure` |
| `folio concordance` | `corpus_kwic_concordance` |
| `folio vocab-growth` | `corpus_vocab_growth` |
| `folio sketch` | `word_sketch` |
| `folio sketch-diff` | `word_sketch_diff` |
| `folio thesaurus` | `word_thesaurus` |
| `folio keyness` | `corpus_keyness` |
| `folio trends` | `word_trends` |
| `folio ngrams` | `corpus_ngrams` |
| `folio stylometry` | `corpus_stylometry` |
| `folio textometry` | `corpus_textometry` |
| `folio reuse` | `corpus_text_reuse` |
| `folio citation-graph` | `corpus_citation_graph` |
| `folio eval-ud` | `evaluate_ud_annotations` |
| `folio correct-token` | `correct_ud_token` |
| `folio annotate-apparatus` | `edit_critical_apparatus` |
| `folio collate-multi` | `collate_multiple_witnesses` |
| `folio stemma` | `witness_stemma` |
| `folio publish` | `publish_critical_edition` |
