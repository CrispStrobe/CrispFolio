# Model Context Protocol (MCP) Server Guide

CrispFolio includes a local **Model Context Protocol (MCP)** server (`folio mcp`) that connects your installed editions, dictionaries, apparatus witnesses, and annotated corpus graphs directly to AI assistants—such as Claude Desktop, Cursor, or VS Code—over standard input/output (stdio).

For a first session, [repeat a Latin search and examine the actual tool results](MCP_EXAMPLES.md). Check each quotation against the passage returned by the tool. A remote client can receive retrieved excerpts even when searches run locally. See [privacy and service boundaries](PRIVACY.md).

---

## Contents

1. [Quick Setup](#1-quick-setup)
2. [Privacy, Rights & Safety Guarantees](#2-privacy-rights--safety-guarantees)
3. [Recommended AI Research Workflow](#3-recommended-ai-research-workflow)
4. [Corpus Graph Tools Reference](#4-corpus-graph-tools-reference)
5. [MCP Resources & URI Templates](#5-mcp-resources--uri-templates)
6. [MCP Prompts](#6-mcp-prompts)
7. [Other Tool Families](#7-other-tool-families)
8. [Protocol Details & Troubleshooting](#8-protocol-details--troubleshooting)

---

## 1. Quick Setup

### Step 1: Build the `folio` CLI binary

```sh
dart pub get
dart compile exe packages/folio_tools/bin/folio.dart -o /usr/local/bin/folio
```

Install a few editions or import your own `.tf` / TEI / CoNLL-U corpora first:

```sh
folio get sblgnt lsj wlc bdb
# Or import a Text-Fabric corpus:
folio import path/to/N1904/tf/1.0.0 --id=n1904 --language=grc --licence=CC-BY-4.0
```

### Step 2: Register CrispFolio in your MCP client

Add CrispFolio to your MCP client configuration (for example Claude Desktop's `claude_desktop_config.json`, Cursor's `.cursor/mcp.json`, or VS Code's MCP settings):

```json
{
  "mcpServers": {
    "crispfolio": {
      "command": "/usr/local/bin/folio",
      "args": ["mcp"]
    }
  }
}
```

> **Library location:** `folio mcp` reads the same local library directory as the `folio` CLI (including any attached `.folio-layer` overlays and services configured via `folio services`). On desktop platforms, `.folio` and `.folio-layer` files are opened read-only via POSIX `mmap` for low memory overhead.

---

## 2. Privacy, Rights & Safety Guarantees

CrispFolio's MCP server is designed for scholarly accountability:

- **Local execution:** All text indexing, structural `GraphQuery` evaluation, aggregations, and dictionary lookups run locally on your machine.
- **Edition & licence provenance on every response:** Every tool response includes a `source` object (`id`, `title`, `licence`, `attribution`, `source`) plus an `overlays` array whenever stand-off `.folio-layer` annotations contributed to the result.
- **No secret leakage:** An assistant may invoke translation or documentation services you explicitly configured with `folio services`, but it can never read your API keys, view raw local filesystem paths in scope metadata, or add external endpoints.
- **Private history off by default:** Local search history is excluded from MCP responses unless explicitly opted in on `McpServer(allowPrivateHistory: true)`.
- **Store-mode licence gating:** When built or run in store-safe mode (`FOLIO_STORE_BUILD=true` or `McpServer(forStore: true)`), non-store-safe editions and stand-off overlays are automatically filtered out of tools and `resources/*`.
- **No-AI-use source guards:** Editions whose rights prohibit generative-AI processing (such as SuttaCentral/Bilara editions) automatically reject `document_corpus` calls with a remote LLM service while continuing to support offline deterministic tools.

---

## 3. Recommended AI Research Workflow

Local execution still returns results to the client. Check where the client sends excerpts and whether it requests approval for writes before working with restricted material.

For a first read-only exercise, install `sblgnt` in the CLI library and ask the assistant:

> In the installed SBL Greek New Testament, compare `lemma:λόγος` and `text=λόγος`. Check Matthew 5:32 and 5:37. Give the edition ID, query and annotation source. Distinguish passages from occurrences. If only a sample is available, say so. Do not edit the library or call a translation service.

Use `list_texts`, `search_text` and `read_passage` to inspect the evidence. Compare the output with the [browser observations](TRY_IT.md#4-greek-exact-spelling) after checking that the editions match.

When you ask an AI assistant a research question about an unfamiliar annotated corpus, the server's built-in instructions and prompts guide it through four verifiable steps:

1. **Discover installed texts:** Call `list_texts` (or inspect `resources/list`).
2. **Inspect the schema first:** Call `describe_corpus` (or read `folio://corpus/{id}/docs`) and `feature_values` to verify exact node types, overlapping hierarchies, edge names, and tag spellings—never guess tag names.
3. **Count and aggregate accurately:** Call `search_graph` with `count_only: "yes"` or `aggregate_graph` for exact corpus-wide totals and 2D cross-tabulations—never extrapolate counts from a truncated sample page.
4. **Quote with provenance:** Fetch paginated matches (`search_graph`), inspect specific nodes (`inspect_node`, `traverse_graph`), or read full passages (`read_passage`), citing the exact edition ID, reference, and licence (plus any overlay licences).

---

## 4. Corpus Graph Tools Reference

All nine Corpus Graph tools automatically load any attached `.folio-layer` overlays for the requested edition. See the [Corpus Graph Guide](CORPUS_GRAPH.md#3-graphquery-language-reference) for the complete `GraphQuery` template syntax.

### `describe_corpus`
Returns an offline schema profile of an installed edition: node types with slot statistics, empirical hierarchy overlap matrix (`nests`, `nested_in`, `identical`, `mutually_nested`, `overlaps_crossing`, `disjoint`), declared `otext` display formats (`textFormats`), feature/edge summaries, attested sample nodes, and execution-verified query recipes.

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Installed edition ID |
| `top` | integer | no | `10` | Most frequent values per feature (1–100) |
| `samples` | integer | no | `3` | Attested sample nodes per node type (0–20) |
| `format` | string | no | `"json"` | `"json"` or `"markdown"` |

### `list_features`
Lists every token layer, node feature, and directed edge feature with value type (`str` / `int`), coverage count, cardinality, and description.

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Installed edition ID |
| `kind` | string | no | `"all"` | Filter: `"all"`, `"token"`, `"node"`, or `"edge"` |

### `feature_values`
Returns the exact value frequency distribution and known scholarly tagset glosses (UD, ETCBC/BHSA, MACULA/Robinson, CAMeL/Quranic, Strong's) for any token, node, or directed edge feature.

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Installed edition ID |
| `feature` | string | yes | — | Node, token, or edge feature name (from `list_features`) |
| `type` | string | no | *(all)* | Optional node-type filter for node/token features (e.g. `"clause"`, `"word"`) |
| `limit` | integer | no | `30` | Maximum values to return (1–500) |

### `search_graph`
Executes a structural `GraphQuery` template across overlapping hierarchies, discontinuous spans, directed edges, and quantifiers (`/without/`, `/with/`, `/or/`). Supports single editions, comma-separated IDs, `"all"`, and named search scopes (`"scope:<name|facet-expr>"`).

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Edition ID, comma-separated IDs, `"all"`, or `"scope:<name\|facet-expr>"` |
| `query` | string | yes | — | `GraphQuery` template string |
| `count_only` | string | no | `"no"` | `"yes"` to return exact hit counts without listing matches |
| `dry_run` | string | no | `"no"` | `"yes"` to parse and validate syntax, node types, features, edges, and `fmt` without scanning |
| `offset` | integer | no | `0` | Matches to skip for pagination |
| `limit` | integer | no | `25` | Maximum matches per edition (1–500) |
| `format` | string | no | `"text"` | `"text"`, `"tsv"`, or `"json"` |
| `fmt` | string | no | *(surface text)* | Optional `otext` display format name (from `describe_corpus` `textFormats`) |

**Example JSON-RPC tool call:**

```json
{
  "jsonrpc": "2.0",
  "id": 7,
  "method": "tools/call",
  "params": {
    "name": "search_graph",
    "arguments": {
      "text": "n1904",
      "query": "v:verse\nc:clause discontinuous=true\n  w:word sp=verb tense=aorist\nc <> v",
      "count_only": "no",
      "limit": 10
    }
  }
}
```

### `inspect_node`
Returns full details for a single zero-based node ID (including `prev`/`next` sibling IDs, edges, and `levUp`/`levDown` contexts)—or, when `ref` is supplied instead of `node`, lists all graph nodes covering that passage or section reference.

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Installed edition ID |
| `node` | integer | no* | — | Zero-based node ID *(required unless `ref` is given)* |
| `ref` | string | no* | — | Passage or section reference (e.g. `"GEN.1.1"`, `"JHN 1:1"`) to list covering graph nodes |
| `type` | string | no | *(all)* | Optional node-type filter when inspecting by `ref` |
| `limit` | integer | no | `50` | Maximum nodes to return when inspecting by `ref` (1–500) |
| `context` | string | no | `"yes"` | `"yes"` to include `levUp`, `levDown`, and `prev`/`next` sibling IDs |
| `fmt` | string | no | *(surface text)* | Optional `otext` display format name (from `describe_corpus` `textFormats`) |

### `traverse_graph`
Walks topological neighborhoods, sequential siblings (`next`/`prev`), or named edges from a starting node.

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Installed edition ID |
| `node` | integer | yes | — | Zero-based starting node ID |
| `relation` | string | yes | — | `"levUp"`, `"levDown"`, `"overlapping"`, `"crossing"`, `"next"`, `"prev"`, or any edge feature name |
| `direction` | string | no | `"out"` | `"out"` or `"in"` (applies to edge features) |
| `type` | string | no | *(all)* | Optional target node-type filter (defaults to same type for `next`/`prev`) |
| `limit` | integer | no | `50` | Maximum related nodes to return (1–500) |
| `fmt` | string | no | *(surface text)* | Optional `otext` display format name (from `describe_corpus` `textFormats`) |

### `aggregate_graph`
Computes exact 1D frequency tables or 2D cross-tabulation matrices over `GraphQuery` matches without transferring every match over the wire.

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Installed edition ID |
| `query` | string | yes | — | `GraphQuery` template string |
| `group_by` | string | yes | — | Feature name, `"@ref"`, `"@section"`, or `"@type"` |
| `cross_by` | string | no | *(1D)* | Optional second feature for a 2D contingency matrix |
| `node_index` | integer | no | `0` | Zero-based query atom index for `group_by` |
| `cross_node_index` | integer | no | `node_index` | Zero-based query atom index for `cross_by` |
| `format` | string | no | `"text"` | `"text"`, `"tsv"`, `"csv"`, or `"json"` |

### `document_corpus`
Generates structured offline or opt-in LLM-enriched corpus documentation (with execution-verified recipes and explicit `ai-generated / unreviewed` tagging for AI prose).

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Installed edition ID |
| `service` | string | no | *(offline)* | Configured `folio services` name for opt-in LLM explanations |
| `format` | string | no | `"markdown"` | `"markdown"` or `"json"` |

### `list_graph_overlays`
Lists stand-off `.folio-layer` overlays attached to an edition with their separate licences and anchor metadata, or detaches one by ID. *(Marked as a state-changing tool: `readOnlyHint: false`.)*

| Argument | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `text` | string | yes | — | Installed edition ID |
| `remove` | string | no | — | Optional overlay ID to detach (leaves base edition unchanged) |

---

## 5. MCP Resources & URI Templates

MCP clients that support **Resources** can read corpus schemas, documentation, and feature distributions directly via `resources/list`, `resources/templates/list`, and `resources/read`:

| URI Template | MIME Type | Contents |
| --- | --- | --- |
| `folio://corpus/{id}/schema` | `application/json` | Measured `CorpusProfile` JSON (node types, overlap matrix, `textFormats`, feature/edge inventories, verified recipes, and overlay provenance) |
| `folio://corpus/{id}/docs` | `text/markdown` | Offline structured Markdown guide and verified `GraphQuery` recipes |
| `folio://corpus/{id}/features/{feature}` | `application/json` | Exact frequency distribution and tagset glosses for one node, token, or edge feature (including overlay features) |
| `folio://quran/reference-system` | `application/json` | Quranic divisions (114 suras, 30 juz, 7 manzil, 15 sajdah, 29 muqaṭṭaʿāt, 7 numbering systems), 16 canonical *qirāʾāt* readers, and tier-filtered IIIF landmark codices |

**Example `resources/read` request:**

```json
{
  "jsonrpc": "2.0",
  "id": 12,
  "method": "resources/read",
  "params": { "uri": "folio://corpus/n1904/features/tense" }
}
```

---

## 6. MCP Prompts

The server exposes reusable workflow templates via `prompts/list` and `prompts/get`:

| Prompt Name | Arguments | Purpose |
| --- | --- | --- |
| `explore_corpus` | `text` *(required)*, `question` *(optional)* | Guides the assistant through schema discovery, exact counting/aggregation, and verified quoting with provenance for a specific installed edition |
| `graph_query_guide` | *(none)* | Injects a compact `GraphQuery` template syntax cheat sheet (indentation, predicates, topological operators, edges, quantifiers) |
| `quran_verse_study` | `ref` *(required)* | Guides a complete scholarly Quranic dossier combining `quran` (bare *rasm* & weak roots), `tafsir` (authorities/*isnād*/*šawāhid*), `qiraat`, `quran_witnesses`, and `quran_parallels` |
| `cross_tradition_reception` | `ref` *(required)* | Guided 4-layer cross-lingual reception workflow (`intertext_discover`, `related_passages`, `semitic_cognates`, `tafsir`/`reuse`, `intertext_graph`) enforcing anti-parallelomania, orality, and dating-strata anachronism guardrails (see [INTERTEXT_RECEPTION.md](INTERTEXT_RECEPTION.md)) |

---

## 7. Other Tool Families

Beyond Corpus Graph tools, `folio mcp` exposes the installed CrispFolio command registry via `tools/list` with JSON Schema input definitions and tool annotations (`readOnlyHint`, `openWorldHint`), including:

- **Library & Reading:** `list_texts`, `text_quality`, `read_passage`, `compare_editions`, `read_interlinear`, `manage_standoff_alignments`, `read_commentary`, `find_works`, `browse_corpus`, `find_editions`, `author_edition_dossier`, `format_citation`
- **Search, Concordances & Corpus Linguistics:** `search_text` (exact, lemma, morphology, `NEAR/n`, TEI scoping, CQP), `extract_tei_elements`, `tei_cooccurrence_network`, `corpus_concordance`, `corpus_kwic_concordance`, `word_sketch`, `word_sketch_diff`, `word_thesaurus`, `corpus_keyness`, `corpus_dfm`, `corpus_textometry`, `corpus_ngrams`, `corpus_stylometry`, `corpus_cluster`, `corpus_rolling_stylometry`, `corpus_topic_model`, `corpus_authorship`, `corpus_grammar_profile`, `word_trends`, `corpus_diachronic`, `corpus_text_reuse`, `evaluate_text_reuse`, `adjudicate_annotations`, `corpus_intertext_network`, `suggest_research_hypotheses`, `corpus_citation_graph`, `search_by_meaning`
- **Reproducible Studies, Benchmarks, Background Jobs, Notebooks, Sidecar Indexes & Prosody:** `corpus_research` (versioned JSON study recipes & verification checks), `run_study_benchmark` (reproducible benchmark suite with expected-vs-observed parity, Wilson 95% CIs, split hygiene & timings), `reuse_budget_eval` (fixed-review-budget multi-stratum lexical/semantic/HNSW/hybrid/external reuse evaluation with side-by-side misses & competing sources), `study_scale` (multi-scale 100k/1M distinct-work indexing, peak RSS, separate first-hit vs. full-query p50/p95 latencies, and cancellation/restart table & review-key parity), `study_diff` (privacy- and rights-safe run-to-run diff omitting private notes & restricted passage text), `manage_study_jobs` (checkpointed background study jobs with shared IDs, cancellation, retry, resume & staleness invalidation), `research_notebook` (ordered narrative/command/passage notebooks with headless replay & sanitized public bundles), `manage_corpus_indexes` (persistent `.folio-cidx` / `.folio-ridx` / `.folio-ann` sidecars), `methods_appendix` (Zenodo-ready methods bundles), `prosody_overlay` (hexameter & Arabic *arūḍ* overlays)
- **Lexicons & Philosophical Terminology:** `look_up_lexicon`, `search_lexicon_lemmas`, `search_lexicon_senses`, `look_up_compact_lexicon`, `historical_dictionary`, `terminology_concordance`, `commentary_map`, `trace_reception`, `scholarly_identity`, `search_arabic_names`
- **Quranic Scholarship & Cross-Tradition Reception:** `quran`, `tafsir`, `qiraat`, `quran_witnesses`, `quran_parallels`, `quran_mutashabihat`, `quran_tajwid`, `quran_isnad`, `quran_research`, `semitic_cognates`, `intertext_discover`, `intertext_graph`, `related_passages` plus resources `folio://quran/reference-system` and `folio://intertext/semitic-lexicon` (see [QURAN_WORKBENCH.md](QURAN_WORKBENCH.md) and [INTERTEXT_RECEPTION.md](INTERTEXT_RECEPTION.md))
- **Textual Criticism & Publishing:** `critical_apparatus`, `edit_critical_apparatus`, `collate_witnesses`, `collate_multiple_witnesses`, `witness_stemma`, `stemma_diagnostics`, `witness_family`, `reconcile_shelfmarks`, `diplomatic_sync`, `publish_critical_edition`

See the [CLI & MCP Command Reference](CLI_REFERENCE.md) for every tool’s exact parameters and defaults, or call `tools/list` from your MCP client for live JSON schemas.

---

## 8. Protocol Details & Troubleshooting

- **Supported MCP protocol revisions:** `2025-11-25`, `2025-06-18`, `2025-03-26`, `2024-11-05`.
- **Progress & cancellation:** Long-running tools emit `notifications/progress` when the client supplies a `progressToken`, and honor `notifications/cancelled` to abort scans cleanly.
- **Serialized writes:** State-changing calls (such as `list_graph_overlays` with `remove`) execute sequentially so concurrent requests cannot clobber stored files.
- **Common errors:**
  - *Unknown node type or feature:* Call `describe_corpus` or `list_features` first—`search_graph` and `aggregate_graph` validate every node type, feature name, and edge name before execution and return the exact list of available names on mismatch.
  - *Edition not found:* Run `folio get <id>` or `folio import …` in the same user account/library path that `folio mcp` uses, then call `list_texts`.
  - *Overlay missing in store mode:* Tier B overlays (e.g. `CC-BY-SA-4.0`) are intentionally hidden when `FOLIO_STORE_BUILD=true` or `forStore: true` is active. Use a standard open build for Tier B overlays.
