# Research notebooks and scripts

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Can a colleague reproduce the sequence of decisions?** Start with a fixed set of editions and a query whose result you have checked. Record each exclusion before replay. Compare passage IDs and counts, then inspect the public export for private notes. Review executable scripts before running them. The [JSON recipe](../RESEARCH.md) has a narrower, read-only set of operations.

For this task the main CLI command is `folio notebook` and the corresponding MCP tool is `research_notebook`. Check [prerequisites and example IDs](README.md) before running the examples.

Automate multi-step analyses in a lightweight offline scripting language shared between the CLI (`folio run`, `folio shell`) and the Reader App’s **Workbench Console** (accessible via the `</>` icon on Statistics, Reuse, and Word Sketch pages).

## Language features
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

## Interactive Research Notebooks (`folio notebook`)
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

## Assisted Discovery & Research Hypotheses (`folio hypotheses`)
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
