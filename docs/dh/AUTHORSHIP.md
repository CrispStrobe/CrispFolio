# Authorship verification

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**How often does the procedure reject a known author?** Withhold an entire known work and analyse it as disputed. Keep fragments of that work out of training and impostor sets. Repeat by author and genre. Report false rejections and the candidate pool before considering an anonymous text.

For this task the main CLI command is `folio authorship` and the corresponding MCP tool is `corpus_authorship`. Check [prerequisites and example IDs](README.md) before running the examples.

Investigate disputed, anonymous, or pseudepigraphic works and distinguish consistent stylistic preferences from single-chapter thematic bursts — matching **R `stylo::oppose`**, **R `stylo::imposters`**, and multi-MFW **Bootstrap Consensus Stylometry**:

- **Craig’s Zeta (`mode=zeta`):** Divides primary and secondary corpora into equal-sized token slices and scores every term by $\zeta = p_A - p_B \in [-1, +1]$ plus smoothed Log-Odds Zeta. Because Zeta counts *how many slices* contain a term rather than raw frequency, it resists single-chapter vocabulary spikes that distort raw keyness.
- **General Impostors (`mode=impostors`):** Runs deterministic random-subspace feature bagging (Koppel & Winter) comparing one disputed text against a candidate author’s works and a distractor pool of impostor texts. Reports a calibrated `0.0`–`1.0` verification score, an explicit **abstention / inconclusive zone** (default `0.35`–`0.65`), competing impostor win rates, and top discriminating style features.
- **Bootstrap Consensus Stylometry (`mode=consensus`):** Sweeps multiple MFW thresholds (for example `50,100,150,200,300`) with bootstrap feature resampling and flags whether the attributed author remains **stable** across vocabulary bands.

## Parameters (`folio authorship` / MCP `corpus_authorship`)

| Parameter | Default | Description |
|---|---|---|
| `mode` *(required)* | — | `zeta`, `impostors`, or `consensus` |
| `target` *(required)* | — | Disputed text ID (`impostors`/`consensus`) or primary corpus IDs/scope (`zeta`) |
| `candidates` *(required)* | — | Secondary corpus IDs (`zeta`), candidate author IDs (`impostors`), or `AuthorA=id1+id2,AuthorB=id3` / comma-separated IDs (`consensus`) |
| `--impostors` | *(all other texts)* | Comma-separated distractor text IDs for `impostors` mode |
| `--metric` | `cosine` | Distance metric (`impostors`/`consensus`): `cosine` (Würzburg Cosine Delta), `burrows` (Classic Delta), or `minmax` (Ruzicka) |
| `--feature` | `auto` | Feature unit: `auto`, `lemma`, `word`, `pos`, `morph`, `deprel`, `bigram`, or `trigram` |
| `--mfw` | `200` | Most-frequent features used in `impostors` mode (`5`–`5000`) |
| `--mfw_bands` | `50,100,150,200,300` | Comma-separated MFW thresholds swept in `consensus` mode |
| `--slice_tokens` | `200` | Equal slice size in tokens for `zeta` mode (automatically adapted with a disclosure note on short texts) |
| `--iterations` | `80` | Random-subspace iterations (`impostors`) or bootstrap draws per MFW band (`consensus`) |
| `--feature_fraction` | `0.5` | Fraction of MFW features sampled per `impostors` iteration (`0.15`–`1.0`) |
| `--low_threshold` | `0.35` | Lower score boundary below which `impostors` returns `likelyDifferentAuthor` |
| `--high_threshold` | `0.65` | Upper score boundary above which `impostors` returns `likelySameAuthor` (scores between `low_threshold` and `high_threshold` abstain as `inconclusive`) |
| `--limit` | `25` | Top preferred and avoided terms returned in `zeta` mode (`1`–`200`) |
| `--seed` | `42` | Deterministic RNG seed |
| `--format` | `text` | `text`, `markdown`, `csv`, or `json` |

## Example workflow

```sh
# 1. Find consistently preferred vs. avoided vocabulary across equal slices (Craig's Zeta)
folio authorship zeta thom aug --slice_tokens=250 --limit=20 --format=markdown

# 2. Test a disputed treatise against a candidate author and an impostor pool (General Impostors)
folio authorship impostors pseudo_work aquinas_1,aquinas_2 --impostors=albert,bonaventure,anselm,scotus --metric=cosine --mfw=200 --iterations=100 --format=markdown

# 3. Check attribution stability across MFW bands (Bootstrap Consensus)
folio authorship consensus pseudo_work "Aquinas=aquinas_1+aquinas_2,Albert=albert,Bonaventure=bonaventure" --mfw_bands=50,100,150,200,300 --iterations=40 --format=csv
```

In the Reader App, open **Statistics → Authorship** to switch between **Craig’s Zeta**, **General Impostors**, and **Bootstrap Consensus**, pick the contrast or candidate work, change the distance metric (`cosineDelta`, `burrowsDelta`, `minmax`), and copy the full Markdown report.
