# Independent word-alignment evidence (ARI-06)

## Ugarit, verified 2026-12-29

The [gold standard](https://github.com/UgaritAlignment/Alignment-Gold-Standards/tree/71ecd92479ae7025a6d3a3b340edf14ffe148281)
is externally annotated, not generated from CrispFolio predictions. Cite
Palladino, Shamsian, Yousef, Wright, d’Orange Ferreira and dos Reis, *Translation
Alignment for Ancient Greek: Annotation Guidelines and Gold Standards*,
[JOHD 9 (2023), doi:10.5334/johd.131](https://doi.org/10.5334/johd.131);
datasets [Greek–English](https://doi.org/10.5281/zenodo.7362097),
[Greek–Latin](https://doi.org/10.5281/zenodo.7981085) and
[Greek–Portuguese](https://doi.org/10.5281/zenodo.7981097).
The pinned repository's README releases its data under CC BY-SA and its
licence file specifies 4.0. Treat the external annotations as Tier B. Underlying
text/translation rights were not audited edition by edition for distribution.
No gold text, annotation pairs, derived packs, HF uploads or store assets
are included; only code and aggregate, non-expressive results.

The local tool verifies all three JSON files and the licence file using exact
SHA-256 and byte counts in the [aggregate receipt](benchmarks/ugarit-word-alignment.json).
It refuses malformed, duplicate or out-of-range links and preserves original
zero-based whitespace-token coordinates, including punctuation. The complete
JSON arrays contain 557 rows (not their newline counts), 10,444 sure and
2,465 additional possible links. No held or dropped rows.

| Pair | Rows | Sure | Additional possible |
| --- | ---: | ---: | ---: |
| Greek–English | 274 | 6,036 | 1,388 |
| Greek–Latin | 100 | 1,380 | 213 |
| Greek–Portuguese | 183 | 3,028 | 864 |

Run locally from the CrispFolio root with the usual Dart workspace dependencies:

```sh
git clone https://github.com/UgaritAlignment/Alignment-Gold-Standards.git /tmp/ugarit-gold
git -C /tmp/ugarit-gold checkout --detach 71ecd92479ae7025a6d3a3b340edf14ffe148281
dart run tool/benchmark_ugarit.dart /tmp/ugarit-gold > /tmp/ugarit-report.json
```

The statistical aligner learns from the paired gold *texts*, not their links;
separately rerun with source and target swapped. This is a transductive word
alignment test (sentence pairings supplied), not held-out passage or semantic
alignment. No neural or external model was used. Models trained on Ugarit gold
cannot be evaluated on this corpus as independent test data.

## Results

AER = alignment error rate (lower is better). Precision accepts sure or
possible links; recall requires sure links; F1 is their harmonic mean. The
position baseline maps each lexical source token to the nearest proportional
target lexical token, ignoring punctuation for placement but retaining original
indices. The statistical rows use all proposed links, or only those with the
existing sure flag. Direction agreement takes the intersection or union of
independently learnt forward/reverse predictions, with reverse coordinates
flipped; sure intersection requires both directions' sure flags. The symmetrised
rows are reported once because their metric is invariant under reversal.
All methods returned at least one link for every row. The receipt includes
exact predicted, false (outside the union of sure and possible), and missed
sure link counts.

| Direction | Method | Precision | Recall | F1 | AER |
| --- | --- | ---: | ---: | ---: | ---: |
| grc-en | position | 21.1% | 15.0% | 17.5% | 82.2% |
| grc-en | statistical | 35.4% | 39.1% | 37.1% | 63.0% |
| grc-en | statistical-sure | 36.7% | 36.5% | 36.6% | 63.4% |
| en-grc | position | 20.3% | 20.3% | 20.3% | 79.7% |
| en-grc | statistical | 36.7% | 31.9% | 34.1% | 65.8% |
| en-grc | statistical-sure | 38.0% | 29.7% | 33.3% | 66.5% |
| grc-en | direction-intersection | 44.2% | 31.1% | 36.5% | 63.2% |
| grc-en | direction-union | 31.5% | 39.9% | 35.2% | 65.0% |
| grc-en | sure-intersection | 45.5% | 29.0% | 35.4% | 64.3% |
| grc-la | position | 31.2% | 36.5% | 33.7% | 66.4% |
| grc-la | statistical | 44.7% | 56.4% | 49.9% | 50.3% |
| grc-la | statistical-sure | 45.5% | 55.7% | 50.1% | 50.0% |
| la-grc | position | 32.7% | 35.4% | 34.0% | 66.1% |
| la-grc | statistical | 41.8% | 56.4% | 48.0% | 52.2% |
| la-grc | statistical-sure | 42.5% | 55.7% | 48.2% | 52.0% |
| grc-la | direction-intersection | 48.5% | 55.1% | 51.6% | 48.5% |
| grc-la | direction-union | 39.2% | 57.8% | 46.7% | 53.6% |
| grc-la | sure-intersection | 49.4% | 54.4% | 51.8% | 48.3% |
| grc-pt | position | 21.9% | 19.0% | 20.4% | 79.5% |
| grc-pt | statistical | 33.2% | 39.2% | 36.0% | 64.3% |
| grc-pt | statistical-sure | 33.7% | 36.8% | 35.2% | 64.9% |
| pt-grc | position | 22.2% | 22.1% | 22.1% | 77.9% |
| pt-grc | statistical | 32.7% | 34.1% | 33.4% | 66.6% |
| pt-grc | statistical-sure | 33.3% | 32.2% | 32.7% | 67.2% |
| grc-pt | direction-intersection | 40.7% | 33.3% | 36.6% | 63.2% |
| grc-pt | direction-union | 28.6% | 40.1% | 33.4% | 67.0% |
| grc-pt | sure-intersection | 41.5% | 31.4% | 35.7% | 64.0% |

## Implications and follow-up

Statistical F1 exceeds the proportional baseline in every direction. Two-way
agreement raises precision relative to either single direction (Greek–English
44.2%, Greek–Latin 48.5%, Greek–Portuguese 40.7%) at reduced recall in most
cases. The sure-in-both-directions subset has 45.5%, 49.4%, and 41.5% precision
respectively. This is **not** reliable enough to present as verified word
correspondences. Neither the binary sure flag nor direction agreement is a
calibrated probability. Intersection and union are evaluation alternatives,
not a new default in the reader.

Next: obtain external Latin–English and Arabic–English gold with explicit
annotation and text rights; collect separately reviewed semantic spans and
omission/no-link cases; compare candidate multilingual models on data excluded
from their training and evaluate confidence calibration before changing reader
defaults. Preserve edition boundaries and source coordinates. Keep benchmark
inputs outside GH/HF and the application until exact text redistribution
rights and tier obligations are cleared.
