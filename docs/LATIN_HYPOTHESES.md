# Spelling hypotheses for Latin

For an unknown spelling, the reader still tries the established spelling
variants first. It then tries one historically documented substitution at a
single position. It can exchange `e` with `ae` or `oe`, `i` with `y`, or `ci`
with `ti` before a vowel. It can also add or remove initial `h`. The expanded
search accepts dictionary readings only if they agree on one folded lemma.
It retains the grammatical alternatives for that lemma, up to the existing
limit of eight readings. The ending model remains the fallback when the new
search finds zero or several lemmas. [Beeson, *A Primer of Medieval Latin*, introduction](https://liturgyscholar.ca/wp-content/uploads/2025/01/Beeson-Primer-of-Medieval-Latin-1925.pdf#page=21), [ALIM, Spelling of Medieval Latin Texts](https://en.alim.unisi.it/spelling-of-medieval-latin-texts/)

## Six-corpus comparison

Counts are token occurrences in the six [Latin pipeline corpora](LATIN_PIPELINE.md#measurements). The denominator for precision is the number of proposed tokens.
The diagnostic considers tokens with no ordinary lexical reading and at
least one relevant reference feature. A lemma hit requires any candidate to
match after Latin folding. A strict hit requires that same candidate to also
match all supplied values for case, gender, number, person, mood, voice and
tense.

| Corpus | Proposed before → after | Lemma hits before → after | Strict hits before → after |
|---|---:|---:|---:|
| ITTB | 154 → 157 | 150 → 151 | 107 → 107 |
| LLCT | 677 → 877 | 314 → 513 | 292 → 395 |
| Perseus | 35 → 40 | 23 → 23 | 11 → 11 |
| PROIEL | 15 → 16 | 6 → 6 | 4 → 4 |
| UDante | 215 → 322 | 152 → 254 | 125 → 220 |
| CIRCSE | 33 → 44 | 11 → 13 | 6 → 7 |
| Total | 1,129 → 1,456 | 656 → 960 | 545 → 744 |

LLCT lemma precision rose from 46.4% to 58.5%. Across all six corpora,
lemma precision rose from 58.1% to 65.9%, and strict precision rose from
48.3% to 51.1%. A paired token comparison found no lost proposals, lemma hits
or strict hits. The added proposals reduced lemma precision on ITTB, Perseus,
PROIEL and CIRCSE. Ordinary lexical and contextual scores were identical
across runs.

The substitutions come from the historical references above. The comparison
used no test labels to select rules or train the ending model. These corpora
have informed previous reader development, so the results are development
measurements. The expanded search skips proper-name readings, and it can
still confuse a typo or unrelated spelling with a dictionary form. Recovering
all features remains sensitive to differences between dictionary and treebank
analyses.

To reproduce, run the diagnostic for the five UD r2.14 test splits and the
CIRCSE split identified by its hash in the pipeline benchmark. Read
`unknownGuesses`, `unknownLemma` and `unknownMatch` under `strict/all`.
The baseline is revision `23b97300`.

```sh
dart tool/latin_diagnostic.dart "$UD"/la_*-ud-test.conllu "$CIRCSE"
```
