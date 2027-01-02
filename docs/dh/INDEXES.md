# Indexes and background jobs

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Does the index describe this version of the corpus?** Choose a short query with known matches and compare indexed and direct results on identical editions. Check for changed overlays before rebuilding. Record the index kind and coverage. The clear command below removes caches and is unnecessary for a first comparison.

For this task the main CLI command is `folio index` and the corresponding MCP tool is `manage_corpus_indexes`. Check [prerequisites and example IDs](README.md) before running the examples.

For large libraries with dozens or hundreds of installed texts, CrispFolio can persist compact binary sidecar indexes under `<FOLIO_HOME>/indexes/` instead of re-scanning every `.folio` pack on every query. Each sidecar records every indexed pack’s **SHA-256 digest**, so subsequent runs incrementally index only new or modified packs and reuse unchanged ones automatically.

## Sidecar index formats
- **`corpus.folio-cidx` (Corpus Inverted Postings):** Delta-varint compressed multi-pack inverted postings across `lemma`, `word`, `pos`, `relation`, and **decomposed Universal Dependencies `feat.*` columns** (for example `feat.Case`, `feat.Voice`, `feat.Tense`, `feat.Number`, `feat.Gender`, `feat.Mood`). Enables fast conjunction queries such as `pos=VERB & feat.Voice=Pass` across your entire library.
- **`reuse_<feature>.folio-ridx` (Winnowing Shingles):** Persistent character $k$-gram (`--feature=char`) or token-shingle (`auto`, `spelling`, `lemma`, `surface`) index for fast text-reuse candidate retrieval.
- **`semantic.folio-ann` (HNSW Vector Index):** Pure-Dart Hierarchical Navigable Small World (HNSW) approximate nearest-neighbor graph over texts prepared with `folio prepare`, enabling sub-quadratic cross-lingual paraphrase matching.

## Parameters (`folio index` / MCP `manage_corpus_indexes`)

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

## Managing sidecar indexes & background workers in the Reader App
- **Corpus Sidecar Indexes dialog:** In **Text reuse**, tap the storage icon in the top toolbar to inspect `.folio-cidx` / `.folio-ridx` status and indexed UD `feat.*` columns, trigger an incremental **Build / Update**, run interactive `feat.*` queries (such as `pos=VERB & feat.Voice=Pass`), or **Clear** cached sidecars.
- **Background workers & cancellation:** Long-running workbench operations — such as corpus-wide **Text reuse** scans — run off the main UI thread (using native background isolates on desktop/mobile and cooperative chunked scheduling on Web/Wasm). While a scan is running, the Reader App displays a live progress bar with the current stage and percentage together with a **Cancel** button that terminates the background worker immediately.
