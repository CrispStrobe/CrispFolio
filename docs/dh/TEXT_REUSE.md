# Text reuse and review

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Which known parallels does the retrieval method miss?** Begin with A.1 and R.1 in the [sample study](../RESEARCH.md#try-a-complete-study). Both contain *puer qui historias narrat*. Compare the highlighted boundaries against the original. Neither file identifies a quotation. Keep the marking as unknown. In a larger study, reserve a separate set of known pairs for evaluation.

For this task the main CLI command is `folio reuse` and the corresponding MCP tool is `corpus_text_reuse`. Check [prerequisites and example IDs](README.md) before running the examples.

Find verbatim borrowings, OCR-noisy character-level matches, rare-word and **Tesserae** literary/conceptual allusions (distance-penalized inverse-frequency + phonetic trigram echo + cross-lingual philosophical concept bridge), and dense semantic paraphrases (across texts prepared with `folio prepare`). Overlap-density community clustering prevents single-linkage transitive drift across unrelated spans, orders cluster witnesses chronologically, and optionally produces Passim-style multi-sequence consensus alignments, section-by-section borrowing heatmaps (CSV/SVG), and licence-screened AI triage prompts.

For Tesserae searches, `--anchor_profile=@profile.json` supplies a versioned set of anchor settings. Use it with `--mode=tesserae` and preserve the profile with the results. It overrides individual anchor settings.

## Parameters (`folio reuse` / MCP `corpus_text_reuse`)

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

## Evaluating Reuse Pipelines Against Gold Pairs (`folio eval-reuse`)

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

## Blinded Review, Inter-Annotator Agreement & Adjudication (`folio adjudicate`)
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
