# Concordances

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**What does the concordance leave out?** On the [Latin sample](../RESEARCH.md#try-a-complete-study), run `folio concordance lab-target lemma:puer --format=csv`. Look for *puer* in A.1 and *Puer* in B.1. Compare their right contexts. Use a fixed seed when sampling, and retain the full count alongside the selected lines.

For this task the main CLI command is `folio concordance` and the corresponding MCP tool is `corpus_kwic_concordance`. Check [prerequisites and example IDs](README.md) before running the examples.

## Sortable KWIC Concordance & Dispersion Barcode (`folio concordance`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `query` *(required)* | — | Plain word, phrase, `in:<tag>`, or full CQP query |
| `--sort` | `right1` | `document`, `node`, `left1`..`left3`, `right1`..`right3`, or `gdex` (good-example ranking) |
| `--window` | `5` | Context tokens on each side (`1`–`20`) |
| `--structure` / `--graph_node` | *(none)* | Optional TEI or CorpusGraph subcorpus filter |
| `--sample` / `--seed` | `0` / `42` | Deterministic random thinning (`0` = keep all hits) |
| `--breakdown` | *(none)* | Frequency breakdown of a context slot, e.g. `R1.pos` or `L1.lemma` |
| `--limit` | `50` | Maximum KWIC lines (`1`–`500`) |
| `--format` | `text` | `text`, `json`, `csv`, or `tsv` |

```sh
folio concordance scope:patristics 'in:quote lemma:deus' --sort=left1 --format=csv
folio concordance my-tb '[pos="VERB"]' --sort=gdex --sample=50 --seed=7 --breakdown=R1.pos
```
