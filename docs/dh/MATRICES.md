# Document-feature matrices

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Which texts contribute to each feature?** Export unweighted counts before applying weights. Match row identifiers to document metadata, then hand-check a lemma in one row. An empty row calls for a coverage check. Preserve column names in the receiving program, especially when they contain Greek characters or query syntax.

For this task the main CLI command is `folio matrix` and the corresponding MCP tool is `corpus_dfm`. Check [prerequisites and example IDs](README.md) before running the examples.

## Document-Feature Matrix & R / Python Export (`folio matrix`)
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
