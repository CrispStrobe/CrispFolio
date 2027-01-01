# Annotated Corpus Graphs & Stand-Off Overlays

CrispFolio natively supports **annotated corpus graphs** — overlapping linguistic and structural hierarchies (sentences, clauses, phrases, verses, physical folio lines, discontinuous spans, and directed dependency or coreference edges) — with zero Python dependency, direct **Text-Fabric (`.tf`)** compatibility, and non-destructive **stand-off annotation overlays (`.folio-layer`)**.

Every query match, overlay, and generated corpus document preserves explicit edition, licence, and attribution metadata.

---

## 1. Importing Graphs & Attaching Stand-Off Overlays

### Import a Text-Fabric (`.tf`) corpus
Import a directory or `.zip` archive of Text-Fabric `.tf` files (`otype.tf`, `oslots.tf`, `otext.tf`, plus any `@node` and `@edge` feature files):

```sh
folio import tf ./bhsa-tf/ --id=bhsa --title="BHSA Hebrew Bible" --language=hbo \
  --licence=CC-BY-4.0 --attribution="ETCBC"

# Export any installed pack back to a Text-Fabric .tf ZIP archive
folio export bhsa --format=tf --out=bhsa_export.zip
```

### Import TEI, ALTO, or PAGE XML with native graph indexing
Add `--graph` when importing TEI, ALTO, or PAGE XML to materialize overlapping logical structures (`section`, `passage`, `speaker_turn`) alongside physical layout structures (`page`, `region`, `line`):

```sh
folio import manuscript.xml --graph --id=ms-106 --language=he --licence=CC0-1.0 --attribution="Editor"
```

### Stand-Off Feature Overlays (`.folio-layer`)
Stand-off overlays let you attach extra annotations (such as syntactic trees, discourse layers, or external Text-Fabric feature modules) onto an installed base edition **without modifying the base text** and while keeping separate licences cleanly isolated (for example, layering a `CC-BY-SA-4.0` annotation module over a Public Domain base edition).

- **Compile external `.tf` modules into an overlay:**
  ```sh
  folio import-overlay my-base ./extra-features-tf/ --id=discourse-layer \
    --title="Discourse Annotations" --licence=CC-BY-SA-4.0 --attribution="Annotator"
  ```
- **Attach, inspect, replace, or detach an overlay:**
  ```sh
  folio import notes.folio-layer                 # attach (verifies base edition ID, token count & SHA-256)
  folio import notes.folio-layer --again         # replace an existing overlay with the same ID
  folio overlays my-base                         # list attached overlays and their licences
  folio overlays my-base --remove=discourse-layer # detach without touching the base text
  ```
- **In the Reader App:** Open the edition’s information sheet → choose **Schema & graph** → tap **Attach annotation layer** (or remove an existing layer from the overlay list).

Note: Even legacy texts imported without `--graph` automatically expose passages, sections, annotations, and token layers through the same graph commands.

---

## 2. Exploring a Corpus Schema Offline (`folio profile`, `folio features`, `folio values`, `folio doc`)

Before writing complex queries on an unfamiliar annotated corpus, inspect its exact node types, overlapping hierarchies, and feature values:

```sh
# Full schema summary: node types, overlap matrix, top values, and verified example queries
folio profile bhsa --format=markdown

# Inventory of token layers, node features, and directed edge features
folio features bhsa --kind=all      # kind: all, node, token, or edge

# Exact value distribution, tagset glosses (UD, ETCBC, Macula, CAMeL, Strong's), and sample nodes
folio values bhsa typ --type=clause --limit=30

# Generate full verified Markdown documentation (offline by default)
folio doc bhsa --format=markdown > bhsa_guide.md

# Optional: enrich prose descriptions with a configured LLM service (every example query is executed and verified locally)
folio doc bhsa --service=my-llm --format=markdown > bhsa_guide_enriched.md
```

---

## 3. Structural & Topological `GraphQuery` Syntax (`folio graph-search`, `folio graph-aggregate`)

`GraphQuery` uses clean, indented Text-Fabric-style templates to match overlapping hierarchies, discontinuous spans, directed edges, and quantifiers.

### Node atoms & feature predicates
Each line declares a node type (with an optional label like `c:`) followed by zero or more feature predicates:

| Predicate Syntax | Meaning | Example |
|---|---|---|
| `feat=val` | Exact match | `sp=verb` |
| `feat=a\|b` | Alternation (either value) | `typ=WayX\|NmCl` |
| `feat~val` | Accent-/diacritic-folded match | `text~λογος` |
| `feat=prefix*` | Wildcard match | `lemma=בר*` |
| `feat~/regex/` | Regular expression match | `text~/^ב/` |
| `feat>n` / `feat=a..b` | Numeric comparison / range (integer features) | `verse_no=1..5` |
| `feat*` / `!feat` | Feature present / feature absent | `gloss*`, `!gloss` |
| `discontinuous=true` | Match spans split across non-contiguous tokens | `c:clause discontinuous=true` |

### Topological relations
Indentation means containment (`[[`). You can also write explicit relation lines between labeled nodes:

| Operator | Meaning |
|---|---|
| `[[` *(default indentation)* | `a` contains all slots of `b` |
| `]]` | `a` is contained inside `b` |
| `&&` | `a` and `b` share at least one slot |
| `<>` | `a` and `b` cross boundaries (overlap without containment) |
| `==` | `a` and `b` occupy the exact same slots |
| `\|\|` | `a` and `b` are disjoint |
| `<:` / `:>` | `a` immediately precedes / follows `b` (adjacent slots) |
| `<<` / `>>` | `a` strictly precedes / follows `b` |
| `=:` / `:=` / `::` | Same first slot / same last slot / same outer bounds |

### Directed edges & quantifiers
- **Edges:** `-parent>` (outward), `<parent-` (inward), `-dep[subj|obj]>` (edge value filter), `-mother*1..3>` (bounded 1–3 hop transitive traversal).
- **Quantifiers:** `/without/ … /-/`, `/with/ … /-/`, `/or/ … || … /-/`.

### Query examples

```sh
# 1. Find discontinuous clauses containing an aorist verb that cross a verse boundary
folio graph-search n1904 '
v:verse
c:clause discontinuous=true
  w:word sp=verb tense=aorist
c <> v
' --limit=25

# 2. Dry-run exact hit count before fetching rows
folio graph-search n1904 'clause
  word sp=verb' --count_only=yes

# 3. Aggregate 1D frequencies or 2D cross-tabulations directly in the engine
folio graph-aggregate bhsa 'clause
  word sp=verb' --group_by=typ --cross_by=@section

# 4. Inspect a specific node and walk its edges or overlapping contexts
folio node bhsa 4210
folio traverse bhsa 4210 levUp
folio traverse bhsa 4210 mother --direction=out --limit=20
```

### Command Parameters Reference

| Command (MCP Tool) | Parameters (`*` = required) |
|---|---|
| `folio profile` (`describe_corpus`) | `text*`, `--top=10`, `--samples=3`, `--format=json\|markdown` |
| `folio features` (`list_features`) | `text*`, `--kind=all\|node\|token\|edge` |
| `folio values` (`feature_values`) | `text*`, `feature*`, `--type`, `--limit=30` |
| `folio graph-search` (`search_graph`) | `text*` (ID, comma-list, `all`, or `scope:<name>`), `query*`, `--count_only=no`, `--offset=0`, `--limit=25` |
| `folio node` (`inspect_node`) | `text*`, `node*`, `--context=yes` |
| `folio traverse` (`traverse_graph`) | `text*`, `node*`, `relation*` (`levUp`, `levDown`, `overlapping`, `crossing`, or edge name), `--direction=out\|in`, `--type`, `--limit=50` |
| `folio graph-aggregate` (`aggregate_graph`) | `text*`, `query*`, `group_by*` (feature or `@ref`/`@section`/`@type`), `--cross_by`, `--node_index=0`, `--cross_node_index` |
| `folio doc` (`document_corpus`) | `text*`, `--service`, `--format=markdown\|json` |
| `folio overlays` (`list_graph_overlays`) | `text*`, `--remove` |

---

## 4. Using Corpus Graphs in the Reader App & MCP

### Reader App (`Schema & graph`)
Open any installed edition’s information sheet and tap **Schema & graph**:
1. **Schema & Features tab:** Inspect edition and overlay licence badges, attach or detach `.folio-layer` files, review node-type span tables and hierarchy overlaps, and tap any feature value chip to launch a pre-filled structural query.
2. **Structural Query tab:** Start from a verified recipe chip or write a multi-line `GraphQuery`, group results inline by `@section`, `@ref`, `@type`, or any feature, copy provenance-stamped TSV results, open the interactive **Node Inspector** to walk `levUp`/`levDown`/`edgesOut`/`edgesIn`, or tap any hit to jump straight to that passage in the Reader.
3. **Corpus Docs tab:** Read the generated Markdown corpus guide (with clear badges separating measured schema tables from any opt-in AI prose) and copy the Markdown in one tap.

### MCP Resources & Prompts (AI Assistants)
When connected over `folio mcp`, AI assistants automatically see:
- **Resources:** `folio://corpus/{id}/schema` (JSON), `folio://corpus/{id}/docs` (Markdown), and `folio://corpus/{id}/features/{feature}` (JSON).
- **Prompts:** `explore_corpus` (schema-first exploration without guessing feature names or counts) and `graph_query_guide` (compact `GraphQuery` syntax reference).
