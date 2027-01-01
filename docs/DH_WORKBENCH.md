# Digital Humanities & Corpus Linguistics Workbench

CrispFolio unifies the four core digital-humanities workflows — **TEI corpus analysis & citation counting**, **text reuse & unnamed-citation detection**, **Universal Dependencies morphology/syntax**, and **multi-witness collation, stemmatology & critical publishing** — on top of a single offline-first `FOLIO1` pack engine (`packages/folio_core`) shared identically by the CLI (`folio`), MCP server (`folio mcp`), and Flutter GUI (`app/`).

---

## 1. TEI Corpus Analysis, Textometry & Explicit Citations

*Replaces fragmented workflows across TXM, BaseX, Voyant Tools, AntConc/#LancsBox, and Sketch Engine.*

### Preserved TEI Structural Spans (`DH-01`)
Importing TEI XML (`folio import ... --format=tei`) automatically preserves semantic inline and cross-passage elements — `<cit>`, `<quote>`, `<q>`, `<bibl>`, `<ref>`, `<persName>`, `<placeName>`, `<foreign>`, `<term>`, `<title>`, `<rs>`, `<date>`, and `<said>` — together with key attributes (`type`, `subtype`, `corresp`, `target`, `ref`, `key`, `source`, `who`, `xml:lang`, `xml:id`, `ana`, `when`, `n`, `role`) as backward-compatible `tei` standoff annotations inside the `FOLIO1` pack. Passage footnote/apparatus views (`Pack.annotationsOf`) exclude `tei` spans automatically.

### Structural Query Scoping & Full CQP Query Extensions (`DH-02`, `DH-38`)
`folio search` and `folio concordance` (and the app Search page) support structural scoping and full CWB/CQP-style token queries backed by a memoized NFA engine (lifted repeat caps up to `{0,128}`):

```sh
# Search only inside <quote> or exclude <quote>
folio search aug 'in:quote lemma:deus'
folio search aug '-in:quote lemma:deus'

# Attribute predicates and nested paths
folio search aug 'in:cit[type=biblical] "in principio"'
folio search aug 'in:cit/bibl JHN'

# CQL/CQP sequences: regex literals (/pat/), grouped alternation, quantifiers, wildcards, negation
folio search aug '[lemma="/^(rex|populus)$/"]'
folio search aug '([pos="ADJ"] | [pos="DET"])+ [pos="NOUN"]'
folio search aug 'in:quote [pos="NOUN" & lemma!="deus"]'

# Token labels, morphological agreement (::), CorpusGraph dep(head,dep,rel), and within boundaries
folio search aug 'a:[pos="ADJ"] b:[pos="NOUN"] within s :: a.Case == b.Case & a.Number == b.Number'
folio search aug 'v:[pos="VERB"] []* n:[pos="NOUN"] within clause :: dep(v, n, "obj")'
```

### Structured Tag, Citation Counting & 2D Cross-Tabulation (`folio aggregate`, `DH-02`, `DH-46`)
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

### Textometry, Sortable KWIC, Dispersion Keyness, DFM, Word Sketches, Thesaurus, Trends, N-Grams, Vocab Growth & Stylometry (`DH-03`, `DH-17`, `DH-21`, `DH-24`–`26`, `DH-29`, `DH-31`–`32`, `DH-35`–`36`, `DH-39`, `DH-41`)
- **Lexical richness, Vocabulary Growth & Dispersion:** TTR, length-independent MATTR, hapax legomena, Juilland's $D$, Gries's $DP$, and cumulative **Vocabulary Growth Curves** (`folio vocab-growth` / `vocabularyGrowth`: $V(N)$, $V_1(N)$, fitted Heaps's Law $K$/$\beta$, Zipf rank-frequency $\alpha$, CSV export) across works, parts, reusable `CAT-07` named subcorpora (`scope:<name>`), TEI structural subcorpora (`--structure=quote` / `--structure=-quote`), or **`CorpusGraph` node slices (`DH-32`)** (`--graph-node=clause[typ=WayX]` / `--graph-node=-phrase[function=Objc]`).
- **Sortable KWIC Concordance, GDEX, Thinning, Breakdown & Coding (`DH-29`, `DH-41`):** `folio concordance` (`corpus_kwic_concordance` / `kwicConcordance`) supports full CrispFolio CQP queries, `scope:<name>`, TEI/Graph subcorpus slicing, sorting by `L1`–`L3`, `R1`–`R3`, `node`, `document`, or **GDEX** (`--sort=gdex`), **deterministic random thinning** (`--sample=N --seed=42`), **contextual `L3..R3` attribute breakdowns** (`--breakdown=R1.pos|L1.lemma|node.morph`), AntConc-style dispersion barcodes, scholarly concordance coding (`ConcordanceCode` JSONL & stand-off `kwic_code` annotations), and CSV/TSV export.
- **Collocations:** Ranked by **LogDice**, **MI**, **MI3**, **t-score**, or Dunning **log-likelihood ($G^2$)**.
- **Dispersion-Aware Keywords & Statistical Hypothesis Tests (`DH-36`, `folio keyness` / `corpus_keyness`):** Compares subcorpora across `--unit=auto|lemma|word|pos|morph|deprel|bigram|trigram`, pairing corpus-level significance ($G^2$, BIC) and effect size (Hardie's Log Ratio, %DIFF) with document/segment **Range %**, **Gries's $DP$**, and **Welch's $t$-test** (`--sort=ll|logratio|pctdiff|welcht`). `folio_core` also provides pure-Dart `welchTTest`, `contingency2x2` ($\chi^2$, Cramér's $V$, odds ratio, and two-sided Fisher's exact test), and `mannKendallTrend` ($\tau$, $p$-value, Spearman $\rho$, reported directly on `folio trends`).
- **Document-Feature Matrix & R / Python Handoff (`DH-35`, `folio matrix` / `corpus_dfm`):** Builds sparse `docs × features` matrices (`auto`, `lemma`, `word`, `pos`, `morph`, `deprel`, `bigram`, `trigram`, or custom semicolon-separated CQL `--queries=...`) with `raw`, `per10k`, or `tfidf` weighting, paired with `docvars` metadata, exporting dense RFC-4180 **CSV**, sparse **Matrix Market (`.mtx`)**, **tidy TSV**, **docvars CSV**, or ready-to-run **R (`quanteda`)** and **Python (`pandas` / `scikit-learn`)** starter scripts.
- **Declarative Word Sketches, GDEX, Diachronic Sketches, Sketch Diff, Collocation Networks & Distributional Thesaurus (`DH-39`, `folio sketch`, `folio sketch-diff`, `folio thesaurus`):** Powered by a declarative `SketchGrammar` DSL (`defaultUdSketchGrammar` / `parseSketchGrammar`) featuring active/passive voice splitting (`nsubj` vs. `nsubj_pass`), 2-hop prepositional/case constructions (`obl_with:<prep>`, `nmod_with:<prep>`), symmetric coordination (`conj_and`), `--pos` / `--structure` / `--graph_node` scoping, **GDEX (Good Dictionary Examples)** sentence scoring (`--gdex=yes`, `scoreGdexSentence`, `rankGdexExamples`), and **Diachronic Word Sketches** (`--over_time=yes`, `diachronicWordSketch`) tracking rising/falling grammatical collocates across eras or sequential slices; plus `sketchDiff` (`deltaLogDice`), 2-hop `#LancsBox` GraphColl collocation networks (`--network=yes|dot|graphml`), and Sketch Engine–style **Distributional Thesaurus** (`distributionalThesaurus`).
- **Word Trends, N-Grams/Skip-Grams, Burrows's Delta Stylometry & Correspondence Analysis (`folio trends`, `folio ngrams`, `folio stylometry`, `--ca=yes`):** Voyant-style multi-series relative-frequency trajectories (`wordTrends`) with Mann–Kendall $\tau$ / Spearman $\rho$, AntConc/#LancsBox contiguous $n$-grams and $k$-skip lexical bundles with range & PMI (`corpusNgrams`), Würzburg Cosine / Classic / Quadratic **Burrows's Delta** authorship attribution with Neighbor-Joining Newick dendrogram (`burrowsDelta`), and pure-Dart Jacobi SVD Correspondence Analysis.

```sh
folio concordance scope:patristics 'a:[pos="ADJ"] b:[pos="NOUN"] within s :: a.Case == b.Case' --sort=gdex --sample=50 --seed=42 --breakdown=R1.pos
folio vocab-growth scope:patristics --graph-node='clause[typ=narrative]' --steps=20
folio matrix scope:patristics --unit=morph --weighting=tfidf --format=mtx > dfm.mtx
folio matrix scope:patristics --queries='[pos="VERB" & morph="*Pass*"];in:quote lemma:deus' --format=csv
folio matrix scope:patristics --format=r > analysis.R
folio sketch scope:patristics rego --pos=VERB --gdex=yes --over_time=yes --network=graphml
folio sketch-diff sblgnt λόγος σοφία
folio thesaurus scope:patristics mundus --limit=15
folio keyness aug --reference=scope:chronicles --unit=morph --sort=welcht
folio trends aug deus,gratia,fides --segments=10
folio ngrams scope:patristics --n=3 --skip=1 --min-freq=3 --format=csv
folio stylometry scope:patristics --target=aug --metric=cosine --mfw=100
folio textometry scope:patristics --structure=quote --query='lemma:deus' --metric=logdice --ca=yes
```

In the Flutter GUI, **Statistics** (`StatisticsPage`) displays TTR/MATTR/hapax summaries, TEI structural tag filtering, grouped citation/tag aggregation (`aggregateStructure`), and 2D **Cross-tabulation ($\chi^2$ / Cramér's $V$)** with residual highlights & CSV export (`crossTabulateStructure`), a 2D **Correspondence Analysis** scatter plot across text parts, a Voyant-style multi-series **Word trends** line chart, a dispersion-aware **Keywords ($G^2$ / Log Ratio / Welch $t$)** panel with unit/sort chips and an interactive **Volcano plot**, a **Document-Feature Matrix & R / Python Export** card (CSV / `.mtx` / Tidy TSV / Docvars / R `quanteda` / Python `pandas`), an **N-grams & bundles** explorer (2–5-grams, 1-skip, CSV copy), a **Stylometry (Delta)** comparison panel (Cosine/Classic/Quadratic Delta + Copy Newick), a Voyant Cirrus–style clickable **Word cloud**, a **Vocabulary growth** ($V(N)$ / $V_1(N)$ Heaps/Zipf) chart with CSV export, and—on search hits—an AntConc-style visual **Dispersion plot** + sortable **KWIC concordance** (`L2`/`L1`/`Node`/`R1`/`R2`/`GDEX`/`Ref`, deterministic **Sample** thinning, **L1/R1 POS & Lemma breakdowns**, inline scholarly **+ code** tagging with **Copy Codes JSONL**, and **Copy KWIC CSV**) alongside Juilland's $D$ / Gries's $DP$ dispersion bars, a toggleable 5-metric collocation view, and toolbar shortcuts to **Workbench Console** (`ConsolePage`), **Word Sketch** (`WordSketchPage` with POS filter chips, **GDEX** toggle, and **Over time** diachronic shifts), and **Text reuse** (`ReusePage`).

---

## 2. Text Reuse, Unattributed Citations, Cross-Lingual Paraphrases & Citation Graph

*Unifies Passim, Text-PAIR, TRACER, Tesserae, Gephi citation graphs, and cross-lingual embedding paraphrase workflows offline (`DH-04`–`05`, `DH-18`, `DH-27`, `DH-33`–`34`, `DH-42`, `DH-48`).*

- **Character $k$-Gram & Token Winnowing + Diagonal-Banded Gotoh Affine-Gap Alignment (`DH-04`, `DH-33`, `DH-48`):** `ReuseIndex` indexes either token/lemma/spelling shingles or OCR- & clitic-resilient **character $k$-grams** (`--feature=char`, default $k=5$), aligns candidate windows up to 4,000 tokens via diagonal-banded Gotoh affine-gap Smith–Waterman (`smithWatermanTokens`) with corpus-IDF token weighting, passage distinctiveness (`significance`), and explicit token-level diff operations (`match`, `fuzzy`, `substitute`, `deleteSource`, `insertTarget`), and provides word-by-word Needleman–Wunsch diff inspection (`alignReuseMatch` / `--align=yes`) plus deduplicated batch *apparatus fontium* promotion (`promoteReuseMatchesToFontium` / `--promote=yes`).
- **Overlap-Density Community Clustering, Chronological Consensus MSA & Common-Source Disambiguation (`DH-42`):** `clusterReuses` defaults to **overlap-density community clustering** (`--cluster-mode=density`, preventing union-find single-linkage chaining across weak bridge passages; `--cluster-mode=single` preserves single linkage), disambiguates likely cluster origins (`disambiguateClusterOrigin`: canonical `anchor` > `chronological` earliest witness via `--witness-years=id=year,...` > `hub`), and renders Passim-style chronological **multi-sequence consensus alignments** (`alignReuseCluster` / `--consensus=yes`, with majority consensus, per-column conservation %, and Markdown/JSON export).
- **Explicit-Citation Masking, Common-Source Tagging, Reuse Triage & Opt-In AI Guard (`DH-33`, `DH-42`):** `--unattributed=yes` filters out matches already marked inside TEI `<quote>`/`<cit>`/`<q>` spans or persisted `fontes` apparatus entries; `--common-source=vulgata,sblgnt` tags secondary A↔B reuse explained by a shared canonical anchor; `ReuseTriageRecord` / `addReuseTriageAnnotation` persist scholarly verdicts (`confirmed`, `paraphrase`, `sharedSource`, `allusion`, `falsePositive`); optional AI candidate verification (`verifyReuseCandidatesWithAi`) requires explicit user opt-in (`allowAi: true`), enforces `forbidsAiDocumentation` fail-closed on both source and target packs, and stamps every verdict with `ai-generated / unreviewed` provenance.
- **Cross-Lingual & Paraphrase Semantic Reuse (`DH-18`, `DH-34`):** `--mode=paraphrase` or `--mode=all` loads mean-centered `MeaningIndex` piece vectors (`semanticParaphrasePieceMatches`) across installed texts in any language, fusing lexical/OCR matches, Tesserae-style rare-word allusions (`ParallelFinder`), and cross-lingual semantic parallels into one ranked & clustered output (`clusterReuses`, `exportReuseCsv`).
- **Intertextual Citation & Reuse Network (`DH-27`):** `folio citation-graph` (`corpus_citation_graph` / `buildCitationGraph`) unites explicit TEI `<cit>`/`<bibl>`/`<ref>` tags, persisted `fontes`/`testimonium` apparatus entries, and optional text-reuse edges into a directed weighted network with top-cited hub rankings and Gephi **GraphML**, **DOT**, and **CSV** exports.

```sh
# Unattributed OCR-tolerant reuse + density clustering + chronological Consensus MSA
folio reuse vul,aug,thom --mode=hybrid --feature=char --unattributed=yes --common-source=vul \
  --cluster=yes --cluster_mode=density --consensus=yes --witness_years=vul=382,aug=400,thom=1270

# Cross-lingual semantic paraphrase + lexical fusion across prepared MeaningIndex packs
folio reuse grc.aristotle,ar.averroes,la.averroes --mode=all --min-cosine=0.72 --cluster=yes

# Export combined TEI citations + reuse network for Gephi
folio citation-graph scope:patristics --include-reuse=yes --format=graphml > citations.graphml
```

In the Flutter GUI, **Text reuse** (`ReusePage`, opened from `StatisticsPage` or `PhrasesPage`) supports **All languages** (cross-lingual selection), **Unattributed only** masking, **Common-source anchor** chips, `hybrid`/`verbatim`/`allusion`/`paraphrase`/`all` modes, `auto`/`char`/`spelling`/`lemma`/`surface` features, inline & toggleable word-by-word **Align diff** strips, **Record fontium**, batch **Record all fontium**, and **False positive** triage actions, **Density clusters** vs. **Single-link clusters** toggling, expandable **Consensus MSA** multi-witness tables with **Copy MSA Markdown**, **Open in Workbench Console**, **Copy CLI command**, **Copy CSV**, and **Copy Citation GraphML**.

---

## 2b. Unified Workbench Scripting DSL, Live R/Python Bridge & Zenodo Methods Appendix (`DH-37`, `DH-43`)

*Brings SPSS Syntax Window / RStudio Console / CQP shell reproducibility, live Desktop R/Python data access, and one-click Zenodo deposit bundles offline across CLI, Desktop, Mobile, and Web/Wasm.*

- **Pure-Dart Pipeline Language (`parseFolioScript` / `FolioScriptSession`):** Supports `#` comments, `;` / newline statements, `\` continuations, `$var = ...` bindings with `$var` interpolation, every registered CrispFolio command (`search`, `concordance`, `keyness`, `matrix`, `sketch`, `reuse`, `stemma`, `graph-search`, `methods-appendix`, etc.), built-ins (`texts`, `vars`, `clear`, `help [cmd]`), and composable pipes (`| filter <field><op><val>`, `| sort <field> [asc|desc]`, `| take <n>`, `| count [by=<field>]`, `| select <cols>`, `| csv`, `| tsv`, `| json`).
- **Local-Only Desktop R / Python Live Data Bridge (`DH-43`):** `folio serve-data [--port=8787] [--token=<secret>]` starts a loopback-only (`127.0.0.1`) HTTP bridge with constant-time bearer-token authentication and cross-origin `Origin` header rejection, serving `/health`, `/texts`, `/dfm`, `/tokens`, `/client/r`, `/client/python`, and `POST /run`. Generate thin, zero-extra-dependency R (`folio_bridge.R` with `quanteda::as.dfm` helper) and Python (`folio_bridge.py` with `pandas.DataFrame` helper) client modules offline via `folio bridge-client --lang=r|python` (MCP `data_bridge_client`).
- **Zenodo-Ready Reproducible Methods Appendix (`DH-43`):** `folio methods-appendix` (MCP `export_methods_appendix`, `buildMethodsAppendix` + pure-Dart FIPS 180-4 SHA-256) and the **Zenodo Methods Appendix** button in `ConsolePage` assemble a complete reproducibility bundle (`METHODS_APPENDIX.md`, `CITATION.cff`, `manifest.json`, `analysis.folio`, `recipes.json`, `tables/*.csv`, `figures/*.svg`) with pack SHA-256 checksums, SPDX licences, attributions, and provisional-OCR sensitivity notices.

```sh
folio run --expr '
  $pool = "vul,aug,thom"
  $r = reuse $pool mode=hybrid feature=char unattributed=yes common_source=vul
  $r | filter aligned_tokens>=5 | count by=tier
  $r | select tier,score,significance,common_source | csv
'
folio shell
folio serve-data --port=8787
folio bridge-client --lang=python > folio_bridge.py
folio methods-appendix all --title="Patristic Reception Study" --include_dfm=yes --format=markdown
```

---

## 3. Universal Dependencies, CoNLL-U, Treebank Editing, Evaluation & External NLP Bridges

*Interoperates cleanly with COMBO, UDPipe, Stanza, spaCy, CLTK, and TreeTagger alongside CrispFolio's built-in `CrispNLP` and pure-Dart spaCy pipelines.*

- **Lossless CoNLL-U Round-Trip (`DH-06`):** Maps `FORM`, `LEMMA`, `UPOS`, `XPOS`, `FEATS`, `HEAD` (canonical 0-based absolute token index, empty for root), `DEPREL` (`relation`), `SpaceAfter=No`, and `NER`/`Entity` cleanly to and from `Pack` layers.
- **Linguistically Annotated TEI (`tei-ling`):** Exports `<w xml:id="..." lemma="..." pos="..." msd="..." ana="#deprel" corresp="#head">`.
- **Non-Destructive Stand-Off NLP Overlays & Tagger Agreement (`DH-07`, `DH-16`, `DH-41`):** `folio tag-external` (presets: `combo`, `udpipe`, `stanza`, `spacy`, `cltk`, `treetagger`, or custom `--cmd="..."`) pipes a pack as CoNLL-U to an external CLI pipeline and either merges UD layers back onto the pack or, with **`--as-overlay`** (`--overlay-id=<id> --licence=<spdx>`), emits a stand-off `.folio-layer` `GraphOverlay` (`buildNlpGraphOverlay`) without modifying base pack bytes, preserving independent overlay licensing and reporting inter-tagger **UPOS / lemma / morph / UAS / LAS** agreement (`compareNlpAnnotations` / `compareNlpGraphOverlay`). *(Planned offline `CrispNLP` GGUF expansion covers Syriac, Coptic, Sanskrit, Gothic, Old Norse, Early New High German, and Middle French; Old Church Slavonic is deferred for now.)*
- **Offline UD Treebank Evaluation Harness (`DH-45` / `DH-07`):** `folio eval-ud` (`evaluate_ud_annotations` / `evaluateUdPacks` / `evaluateConllu`) scores predicted UD packs or raw CoNLL-U output against held-out gold treebanks on CoNLL-2018 metrics (**UPOS**, **XPOS**, **UFeats**, **Lemma**, **AllTags**, **UAS**, **LAS**, per-DEPREL precision/recall/F1, UPOS confusion pairs, and token mismatches) in text, JSON, or Markdown.
- **Interactive UD Treebank Correction (`DH-23` / `DH-07`):** `folio correct-token` (`correct_ud_token` MCP tool) and the **Edit UD treebank** dialog inside the reader study pane (`WordDetails`) let scholars correct `lemma`, `UPOS`, `FEATS`, `HEAD`, `DEPREL`, and `NER` per token and persist provenance-tagged updates straight back into the `FOLIO1` pack for immediate CoNLL-U / `tei-ling` export.

```sh
folio import treebank.conllu --id=my.tb --title="My Treebank" --language=la --licence=CC0-1.0 --attribution="Editor"
folio tag-external my.tb --backend=combo --as-overlay --overlay-id=combo-ud --licence=CC-BY-4.0
folio overlays my.tb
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

### Phylogenetic Stemmatology, Bootstrap Support & Contamination Analysis (`DH-09`, `DH-19`, `DH-28`, `DH-47`)
Complements CrispFolio's existing **CBGM** genealogy (`folio family`) with undirected phylogenetic methods that work even without manual editorial priority judgements and explicitly expose **manuscript contamination**:

- **Character Matrix, NEXUS & Agreement Matrix CSV:** Excludes orthographic-only sites by default; exports `TAXA`, `CHARACTERS`, and `DISTANCES` NEXUS blocks readable by SplitsTree, PAUP*, and RAxML, plus pairwise witness agreement percentage CSV (`--export=agreement-csv` / `witnessAgreementCsv`).
- **Trees, Parsimony & Felsenstein Bootstrap (`DH-47`):** Saitou–Nei **Neighbor-Joining**, **UPGMA**, **Newick** round-trip, exact **Fitch (1971) maximum parsimony**, and deterministic **Felsenstein non-parametric bootstrap** (`--bootstrap=100` / `bootstrapSupport`) scoring clade robustness (%) and emitting bootstrap-annotated Newick trees.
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
| `folio matrix` | `corpus_dfm` |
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
