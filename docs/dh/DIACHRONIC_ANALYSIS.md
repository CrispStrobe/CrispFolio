# Diachronic analysis

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Does an apparent change survive a different date boundary?** Record whether dates refer to composition, witnesses or publication. Compare 50-year and 100-year bins, then repeat after removing the most prolific author. Export the number of contributing works in each period. Leave intervals with no observations blank.

For this task the main CLI command is `folio diachronic` and the corresponding MCP tool is `corpus_diachronic`. Check [prerequisites and example IDs](README.md) before running the examples.

## Diachronic Corpus Explorer (`folio diachronic`)
Track words, lemmas, or CQP grammatical constructions across chronological bins without hiding missing centuries or fabricating dates for undated editions:

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `queries` *(required)* | — | Comma- or semicolon-separated words, lemmas, or CQP queries to track |
| `--bin_years` | `100` | Chronological bin width in years (`1`–`1000`) |
| `--from_year` / `--to_year` | *(auto)* | Optional inclusive start and end year filters (e.g., `1000` to `1500`) |
| `--language` / `--author` | *(all)* | Optional ISO language code or author/title substring filter |
| `--contrast_split` | *(none)* | Optional split year computing early (`<year`) vs. late (`>=year`) signed Dunning $G^2$ and Log Ratio |
| `--format` | `text` | `text`, `json`, `csv`, or publication-ready `svg` (with shaded empty gaps and 95% confidence error bars) |

Empty periods between dated works are rendered explicitly as chronological **gap bins**, undated texts are isolated and reported separately (never imputed), approximate dates (`c.`, `circa`, century spans) are flagged per bin, and every non-empty bin reports document-level 95% confidence intervals alongside clickable sample passages.

```sh
# Track vocabulary shift across centuries with an early-vs-late contrast at 1200
folio diachronic scope:latin --queries=ratio,gratia --bin_years=100 --contrast_split=1200

# Export publication-ready SVG chart (with shaded gaps & 95% CI error bars) or CSV table
folio diachronic scope:latin --queries='[pos="VERB" & morph="*Pass*"]' --bin_years=50 --format=svg > passive_shift.svg
folio diachronic scope:latin --queries=ratio,natura --from_year=1000 --to_year=1500 --format=csv > diachronic.csv
```
