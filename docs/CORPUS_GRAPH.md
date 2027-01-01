# Annotated Corpus Graph, Memory-Mapped Runtime & Auto-Documentation (`GRAPH-01`–`08`)

CrispFolio unifies the capabilities of **Text-Fabric** (stand-off graph data model and `.tf` ecosystem), **Context-Fabric** (zero-copy memory-mapped runtime and `cfabric-mcp` AI/MCP interface), and **Doc4CF** (automated schema profiling and verified query documentation) directly inside its pure-Dart engine (`folio_core`, `folio_import`, `folio_tools`, and the Flutter app) with optional POSIX `mmap` acceleration and **zero Python dependency**.

Every answer, query match, overlay, and generated document retains explicit edition, licence, and attribution provenance, preserving CrispFolio's Tier A (store-safe) vs. Tier B (opt-in open) licence boundaries and no-AI-use source restrictions.

---

## 1. Architecture & Binary Formats (`GRAPH-01`, `GRAPH-03`)

### Native `FOLIO1` Graph Sections (`graph.*`)
A `FOLIO1` pack stores immutable printed tokens (`text` + `after`) and optional columnar token layers (`lemma`, `pos`, `morph`, `gloss`, `strong`, etc.). Native annotated corpus graphs extend `FOLIO1` with backward-compatible, 4-byte-aligned `graph.*` sections (`packages/folio_core/lib/src/corpus_graph.dart`):

| Section | Purpose |
| --- | --- |
| `graph.meta` | JSON header: `slotType`, `nodeCount`, ordered `types`, half-open `typeRanges`, node/edge feature metadata, and `@config` (`otext`) metadata |
| `graph.spans` | `Uint32List` `[firstSlot, endSlot \| discontBit]` per non-slot node (`O(1)` span lookup) |
| `graph.discont.o`, `graph.discont.s` | CSR slot lists for discontinuous nodes (`discontBit = 0x80000000`) |
| `graph.slot_nodes.o`, `graph.slot_nodes.d` | Reverse slot → enclosing non-slot node index (`O(1)` `nodesAtSlot`, `levUp`, `overlapping`) |
| `graph.nf.<name>.*` | Domain-compact string (`o`/`s`/`c`/`n`/`p`/`d` with varint-delta inverted lists) or 32-bit integer (`i`) node features |
| `graph.ef.<name>.*` | Forward and reverse CSR adjacency (`fo`/`ft`/`ro`/`rs`) with optional edge-value string tables (`o`/`s`/`fv`/`rv`) |

Legacy packs without `graph.*` sections are projected automatically on open (`CorpusGraph.of(pack)`), exposing passages, dotted sections, annotations, and `wordLayers` (`head`, `refers`, `subject`, `frame`) through the exact same API.

### Stand-Off Feature Overlays (`FOLIOL1`, `.folio-layer`)

Install the base edition first. In the reader, open the edition information, choose **Schema & graph** and use **Attach annotation layer**. Remove a layer from the schema to detach it without changing the base text.

```sh
folio import notes.folio-layer
folio overlays my-edition
folio import notes.folio-layer --again
```

The first command reads the edition ID from the file. The last replaces a layer with the same ID. Both check the base token count and the SHA-256 digest when supplied. The reader also checks that the file belongs to the edition on screen. Store builds accept only store-safe layers.

Text-Fabric's external feature modules (`mod=...`) map directly to CrispFolio's stand-off `GraphOverlay` format (`FOLIOL1\n\n`). Overlays are stored separately under `<library>/overlays/<textId>/<overlayId>.folio-layer`, never mutate the base `.folio` pack, and carry their own `PackInfo` (ID, title, licence, attribution, source). For example, a `CC-BY-SA-4.0` syntactic or discourse annotation module can be layered over a `CC0-1.0` or Public Domain base edition at query time while keeping licences strictly separated.

### Zero-Copy `mmap` & Lazy Section Paging (`GRAPH-03`)
- **Desktop / CLI (`FolderLibrary`):** `mmapReadOnlyFile` (`packages/folio_tools/lib/src/mmap_io.dart`) maps `.folio` and `.folio-layer` files read-only via POSIX `dart:ffi` (`mmap`/`munmap` with GC finalization on the backing `Uint8List`), falling back automatically to `File.readAsBytes()` where `mmap` is unavailable (e.g., Web/Wasm).
- **HTTP / Cloud / Web (`LazyPackReader`):** `packages/folio_core/lib/src/lazy_pack.dart` fetches only the `FOLIO1` section directory and requested byte ranges on demand with an LRU section cache.

---

## 2. Bidirectional Text-Fabric (`.tf`) & Archival Ingestion (`GRAPH-02`)

- **Full corpus import & export:** `importTextFabric` / `exportTextFabric` (`packages/folio_import/lib/src/text_fabric.dart`) and `.tf` ZIP archive helpers (`importTextFabricZip`, `exportText(pack, 'tf')` in `folio_tools`) preserve:
  - `otype.tf`, `oslots.tf` (compact contiguous ranges + discontinuous slot lists), `otext.tf` (`@config` metadata and `{before}{text}{after}` / `{text}{trailer}` format patterns),
  - sequential blank-line cursor alignment in sparse `@node` / `@edge` files,
  - `@valueType=int` vs. `@valueType=str`, `@description`, and `@edgeValues`.
  - Both the CLI (`folio import <tf-folder-or-zip>`) and the Reader `ImportPage` auto-detect `.tf.zip` archives and automatically bundle sibling `*.tf` files around `otype.tf`.
- **External `.tf` feature modules (`mod=` parity):** `importTextFabricOverlay` and `importTextFabricOverlayZip` compile slot-level or new-node-type `.tf` modules into stand-off `.folio-layer` overlays anchored to an installed base pack. From the CLI, run `folio import-overlay <base-text> <file.tf, folder or zip> --licence=… --attribution=…` to compile and attach directly (or pass `--out=<file.folio-layer>` to package a shareable overlay file), or `folio import <file.folio-layer>` to attach an existing overlay.
- **Graph-preserving TEI & PAGE XML:** `importTeiWithGraph` and `importPagesWithGraph` (available on the CLI via `folio import --graph <file.xml>`) materialize overlapping logical hierarchies (`section`, `passage`, `speaker_turn`) alongside physical layout hierarchies (`page`, `region`, `line`) without XML nesting conflicts.

---

## 3. Structural & Topological `GraphQuery` Engine (`GRAPH-04`)

`GraphQuery` (`packages/folio_core/lib/src/graph_query.dart`) parses indented Text-Fabric-style templates, compiles a cost-based join plan over inverted feature postings and topological indexes, and streams paginated matches or exact in-engine aggregations.

### Predicates
- Exact & alternation: `pos=verb`, `typ=WayX|NmCl`
- Folded / wildcard / regex: `text~λογος`, `lemma=בר*`, `text~/^ב/`
- Numeric & range (on integer features): `verse_no>1`, `verse_no=1..5`
- Presence / absence / discontinuity: `gloss*`, `!gloss`, `discontinuous=true`

### Topological Relations
| Operator | Meaning |
| --- | --- |
| `[[` (default indentation) | `a` embeds / contains all slots of `b` |
| `]]` | `a` is embedded in `b` |
| `&&` | `a` and `b` share at least one slot |
| `<>` | `a` and `b` cross boundaries (overlap without containment) |
| `==` | `a` and `b` occupy the exact same slot set |
| `\|\|` | `a` and `b` are disjoint |
| `<:` / `:>` | `a` immediately precedes / follows `b` (adjacent slots) |
| `<<` / `>>` | `a` strictly precedes / follows `b` |
| `=:` / `:=` / `::` | same first slot / same last slot / same outer bounds |

### Directed Edges & Quantifiers
- Edges: `-parent>`, `<parent-`, `-dep[subj|obj]>`, `-mother*1..3>` (bounded transitive hops)
- Quantifiers: `/without/ ... /-/`, `/with/ ... /-/`, `/or/ ... || ... /-/`

```text
v:verse
c:clause discontinuous=true
  w:word sp=verb tense=aorist
c <> v
```

---

## 4. CLI & AI-Ready MCP Server (`GRAPH-05`, `cfabric-mcp` Parity)

All corpus-graph capabilities are registered once in `packages/folio_tools/lib/src/commands/graph_commands.dart` and exposed through both the `folio` CLI and `McpServer` (`packages/folio_tools/lib/src/mcp.dart`), automatically loading any attached `.folio-layer` overlays and reporting their separate licences:

| CLI Command | MCP Tool | Purpose |
| --- | --- | --- |
| `folio profile <text>` | `describe_corpus` | Offline schema summary, overlap matrix, feature stats, verified recipes |
| `folio features <text>` | `list_features` | Inventory of token layers, node features, and edge features |
| `folio values <text> <feat>` | `feature_values` | Exact frequency distribution and scholarly tagset glosses |
| `folio graph-search <text> <q>` | `search_graph` | Structural query (`count_only`, pagination, `all`, and `CAT-07` `scope:<name\|facet>`) |
| `folio node <text> <id>` | `inspect_node` | Node span, features, `edgesOut`/`edgesIn`, `levUp`/`levDown` |
| `folio traverse <text> <id> <rel>` | `traverse_graph` | Walk `levUp`, `levDown`, `overlapping`, `crossing`, or any edge |
| `folio graph-aggregate <text> <q> <by>` | `aggregate_graph` | Exact 1D counts or 2D cross-tabulations (`@ref`, `@section`, `@type`, or feature) |
| `folio doc <text>` | `document_corpus` | Offline or opt-in LLM-enriched Doc4CF documentation (`markdown` / `json`) |
| `folio overlays <text>` | `list_graph_overlays` | List attached `.folio-layer` overlays with licences, or detach via `remove=<id>` |

### MCP Resources & Prompts
- **Resources:** `folio://corpus/{id}/schema` (JSON), `folio://corpus/{id}/docs` (Markdown), `folio://corpus/{id}/features/{feature}` (JSON).
- **Prompts:** `explore_corpus` (guided schema-first exploration without extrapolating counts) and `graph_query_guide` (compact `GraphQuery` template reference).

---

## 5. Offline Schema Profiler & Doc4CF Auto-Documentation (`GRAPH-06`, `GRAPH-07`)

- **Deterministic offline foundation (`CorpusProfile`):** Computes node-type span/discontinuity tables, empirical hierarchy overlap matrices (distinguishing `nests`, `nested_in`, `identical`, `mutually_nested`, `overlaps_crossing`, and `disjoint`), feature/edge distributions, built-in scholarly tagset decoders (UD, ETCBC/BHSA, Macula/Robinson, CAMeL/Quranic, Strong's), attested samples, and execution-verified deterministic query recipes.
- **Opt-in LLM enrichment (`generateCorpusDoc`):** Reuses configured `folio services` (`TranslationService.completePrompt`), enforces `forbidsAiDocumentation` no-AI-use guards (blocking e.g. `BUD-01` SuttaCentral/Bilara sources), executes **every** LLM-proposed query against the local pack via `GraphQuery` (rejecting hallucinated features/types with explicit diagnostics), and visibly separates measured tables from `ai-generated / unreviewed` prose.

---

## 6. Reader UI (`GRAPH-08`)

`CorpusGraphPage` (`app/lib/pages/corpus_graph_page.dart`, launched from the Reader edition dossier in `app/lib/parts/offers.dart` with EN/FR/DE localization) provides three tabs:
1. **Schema & Features:** Edition and overlay licence badges (with one-tap `.folio-layer` attach/detach respecting store-build licence rules), `otype` span tables, hierarchy overlap summary, and expandable feature distributions with clickable value chips that drill straight into a pre-filled `GraphQuery`.
2. **Structural Query:** Verified deterministic and AI-proposed recipe chips, multi-line `GraphQuery` editor, inline `Group by` aggregation (`@section`, `@ref`, `@type`, or any feature), provenance-stamped **Copy TSV** / **Copy counts TSV** export, interactive Node Inspector with clickable `levUp`/`levDown`/`edgesOut`/`edgesIn` graph walking, and direct jump-to-passage in `ReaderPage`.
3. **Corpus Docs:** Full rendered Markdown documentation with provenance badge (`Measured offline schema` vs. `ai-generated / unreviewed`), an opt-in **Enrich with AI docs** action when a user AI service is configured (disabled automatically when `forbidsAiDocumentation` applies), and **Copy Markdown**.

---

## 7. Measured Benchmarks & Qualification Receipts

1. **Synthetic 200k-slot benchmark (`dart run tool/graph_benchmark.dart`, Linux):**
   - 200,000 slots / 305,237 nodes / 10.70 MB `FOLIO1`: heap open+query **68 ms / +6,732 kB RSS** vs. `mmap` **13 ms / +476 kB RSS** (**5.2× faster, 92.9% RSS reduction**; warm query p50 **3.08 ms**, p95 **5.07 ms**).
2. **Archival TEI & overlay qualification (`dart run tool/qualify_graph_stack.dart`):**
   - Munich BSB Cod. hebr. 106, f. 32v (Averroes / Anatoli, PDM 1.0): 69 Hebrew tokens, 74 nodes, `LazyPackReader` 2,333 / 7,224 bytes, exact `.tf` ZIP round-trip, MCP `search_graph` `הענינים` on `f. 32v` = 3 hits; plus BHSA-format `.tf` + Tier B `GraphOverlay` round-trip.
3. **Full external production `.tf` corpus (`CenterBLC/N1904` 1.0.0, Nestle 1904 Greek NT PD / MACULA CC BY 4.0 / CenterBLC MIT, Linux):**
   - 61 `.tf` files (84.04 MB raw → 101.62 MB `FOLIO1`), **137,779 words**, **497,525 nodes**, 10 node types, 57 features, 3 edge features, **0 warnings**.
   - `LazyPackReader` header + `graph.meta`: **21,433 / 106,556,860 bytes (0.02%)**.
   - Heap vs. `mmap` open: **134 ms / +105,972 kB RSS** vs. **51 ms / ~0 kB RSS delta** (**2.6× faster, >95% open RSS savings**; **75.4% lower peak RSS** after 4 full-NT queries).
   - Full-NT query latencies (`mmap`): `clause <> verse` = **2,628 hits (181 ms)**; `discontinuous clause + aorist verb` = **8,247 hits (134 ms)**; `indicative verb -parent> wg` = **15,617 hits (102 ms)**; `discontinuous phrase` word aggregation = **7,299 hits (31 ms)**.
