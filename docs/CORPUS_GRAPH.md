# Corpus Graph, Text-Fabric & Auto-Documentation Guide

CrispFolio includes a native **annotated corpus graph** engine built in pure Dart (with optional POSIX `mmap` acceleration on desktop and **no Python dependency**). It lets scholars, digital humanists, and developers:

- **Import and export Text-Fabric (`.tf`) corpora** and layer external `.tf` annotation modules without touching the base edition.
- **Query overlapping hierarchies and discontinuous spans**—such as clauses crossing verse boundaries, or logical paragraphs crossing physical manuscript pages and lines—using a concise structural query language (`GraphQuery`).
- **Aggregate structural patterns** into exact frequency tables and 2D cross-tabulations (TSV, CSV, JSON).
- **Generate human- and AI-readable corpus documentation** automatically from measured feature inventories, with optional opt-in LLM explanations where every proposed query is execution-verified locally.
- **Explore everything interactively** in the CrispFolio Reader (**Schema & Graph**), from the terminal (`folio`), or through an AI assistant via the [MCP Server](MCP_SERVER.md).

Every result, export, overlay, and generated document retains explicit **edition, licence, and attribution** provenance.

---

## Contents

1. [Core Concepts](#1-core-concepts)
2. [How-To Workflows](#2-how-to-workflows)
   - [Import a Text-Fabric (`.tf`) corpus](#21-import-a-text-fabric-tf-corpus)
   - [Import TEI, ALTO, or PAGE XML with overlapping layers](#22-import-tei-alto-or-page-xml-with-overlapping-layers)
   - [Explore an unfamiliar corpus from scratch](#23-explore-an-unfamiliar-corpus-from-scratch)
   - [Run structural queries and export TSV / 2D CSV tables](#24-run-structural-queries-and-export-tsv--2d-csv-tables)
   - [Attach external annotation overlays (`.tf` modules & `.folio-layer`)](#25-attach-external-annotation-overlays-tf-modules--folio-layer)
   - [Export a corpus back to Text-Fabric (`.tf.zip`)](#26-export-a-corpus-back-to-text-fabric-tfzip)
   - [Generate offline and opt-in AI corpus documentation](#27-generate-offline-and-opt-in-ai-corpus-documentation)
   - [Explore visually in the CrispFolio Reader](#28-explore-visually-in-the-crispfolio-reader)
3. [`GraphQuery` Language Reference](#3-graphquery-language-reference)
4. [CLI Command Reference](#4-cli-command-reference)
5. [Dart API Reference](#5-dart-api-reference)
6. [Storage, Memory & Performance](#6-storage-memory--performance)

---

## 1. Core Concepts

Traditional XML editions (such as TEI) nest annotations inside a single tree, which makes overlapping structures—like a syntactic clause that spans two biblical verses, or a poetic stanza that crosses a manuscript folio break—hard to represent and query.

CrispFolio's corpus graph separates the immutable text from its structural layers:

- **Slots (`0 .. slotCount - 1`):** Every word/token in the edition is a zero-based slot. The printed surface text (`text` + `after`) is immutable and is never altered by annotations.
- **Nodes (`0 .. nodeCount - 1`):** Slots themselves are nodes (`word` by default). Higher-level units (`phrase`, `clause`, `sentence`, `verse`, `chapter`, `page`, `line`, `speaker_turn`, etc.) are numbered nodes mapped to either a contiguous slot range `[firstSlot, endSlot)` or an arbitrary sorted list of slots (**discontinuous nodes**).
- **Features:** Key–value attributes attached to slots (token layers such as `lemma`, `pos`, `sp`, `morph`) or to non-slot nodes (node features such as `typ`, `function`, `book`, `speaker`, `verse_no`), stored as string or 32-bit integer values.
- **Directed Edges:** Named links between nodes (for example `parent`, `mother`, `dep`, `refers`, `subject`), optionally carrying an edge label (such as `dep[subj]`).
- **Stand-Off Overlays (`.folio-layer`):** Independent annotation packs anchored to an installed base edition by edition ID, exact token count, and optional SHA-256 digest. Overlays carry their own licence and attribution and are merged dynamically at query time without modifying the base `.folio` file.

> **Legacy packs work automatically.** Any existing CrispFolio `.folio` pack—even one built without explicit graph sections—projects its passages, dotted sections, markup annotations, and word-level link layers through the exact same `CorpusGraph` API, CLI commands, and Reader UI.

---

## 2. How-To Workflows

### 2.1 Import a Text-Fabric (`.tf`) corpus

You can import either a **directory of `.tf` files** (containing `otype.tf`, `oslots.tf`, optional `otext.tf`, and any number of feature `.tf` files) or a **`.zip` archive** containing them.

**From the CLI:**

```sh
# Import a local folder of .tf files (derives edition ID from the folder name)
folio import path/to/N1904/tf/1.0.0 \
  --id=n1904 \
  --title="Nestle 1904 Greek New Testament (MACULA)" \
  --language=grc \
  --licence=CC-BY-4.0 \
  --attribution="CenterBLC / MACULA"

# Import a .tf.zip archive directly (format is detected automatically)
folio import my-corpus.tf.zip --language=hbo --licence=CC0-1.0
```

**In the Reader app:**

1. Open **Import** in the library.
2. Select a `.tf.zip` archive—or select all `.tf` files in a corpus folder (`otype.tf`, `oslots.tf`, and feature files) together. CrispFolio automatically bundles sibling `*.tf` files around `otype.tf`.
3. Confirm title, language, and licence, then import.

> **What is preserved:** `otype.tf`, contiguous ranges and discontinuous slot sets in `oslots.tf`, `otext.tf` `@config` metadata and `{before}{text}{after}` / `{text}{trailer}` text formats, sparse blank-line node/edge indexing, `@valueType=int` vs. `@valueType=str`, `@description`, and `@edgeValues`.

---

### 2.2 Import TEI, ALTO, or PAGE XML with overlapping layers

Pass `--graph` to `folio import` when importing TEI-XML, ALTO XML, or PAGE XML to materialize both **logical hierarchies** (`section`, `passage`, `speaker_turn`, notes, apparatus spans) and **physical layout hierarchies** (`page`, `region`, `line`) into native graph sections:

```sh
folio import --graph docs/witnesses/anatoli-munich-32v.xml \
  --id=anatoli-32v \
  --title="Averroes Middle Commentary (Munich Cod. hebr. 106, f. 32v)" \
  --language=he \
  --licence=CC0-1.0
```

Once imported, you can query logical units crossing physical page/line breaks—for example, `passage <> page` or `page n=32v` containing specific Hebrew words.

---

### 2.3 Explore an unfamiliar corpus from scratch

Before writing structural queries against a new corpus, inspect its schema and exact tag spellings offline:

```sh
# 1. Print a complete offline schema overview (node types, overlap matrix, top values, verified recipes)
folio profile n1904 --format=markdown

# 2. List all features, filtered by kind (all, token, node, or edge)
folio features n1904
folio features n1904 --kind=edge

# 3. Inspect exact value frequencies and tagset glosses for a feature
folio values n1904 sp --limit=20
folio values n1904 typ --type=clause --limit=30
```

`folio values` automatically decodes common scholarly tagsets (Universal Dependencies, ETCBC/BHSA, MACULA/Robinson Greek, CAMeL/Quranic Arabic, and Strong's numbers) into plain-language glosses alongside exact corpus counts.

---

### 2.4 Run structural queries and export TSV / 2D CSV tables

Use `folio graph-search` for structural matching and `folio graph-aggregate` for exact counts and 2D cross-tabulations:

```sh
# Dry-run count first (fast, no match formatting)
folio graph-search n1904 'v:verse
c:clause
c <> v' --count_only=yes

# Inspect paginated matches
folio graph-search n1904 'c:clause discontinuous=true
  w:word sp=verb tense=aorist' --limit=20 --offset=0

# Export matches directly as provenance-stamped TSV with projected feature columns
folio graph-search n1904 'w:word sp=verb mood=indicative
g:wg
w -parent> g' --features=lemma,tense,voice --limit=100 --format=tsv > indicative_parents.tsv

# Find repeated lemmas inside the same clause using cross-node comparison (.lemma.)
folio graph-search n1904 'c:clause
  w1:word
  w2:word
w1 << w2
w1 .lemma. w2' --features=lemma,sp --limit=20

# Search across all installed texts or a saved named search scope
folio graph-search all 'clause
  word sp=verb' --count_only=yes
folio graph-search scope:greek-nt 'clause <> verse' --count_only=yes
```

**Inspect a passage or single node and walk its graph neighborhood:**

```sh
# List all clause nodes covering a passage reference (no node ID needed)
folio node n1904 --ref="JHN 1:1" --type=clause

# Show span, text, all features, edges in/out, prev/next siblings, and enclosing/embedded nodes
folio node n1904 142

# Render text using a corpus-defined Text-Fabric otext format (listed in folio profile)
folio graph-search bhsa 'clause typ=WayX' --fmt=lex-orig-plain --limit=10
folio node bhsa 142 --fmt=text-trans-plain
folio traverse bhsa 142 next --limit=3 --fmt=lex-orig-plain

# Walk upward (levUp), downward (levDown), sequential siblings (next/prev), crossing, or edges
folio traverse n1904 142 levUp --type=clause
folio traverse n1904 142 next --limit=3
folio traverse n1904 142 prev --type=verse --limit=2
folio traverse n1904 142 parent --direction=out
folio traverse n1904 142 crossing --type=verse
```

**Aggregate counts and 2D cross-tabulations:**

```sh
# 1D frequency table (group by any feature, @ref, @section, or @type)
folio graph-aggregate n1904 'c:clause
  w:word sp=verb' tense --node_index=1

# 2D cross-tabulation exported straight to CSV (e.g. for R, Python/pandas, or spreadsheets)
folio graph-aggregate n1904 'c:clause
  w:word sp=verb' typ --cross_by=tense --node_index=0 --cross_node_index=1 --format=csv > clause_x_tense.csv
```

> All TSV and CSV exports include provenance metadata (`# edition=… licence=…` on TSV) and neutralize spreadsheet formula prefixes (`=`, `+`, `-`, `@`).

---

### Result columns

In **Schema & graph**, open **Structural Query** and use **Result columns** to select features. Each match shows the selected values beside its nodes. **Copy TSV** exports them in selection order, with edition and layer credits. An empty value keeps its place in a multi-node match.

The command line accepts the same feature names with `--features=lemma,sp`. Use `folio features <text>` to list names for that edition.

### 2.5 Attach external annotation overlays (`.tf` modules & `.folio-layer`)

Text-Fabric external feature modules (`mod=...`)—such as a separately licensed phonology, discourse, or semantic-domain layer—can be compiled into stand-off `.folio-layer` overlays anchored to an installed base edition. Overlays **never mutate** the base `.folio` file and retain their own licence and attribution. If the overlay includes an `otext.tf` file declaring `@fmt:<name>=<template>` entries, those display formats become available automatically alongside the base edition's formats.

**Compile and attach directly from `.tf` files, a folder, or a `.zip`:**

```sh
folio import-overlay bhsa-genesis path/to/phono_module/ \
  --id=etcbc-phono \
  --title="ETCBC Phonetic Transcription" \
  --licence=CC-BY-SA-4.0 \
  --attribution="ETCBC Phonology Team" \
  --source="https://example.org/etcbc-phono"
```

**Package a shareable `.folio-layer` file without installing it yet:**

```sh
folio import-overlay bhsa-genesis path/to/phono_module.zip \
  --id=etcbc-phono \
  --title="ETCBC Phonetic Transcription" \
  --licence=CC-BY-SA-4.0 \
  --attribution="ETCBC Phonology Team" \
  --out=etcbc-phono.folio-layer
```

**Install, list, replace, or detach `.folio-layer` overlays:**

```sh
# Attach an existing .folio-layer file (reads base edition ID from header & verifies anchor)
folio import etcbc-phono.folio-layer

# Replace an already-attached overlay with the same ID
folio import etcbc-phono.folio-layer --again

# List attached overlays and their licences
folio overlays bhsa-genesis

# Detach an overlay (base edition remains untouched)
folio overlays bhsa-genesis --remove=etcbc-phono
```

Once attached, every graph command (`profile`, `features`, `values`, `graph-search`, `node`, `traverse`, `graph-aggregate`, `doc`) and the MCP server automatically merge the overlay's features, edges, and `otext` display formats at query time and cite both the base edition's licence and each overlay's licence separately. App-store builds enforce store-safe licence filtering on overlays automatically.

---

### 2.6 Export a corpus back to Text-Fabric (`.tf.zip`)

Any CrispFolio pack—including packs imported from TEI, CoNLL-U, or `.tf`—can be exported as a standard Text-Fabric `.tf.zip` archive compatible with Text-Fabric and Context-Fabric tools:

```sh
folio export n1904 --format=tf --out=n1904.tf.zip
```

In the Reader app, open **Export** for any installed text and choose **Text-Fabric corpus (.tf.zip)**.

---

### 2.7 Generate offline and opt-in AI corpus documentation

`folio doc` builds structured documentation (in the style of Doc4CF) that explains a corpus's node types, overlapping hierarchies, feature meanings, tag distributions, and ready-to-run query recipes.

**100% offline (deterministic, zero LLM):**

```sh
folio doc n1904 > n1904-docs.md
folio doc n1904 --format=json > n1904-docs.json
```

**Opt-in LLM enrichment (reuses your configured `folio services`):**

```sh
# Configure a local (e.g. Ollama) or remote AI service once
folio services add local-llm --provider=ollama --model=qwen2.5:14b

# Generate enriched Markdown documentation
folio doc n1904 --service=local-llm > n1904-guide.md
```

**Built-in accuracy & rights safeguards:**

1. **Compact schema only:** CrispFolio sends only the measured schema profile JSON—never the full corpus text.
2. **Execution-verified recipes:** Every query proposed by the LLM is executed against your local pack via `GraphQuery`. Working recipes receive exact measured hit counts and sample references; broken or hallucinated queries are explicitly listed as rejected with their validation error.
3. **Clear provenance separation:** Measured tables are always separated from AI-written prose, which is explicitly tagged `ai-generated / unreviewed`.
4. **Licence enforcement:** Editions whose licence or source terms forbid generative-AI processing (such as SuttaCentral/Bilara editions) automatically block LLM enrichment and remain offline-only.

---

### 2.8 Explore visually in the CrispFolio Reader

Open any installed edition in the Reader and choose **Schema & graph** from the Reader menu (or from the **edition title / info** dialog) to open the three-tab interactive explorer directly on your current passage:

1. **Schema & Features:**
   - View edition and attached overlay licence badges.
   - Attach a `.folio-layer` file (toolbar paperclip icon) or detach an existing overlay without touching the base text.
   - Browse node-type slot statistics (`min` / `median` / `max` / discontinuous counts), the empirical hierarchy overlap table, declared `otext` text formats, and expandable feature distributions.
   - **Click any feature value chip**—or **click any edge feature row**—to jump straight to the Structural Query tab with a ready-to-run query for that value or directed edge.
2. **Structural Query:**
   - When opened from a reading passage, a **Passage focus** card lists every covering structural node and word at your current reference so you can inspect the passage's hierarchy immediately (or dismiss the focus banner to browse freely).
   - Click verified recipe chips or write multi-line `GraphQuery` templates directly.
   - Use the **Result columns** menu to show selected feature values directly on every match card and include them as extra columns in **Copy TSV** exports.
   - Select **Group by…** (`@section`, `@ref`, `@type`, or any feature) for instant 1D aggregations, and optionally pick **Cross by…** (with per-atom selectors on multi-atom queries) to display an inline 2D contingency table with **Copy counts TSV** and **Copy counts CSV** buttons.
   - When a corpus defines multiple `otext` templates, choose a **Format…** (such as transliterated, unpointed, or lemma-only rendering) for match cards, the Node Inspector, and TSV exports.
   - Click any match card—or tap any per-atom chip (`clause#12`, `word#2`) on a multi-atom match—to inspect that node in the **Node Inspector**, step backward/forward across siblings with the **Previous / Next** buttons, walk up/down (`levUp`/`levDown`) or along edges (`Edges out`/`Edges in`) by tapping node chips, or tap the open icon to jump directly to that passage in the Reader.
3. **Corpus Docs:**
   - Read and copy the complete Markdown documentation (**Copy Markdown**).
   - If you have configured an AI service in Settings (and the edition's licence allows it), tap **Enrich with AI docs** to generate verified AI explanations and add any verified AI query recipes directly to the Structural Query tab.

---

### 2.9 Query from Python & R notebooks (`folio serve-data`)

If you analyze corpora in **Jupyter / pandas** or **R / tidyverse**, you can query any installed `.folio` corpus graph (including attached `.folio-layer` overlays) directly over CrispFolio's loopback-only (`127.0.0.1`) HTTP data bridge—with zero Python Text-Fabric install and `mmap`-backed memory efficiency:

```sh
# 1. Start the read-only local data bridge (optional bearer token)
export FOLIO_DATA_TOKEN="my-local-secret"
folio serve-data --port=7420
```

Download the generated zero-dependency client script from `http://127.0.0.1:7420/client.py` (Python) or `http://127.0.0.1:7420/client.R` (R), or via `folio appendix --format=python-client` / `--format=r-client`:

**Python (`pandas` / Jupyter):**

```python
from crispfolio import FolioClient

client = FolioClient("http://127.0.0.1:7420")  # reads FOLIO_DATA_TOKEN automatically

# Discover node types, otext formats, and features
profile = client.graph_profile("n1904")
print(profile["textFormats"])

# Stream structural matches straight into a pandas DataFrame with projected features
df = client.graph_search_dataframe(
    "n1904",
    query="c:clause discontinuous=true\n  w:word sp=verb tense=aorist",
    features="typ,lemma,tense,voice,mood",
    limit=500,
)

# Pull an exact 2D contingency matrix directly into pandas
ct = client.graph_aggregate_dataframe(
    "n1904",
    query="c:clause\n  w:word sp=verb",
    group_by="typ",
    cross_by="tense",
    node_index=0,
    cross_node_index=1,
)
```

**R (`base R` / `tidyverse`):**

```r
source("http://127.0.0.1:7420/client.R")

matches <- folio_graph_search(
  "n1904",
  query = "c:clause discontinuous=true\n  w:word sp=verb tense=aorist",
  features = "typ,lemma,tense,voice,mood",
  limit = 500
)

ct <- folio_graph_aggregate(
  "n1904",
  query = "c:clause\n  w:word sp=verb",
  group_by = "typ",
  cross_by = "tense",
  node_index = 0,
  cross_node_index = 1
)
```

Available read-only `/graph/*` bridge endpoints: `/graph/profile`, `/graph/features`, `/graph/values`, `/graph/check` (dry-run syntax & schema validation), `/graph/search` (`format=json|tsv`), `/graph/node`, `/graph/traverse`, and `/graph/aggregate` (`format=json|tsv|csv`).

---

### 2.10 Reproducible JSON study recipes (`folio research` & `folio study-job`)

For publication-grade, SHA-256-pinned reproducibility across CLI, MCP (`corpus_research`), background study jobs (`folio study-job`), and the Reader **Research recipes** workbench (choose **Graph search** or **Graph counts** under **Analysis**, then click **Add step**), include `graph_search` and `graph_aggregate` steps directly in a version 1 research recipe (see [Reproducible Research Recipes](RESEARCH.md)):

```json
{
  "version": 1,
  "text": "n1904",
  "steps": [
    {
      "id": "crossing_clauses",
      "op": "graph_search",
      "query": "v:verse\nc:clause\nc <> v",
      "features": "typ",
      "limit": 200
    },
    {
      "id": "clause_x_tense",
      "op": "graph_aggregate",
      "query": "c:clause\n  w:word sp=verb",
      "group_by": "typ",
      "cross_by": "tense",
      "node_index": 0,
      "cross_node_index": 1
    }
  ],
  "checks": [
    { "id": "crossing-total", "table": "crossing_clauses", "where": { "pack": "n1904" }, "column": "total_matches", "equals": 2628 }
  ]
}
```

```sh
folio research --recipe=@graph-study.json --table=clause_x_tense > clause_x_tense.csv
folio research --recipe=@graph-study.json --format=verify
folio research --recipe=@graph-study.json --format=methods > methods.txt
folio study-job --action=run --recipe=@graph-study.json --memory_budget_mb=256
```

---

## 3. `GraphQuery` Language Reference

`GraphQuery` templates follow Text-Fabric's readable indented style: each non-empty line declares either a **node atom** (with optional predicates) or an **explicit relation** between labeled atoms.

### 3.1 Node Atoms & Aliases

```text
# Match any clause containing a verb
clause
  word sp=verb

# Label atoms with aliases (c:, w:) to reference them in explicit relations
v:verse
c:clause typ=WayX
  w:word sp=verb
c <> v

# Wildcard node type (*) matches any node type carrying the feature
* gloss*
```

- **Indentation = containment (`[[`):** Indenting a line under an earlier atom adds an implicit containment constraint (`parent [[ child`, meaning every slot of the child is contained in the parent).
- **Comments:** Lines starting with `#` are ignored.

### 3.2 Feature Predicates

Combine multiple predicates on one atom line separated by spaces. Quote values containing spaces or quotes (`lemma="to be"`).

| Syntax | Meaning | Example |
| --- | --- | --- |
| `feat=val` | Exact match | `sp=verb` |
| `feat=a\|b\|c` | Exact alternation (OR) | `typ=WayX\|NmCl\|WQt0` |
| `feat=pre*` / `*suf` | Glob wildcard match (`*`, `?`) | `lemma=בר*` |
| `feat!=val` | Negated exact match | `case!=nominative` |
| `feat~val` | Accent/diacritic/case-folded match | `text~λογος` |
| `feat~/regex/` | Regular expression match | `text~/^ב/` |
| `feat>n`, `>=n`, `<n`, `<=n` | Numeric comparison (integer features) | `verse_no>=10` |
| `feat=a..b` | Inclusive numeric range | `verse_no=1..5` |
| `feat*` | Feature is present (populated) on node | `gloss*` |
| `!feat` | Feature is absent on node | `!gloss` |
| `discontinuous=true` / `false` | Matches discontinuous (split-span) vs. contiguous nodes | `clause discontinuous=true` |

### 3.3 Topological Relations

Place an explicit relation line (`aliasA <op> aliasB`) after declaring both aliases:

| Operator | Meaning | Typical Use |
| --- | --- | --- |
| `a [[ b` | `a` embeds / contains every slot of `b` | Clause containing a phrase (also default for indentation) |
| `a ]] b` | `a` is embedded in `b` | Reverse containment |
| `a && b` | `a` and `b` share at least one slot | Any overlap |
| `a <> b` | `a` and `b` **cross boundaries** (overlap, neither embeds the other) | Clause crossing a verse break; sentence crossing a folio break |
| `a == b` | `a` and `b` occupy the exact same slot set | Co-extensive nodes across two layers |
| `a \|\| b` | `a` and `b` are disjoint (share no slots) | Non-overlapping spans |
| `a <: b` | `a` immediately precedes `b` (`lastSlot(a) + 1 == firstSlot(b)`) | Adjacent words or phrases |
| `a <k: b` | `a` precedes `b` with at most `k` intervening slots (`0 ≤ firstSlot(b) - lastSlot(a) - 1 ≤ k`, index-narrowed) | Verb within 2 words before a preposition (`v <2: p`) |
| `a :> b` / `a :k> b` | `a` immediately follows `b` (or within `k` intervening slots) | Reverse adjacency / proximity |
| `a << b` | `a` strictly precedes `b` (`lastSlot(a) < firstSlot(b)`) | Ordered constituents anywhere in context |
| `a >> b` | `a` strictly follows `b` | Reverse strict precedence |
| `a =: b` / `a =k: b` | Same first slot (or first slots within `k` slots) | Clause-initial word (`c =: w`) or near-initial constituent (`c =2: w`) |
| `a := b` / `a :k= b` | Same last slot (or last slots within `k` slots) | Clause-final word (`c := w`) or near-final constituent |
| `a :: b` / `a :k: b` | Same outer bounds (or both first and last slots within `k` slots) | Outer boundary alignment |
| `a # b` or `a != b` | Distinct nodes (`id(a) != id(b)`) | Two different words or clauses of the same type |

### 3.4 Cross-Node Feature Comparisons

Compare feature values directly between two aliased atoms (useful for grammatical agreement, repeated lemmas, or numeric ordering):

| Syntax | Meaning | Example |
| --- | --- | --- |
| `a .feat. b` or `a .f1=f2. b` | Same non-null feature value on both nodes (inverted-index accelerated) | `w1 .lemma. w2` (repeated lemma), `adj .gn=gn. noun` (gender agreement) |
| `a .feat#. b` or `a .f1!=f2. b` | Different non-null feature values on the two nodes | `c1 .typ!=typ. c2` |
| `a .f1<f2. b`, `<=`, `>`, `>=` | Numeric (when both values parse as integers) or lexicographic comparison | `v1 .verse_no<verse_no. v2` |

### 3.5 Directed, Bidirectional, Valued & Transitive Edges

| Syntax | Meaning | Example |
| --- | --- | --- |
| `a -edge> b` | Direct outgoing edge from `a` to `b` | `w -parent> g` |
| `a <edge- b` | Direct incoming edge (`b` to `a`) | `g <parent- w` |
| `a <edge> b` | Bidirectional / undirected edge (either `a → b` or `b → a`) | `c1 <mother> c2` |
| `a -edge[val]> b` | Outgoing edge whose label matches `val` (supports `a\|b` and `<edge[val]>`) | `w -dep[subj\|obj]> v` |
| `a -edge*m..n> b` | Bounded transitive path of length `m` to `n` hops | `c -mother*1..3> root` |

### 3.6 Quantifiers (`/without/`, `/with/ ... /or/`, `/where/ ... /have/`)

Quantifiers attach conditions to the immediately preceding atom (at the same indentation or indented beneath it) and end with `/-/`:

```text
# Clauses that contain a verb but do NOT contain an explicit subject phrase
clause
  word sp=verb
  /without/
    phrase function=Subj
  /-/

# Clauses that contain EITHER a negation particle OR an imperative verb
# (standard Text-Fabric /with/ ... /or/ ... /-/; /or/ ... || ... /-/ also supported)
clause
/with/
  word sp=nega
/or/
  word mood=imperative
/-/

# Universal quantifier: clauses where EVERY phrase contains a finite verb
clause
/where/
  phrase
/have/
  word sp=verb
/-/

# Verses that have at least one discontinuous clause overlapping them
v:verse
  /with/
    c:clause discontinuous=true
    c && v
  /-/
```

---

## 4. CLI Command Reference

All commands work with the compiled `folio` binary (or `dart run packages/folio_tools/bin/folio.dart`). Run `folio help <command>` at any time for inline help.

### Import, Export & Overlays

#### `folio import`
Imports texts, `.tf` folders/ZIPs, TEI/ALTO/PAGE XML, or pre-built `.folio-layer` files.

```sh
folio import [<format>] <file, folder or zip>… [options]
folio import <file.folio-layer> [--again]
```

| Flag / Option | Default | Description |
| --- | --- | --- |
| `--id=<id>` | derived from filename/folder | Edition ID (`a-z`, `0-9`, `-`, `_`, `.`) |
| `--title`, `--author`, `--edition` | from source metadata | Bibliographic metadata |
| `--language=<code>` | auto-detected | ISO language code (e.g. `grc`, `hbo`, `he`, `ar`, `la`, `en`) |
| `--licence=<spdx>` | from source / `LicenseRef-Unknown` | SPDX licence ID (e.g. `CC0-1.0`, `CC-BY-4.0`, `CC-BY-SA-4.0`) |
| `--attribution=<text>` | filename | Credit line printed with every result |
| `--source=<url-or-path>` | input path | Provenance URI or file reference |
| `--graph` | off | Also write native `graph.*` sections for TEI, ALTO, and PAGE XML |
| `--again` | off | Re-import even if unchanged, or replace an existing `.folio-layer` |

#### `folio import-overlay`
Compiles external Text-Fabric (`.tf`) module files into a stand-off `.folio-layer` overlay anchored to an installed base edition.

```sh
folio import-overlay <base-text> <file.tf, folder or zip>… [options]
```

| Flag / Option | Default | Description |
| --- | --- | --- |
| `<base-text>` *(positional 1)* | required | ID of the installed base edition to anchor against |
| `<inputs…>` *(positional 2+)* | required | One or more `.tf` files, a directory of `.tf` files, or a `.zip` archive |
| `--id=<id>` | derived from input name | Overlay identifier |
| `--title=<title>` | input name | Human-readable overlay title |
| `--language=<code>` | base edition language | Language code for overlay annotations |
| `--licence=<spdx>` | `LicenseRef-Unknown` | Independent SPDX licence for this overlay |
| `--attribution=<text>` | input name | Overlay creator/project attribution |
| `--source=<url>` | input path | Provenance source URL or path |
| `--out=<path.folio-layer>` | *(attach to library)* | Write a shareable `.folio-layer` file instead of installing it |
| `--again` | off | Replace an existing overlay with the same ID (or overwrite `--out`) |

#### `folio overlays`
Lists attached `.folio-layer` overlays for an edition (with their licences and attributions), or detaches one.

```sh
folio overlays <text> [--remove=<overlay-id>]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Installed edition ID |
| `--remove` | string | — | Overlay ID to detach (leaves base edition untouched) |

#### `folio export --format=tf`
Exports an installed edition (and its graph structure) to a Text-Fabric `.tf.zip` archive.

```sh
folio export <text> --format=tf [--out=<file.tf.zip>]
```

---

### Schema Discovery & Auto-Documentation

#### `folio profile` *(MCP: `describe_corpus`)*
Generates an offline schema summary: node types with slot statistics, empirical hierarchy overlap matrix, declared `otext` display formats (`textFormats`), feature/edge inventories, sample attested nodes, and verified query recipes.

```sh
folio profile <text> [--top=10] [--samples=3] [--format=json|markdown]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Installed edition ID |
| `--top` | integer (1–100) | `10` | Most frequent values per feature |
| `--samples` | integer (0–20) | `3` | Attested sample nodes per node type |
| `--format` | `json` \| `markdown` | `json` | Output format |

#### `folio features` *(MCP: `list_features`)*
Lists all token layers, node features, and edge features with value types, coverage, distinct counts, and descriptions.

```sh
folio features <text> [--kind=all|token|node|edge]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Installed edition ID |
| `--kind` | `all` \| `token` \| `node` \| `edge` | `all` | Filter by feature kind |

#### `folio values` *(MCP: `feature_values`)*
Returns exact value frequency counts and known scholarly tagset glosses for any token, node, or directed edge feature.

```sh
folio values <text> <feature> [--type=<node-type>] [--limit=30]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Installed edition ID |
| `feature` *(required)* | string | — | Node, token, or edge feature name (from `folio features`) |
| `--type` | string | *(all types)* | Restrict counts to one node type for node/token features (e.g. `clause`, `word`) |
| `--limit` | integer (1–500) | `30` | Maximum distinct values to return |

#### `folio doc` *(MCP: `document_corpus`)*
Generates structured offline or opt-in LLM-enriched corpus documentation.

```sh
folio doc <text> [--service=<service-name>] [--format=markdown|json]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Installed edition ID |
| `--service` | string | *(offline)* | Configured service name from `folio services` (omit for offline docs) |
| `--format` | `markdown` \| `json` | `markdown` | Output format |

---

### Structural Querying, Inspection & Aggregation

#### `folio graph-search` *(MCP: `search_graph`)*
Runs a `GraphQuery` template across one edition, a comma-separated list of editions, `all`, or a saved search scope (`scope:<name|facet-expr>`).

```sh
folio graph-search <text|ids|all|scope:...> <query> [options]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Edition ID, comma-separated IDs, `all`, or `scope:<name\|facet-expr>` |
| `query` *(required)* | string | — | `GraphQuery` template |
| `--count_only` | `yes` \| `no` | `no` | Return exact match counts without listing matches |
| `--dry_run` | `yes` \| `no` | `no` | Parse and validate template syntax, node types, features, edges, and `--fmt` without executing a search |
| `--offset` | integer | `0` | Number of matches to skip (pagination) |
| `--limit` | integer (1–500) | `25` | Maximum matches returned per edition |
| `--format` | `text` \| `tsv` \| `json` | `text` | Output format (`tsv` includes `# edition=… licence=…` header) |
| `--fmt` | string | *(surface text)* | Optional `otext` display format name (listed by `folio profile`) |
| `--features` | string | *(none)* | Optional comma-separated feature names to project per matched node (added as TSV columns and `[feat=val]` tags in text output) |

#### `folio node` *(MCP: `inspect_node`)*
Inspects one node by zero-based ID (type, slot range, discontinuity flag, surface or formatted text, all features, incoming/outgoing edges, `prev`/`next` sibling IDs, and enclosing/embedded contexts)—or lists all graph nodes covering a passage reference via `--ref`.

```sh
folio node <text> <node-id> [--context=yes|no] [--fmt=<format>] [--features=f1,f2]
folio node <text> --ref=<passage> [--type=<node-type>] [--limit=50] [--fmt=<format>] [--features=f1,f2]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Installed edition ID |
| `node` | integer | — | Zero-based node ID *(required unless `--ref` is given)* |
| `--ref` | string | — | Passage or section reference (e.g. `GEN.1.1`, `JHN 1:1`) to list covering nodes |
| `--type` | string | *(all types)* | Filter returned nodes by node type when using `--ref` |
| `--limit` | integer (1–500) | `50` | Maximum nodes returned when using `--ref` |
| `--context` | `yes` \| `no` | `yes` | Include `levUp`, `levDown`, and `prev`/`next` sibling IDs |
| `--fmt` | string | *(surface text)* | Optional `otext` display format name (listed by `folio profile`) |
| `--features` | string | *(all features)* | Optional comma-separated feature names to project instead of returning every feature |

#### `folio traverse` *(MCP: `traverse_graph`)*
Walks structural, sequential sibling (`next`/`prev`), or edge relationships from a starting node.

```sh
folio traverse <text> <node-id> <relation> [--direction=out|in] [--type=<node-type>] [--limit=50] [--fmt=<format>] [--features=f1,f2]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Installed edition ID |
| `node` *(required)* | integer | — | Zero-based starting node ID |
| `relation` *(required)* | string | — | `levUp`, `levDown`, `overlapping`, `crossing`, `next`, `prev`, or any edge feature name |
| `--direction` | `out` \| `in` | `out` | Direction when `relation` is an edge feature |
| `--type` | string | *(all types)* | Filter returned nodes by node type (defaults to same type for `next`/`prev`) |
| `--limit` | integer (1–500) | `50` | Maximum related nodes to return |
| `--fmt` | string | *(surface text)* | Optional `otext` display format name (listed by `folio profile`) |
| `--features` | string | *(none)* | Optional comma-separated feature names to include on each returned neighbor node |

#### `folio graph-aggregate` *(MCP: `aggregate_graph`)*
Computes exact 1D frequency tables or 2D cross-tabulations over `GraphQuery` matches.

```sh
folio graph-aggregate <text> <query> <group_by> [options]
```

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `text` *(required)* | string | — | Installed edition ID |
| `query` *(required)* | string | — | `GraphQuery` template |
| `group_by` *(required)* | string | — | Feature name, `@ref`, `@section`, or `@type` |
| `--cross_by` | string | *(1D)* | Optional second feature for a 2D cross-tabulation matrix |
| `--node_index` | integer | `0` | Zero-based query atom index for `group_by` |
| `--cross_node_index` | integer | `node_index` | Zero-based query atom index for `cross_by` |
| `--format` | `text` \| `tsv` \| `csv` \| `json` | `text` | Output format (`tsv` and `csv` support both 1D and 2D tables) |

---

## 5. Dart API Reference

CrispFolio's graph APIs are split cleanly by dependency boundary: `folio_core` has zero external dependencies and no `dart:io` (runs identically on VM, mobile, and Web/Wasm).

### Opening, Querying & Profiling (`package:folio_core/folio_core.dart`)

```dart
import 'package:folio_core/folio_core.dart';

// Open a pack and optional stand-off overlays
final pack = Pack.open(packBytes);
final overlay = GraphOverlay.open(overlayBytes);
final graph = CorpusGraph.of(pack, overlays: [overlay]);

// Inspect schema offline
final profile = CorpusProfile.of(pack, overlays: [overlay]);
print(profile.toMarkdown());

// Look up graph nodes covering a passage reference and walk siblings
final clauses = graph.nodesAtRef('GEN.1.1', type: 'clause');
final nextClauses = clauses.isEmpty ? const <int>[] : graph.nextNodes(clauses.first, limit: 3);

// Render using any Text-Fabric otext @fmt:* template (including overlay formats)
final availableFormats = graph.textFormats; // e.g. {'text-orig-full': '{text}{after}', ...}
if (clauses.isNotEmpty && availableFormats.containsKey('lex-orig-plain')) {
  print(graph.formatText(clauses.first, fmt: 'lex-orig-plain'));
}

// Parse, validate, execute, and aggregate a structural query
final query = GraphQuery.parse('''
v:verse
c:clause discontinuous=true
  w:word sp=verb
c <> v
''')..validate(graph);

final total = query.count(graph);
for (final match in query.run(graph, limit: 25)) {
  final clauseNode = match.nodes[1];
  print('${graph.passageRefOf(clauseNode)}: ${graph.textOf(clauseNode)}');
}

final table = query.aggregate(
  graph,
  groupBy: 'typ',
  crossBy: 'tense',
  nodeIndex: 1,
  crossNodeIndex: 2,
);
```

**Key `folio_core` classes:**

| Class | Role |
| --- | --- |
| `CorpusGraph` | Read-only graph interface (`nodeType`, `slotsOf`, `firstSlot`, `lastSlot`, `isDiscontinuous`, `featureValue`, `featureValueCounts`, `edgeValueCounts`, `levUp`, `levDown`, `overlapping`, `crossesBoundary`, `nextNodes`, `prevNodes`, `nodesAtSlotRange`, `nodesAtRef`, `edgesOut`, `edgesIn`, `passageRefOf`, `textOf`, `textFormats`, `formatText`) |
| `CorpusGraphBuilder` | Builds native `FOLIO1` `graph.*` sections (`addContiguousNode`, `addDiscontinuousNode`, `setNodeFeature`, `setIntNodeFeature`, `addEdge`, `writeTo`) |
| `GraphOverlay` / `GraphOverlayBuilder` | Opens and builds standalone `FOLIOL1` `.folio-layer` overlay files anchored to a base edition |
| `GraphQuery` / `GraphMatch` / `GraphAggregation` | Parses, validates, plans, counts, streams, and aggregates structural queries |
| `CorpusProfile` | Offline schema profiler (node-type stats, empirical hierarchy overlap matrix, declared `textFormats`, tagset gloss decoders, verified recipes, JSON & Markdown export) |
| `LazyPackReader` | Section-level random-access reader with LRU cache for reading headers, metadata, or individual sections over HTTP range requests or local files |

### Text-Fabric & Archival Import/Export (`package:folio_import/folio_import.dart`)

| Function | Signature / Purpose |
| --- | --- |
| `importTextFabric(Map<String, String> files, PackInfo info)` | Imports `.tf` feature files (`otype.tf`, `oslots.tf`, `otext.tf`, `*.tf`) into an `ImportResult` with native `graph.*` sections |
| `exportTextFabric(Pack pack, {List<GraphOverlay> overlays})` | Exports a pack (and optional overlays) back into a map of standard `.tf` file contents |
| `importTextFabricOverlay(Map<String, String> files, {required Pack basePack, required PackInfo overlayInfo, String? baseSha256})` | Compiles external `.tf` module files into a stand-off `.folio-layer` overlay |
| `importTeiWithGraph(String xml, PackInfo info, ...)` | Imports TEI-XML preserving overlapping logical & physical graph hierarchies |
| `importPagesWithGraph(List<Page> pages, PackInfo info)` | Imports ALTO/PAGE manuscript pages preserving `page` / `region` / `line` graph hierarchies |

### Library Storage, `mmap`, ZIP & Doc4CF (`package:folio_tools/folio_tools.dart`)

| Symbol | Purpose |
| --- | --- |
| `importTextFabricZip` / `importTextFabricOverlayZip` | ZIP archive wrappers around `importTextFabric` and `importTextFabricOverlay` |
| `exportText(pack, 'tf')` | Exports a pack to a `.tf.zip` byte buffer |
| `GraphOverlayLibrary` (`FolderLibrary`, `MemoryLibrary`, `Shelf`) | Persists, lists, and deletes stand-off overlays under `overlays/<textId>/<overlayId>.folio-layer` |
| `attachGraphOverlay(library, bytes, {expectedText, forStore, replace})` | Verifies anchor ID, token count, optional SHA-256 digest, and store licence rules before saving an overlay |
| `generateCorpusDoc(pack, {overlays, service, llmCall})` | Generates deterministic + optional opt-in LLM-enriched `CorpusDoc` with execution-verified recipes and `forbidsAiDocumentation` enforcement |
| `mmapReadOnlyFile(path)` | Read-only POSIX `mmap` helper used automatically by `FolderLibrary` on desktop/CLI (with transparent fallback to `File.readAsBytes()`) |

---

## 6. Storage, Memory & Performance

### Binary Format Overview
- **Native `FOLIO1` graph sections (`graph.*`):** 4-byte-aligned sections inside standard `.folio` packs—`graph.meta` (JSON schema), `graph.spans` (`Uint32List` for $O(1)$ span lookup), `graph.discont.*` (CSR slot lists for discontinuous nodes), `graph.slot_nodes.*` (reverse slot-to-node index for $O(1)$ `levUp`/`overlapping`), `graph.nf.<name>.*` (dictionary-coded strings with varint-delta inverted postings or 32-bit integer columns), and `graph.ef.<name>.*` (forward + reverse CSR edge adjacency).
- **Stand-off `.folio-layer` (`FOLIOL1\n\n`):** Same compact graph section encoding, prefixed with overlay `PackInfo`, `baseId`, `tokenCount`, and optional `baseSha256`.

### Zero-Copy `mmap` vs. Lazy Section Reading
- **Desktop & CLI (`FolderLibrary`):** Maps `.folio` and `.folio-layer` files read-only via POSIX `mmap` (with GC-safe `munmap` finalization), avoiding heap duplication of untouched feature sections. Where `mmap` is unavailable (Web/Wasm), it falls back transparently to standard byte reads.
- **HTTP / Web / Remote (`LazyPackReader`):** Reads only the `FOLIO1` section directory and requested byte ranges on demand with an LRU section cache.

### Real-World Benchmark Reference
Measured on the full production **CenterBLC/N1904 1.0.0** Greek New Testament `.tf` corpus (61 `.tf` files, 84.0 MB raw → 101.6 MB `.folio`, 137,779 words, 497,525 nodes, 10 node types, 57 features, 3 edge types, Linux x86\_64):

| Operation | Measured Result |
| --- | --- |
| `LazyPackReader` header + `graph.meta` read | **21.4 KB** of 106.6 MB (**0.02%**) |
| Cold open (`mmap` vs. full heap read) | **51 ms / ~0 KB RSS delta** vs. 134 ms / +106 MB RSS (**75.4% lower peak RSS** after 4 full-NT queries) |
| `clause <> verse` (clauses crossing verse boundaries) | **2,628 matches** in **181 ms** |
| `discontinuous clause` containing `aorist verb` | **8,247 matches** in **134 ms** |
| `indicative verb -parent> wg` (syntax edge traversal) | **15,617 matches** in **102 ms** |
| Aggregation over `discontinuous phrase` words | **7,299 matches** in **31 ms** |

---

## See Also

- **[Getting Started](GETTING_STARTED.md)** — Installing editions, parallel reading, search basics, and first CLI steps.
- **[CLI & MCP Reference](CLI_REFERENCE.md)** — Parameter-by-parameter reference for every `folio` command.
- **[MCP Server Guide & API Reference](MCP_SERVER.md)** — Connect Claude Desktop, Cursor, VS Code, or custom MCP clients to query your local library and corpus graphs in natural language.
- **[Digital Humanities Workbench](DH_WORKBENCH.md)** — CQP queries, textometry, Word Sketches, text reuse, multi-witness collation, and critical edition publishing.
- **[Scholarly Tools](SCHOLARLY_TOOLS.md)** — Multilingual philosophical terminology registry, reception chains, shelfmarks, and historical dictionaries.
