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

## Score operating points (development/test split)

The new evaluation helpers check exact row identity and original token
coordinates, reject invalid matrix shapes and out-of-range scores, and abstain
on unknown (NaN) cells. They select an operating threshold on development
labels only, with at least 30 predictions. The minimum-AER choice and a
separate 80%-precision target (highest recall among qualifying candidates) are
reported on separate test labels. If no development candidate meets the
precision/support target the tool reports an abstention rather than a threshold.
These are empirical operating points, not probability calibration or a
guarantee on other texts.

### Historical Greek: raw folded statistical aligner

`tool/benchmark_ugarit_thresholds.dart` verifies the same immutable corpus
and licence as the earlier Ugarit run. Exact duplicate source or target
sentences are grouped transitively before the deterministic development/test
split; no rows are dropped. The model learns from all paired *texts*, not gold
links. The split holds out labels, not unseen text or entire works. The
experiment uses the existing HMM's raw scores with folded lexical tokens,
omitting punctuation from the learner but preserving its coordinate positions.
It deliberately does not use stemming, lemma layers, or the reader's
function-word attachment rules; compare it to its own fixed thresholds rather
than claiming an improvement to the full production reader.

```sh
dart run tool/benchmark_ugarit_thresholds.dart /tmp/ugarit-gold > /tmp/ugarit-thresholds.json
```

Held-out-label results from all 557 rows ([aggregate receipt](benchmarks/ugarit-threshold-operating-points.json)):

| Pair | Dev / test | Fixed .3 AER | Dev-selected threshold | Selected test AER | Selected precision | Selected recall |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| grc-en | 68 / 206 | 67.3% | 0.025 | 65.9% | 37.2% | 31.2% |
| grc-la | 25 / 75 | 50.7% | 0.7 | 50.5% | 49.5% | 49.4% |
| grc-pt | 48 / 135 | 65.4% | 0.1 | 62.9% | 39.8% | 34.4% |

Development-selected thresholds reduce test AER in all three pairs compared
with the same raw aligner at .3, but none of the development sweeps met the
80%-precision target with 30 predictions. The conservative operating point
therefore abstains in all three cases. These modest AER gains do not justify
raising confidence of classical links or changing production defaults.

### Modern multilingual: XL-WA and existing awesome-align model

[XL-WA (Martelli et al., 2023)](https://github.com/SapienzaNLP/XL-WA/tree/f5c9ea26daa4e53e5f3fa133a45e1bede1db816d)
provides professionally annotated development and test sets separate from
automatically generated training files. Its repository licence is
CC BY-NC-SA 4.0, Tier B; no text or individual annotations are reproduced in
this project. The tool verifies six input files and the licence by byte count
and SHA-256, records two identical duplicate Portuguese links (one per split)
and verifies no exact whitespace-normalized source or target sentence occurs
in both development and test for the same pair. It samples evenly spaced rows
without using link labels; by default 12 development and 24 test rows per pair.
No silver training files are used. Data overlap with upstream pretraining is
not exhaustively known, so this is a held-out *label and threshold-selection*
test, not a proof of model-training independence.

The existing [awesome-align-co GGUF](https://huggingface.co/cstr/awesome-align-co-GGUF/tree/6cba192511c60c3299235ea8767c23cc87efeb61)
(BSD-3-Clause per the source model, pinned 160,302,304 bytes, SHA-256
`865bdbfb569d5514fffe3c99fa9ea6b62d9707239431faa65f1938a346192109`)
runs on the local Dart word matcher, not a hosted API. Spanish, Italian and
Portuguese are experimental language pairs outside the current registered
reader support for this model. Model scores are not calibrated probabilities.
Test comparison includes a proportional baseline and a transductive
statistical learner on the same sampled test texts, without their link labels.
The three samples are small and from modern prose: do not infer Greek,
Latin, classical Arabic, or general translation accuracy from these results.

```sh
git clone https://github.com/SapienzaNLP/XL-WA.git /tmp/xlwa
git -C /tmp/xlwa checkout --detach f5c9ea26daa4e53e5f3fa133a45e1bede1db816d
# Supply the already installed, verified awesome-align-co-q8_0.gguf:
dart run tool/benchmark_xlwa.dart /tmp/xlwa /path/to/awesome-align-co-q8_0.gguf 12 24 > /tmp/xlwa-report.json
```

Held-out test results ([aggregate receipt](benchmarks/xlwa-model-operating-points.json)),
with 36 development and 72 test rows (108 model-evaluated sentences):

| Pair | Position F1 | Statistical F1 | Raw model .001 F1 | Dev-selected threshold | Selected test precision | Selected test recall | Selected test F1 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| en-es | 27.6% | 48.5% | 86.2% | 0.001 | 92.2% | 81.0% | 86.2% |
| en-it | 34.2% | 46.6% | 86.0% | 0.1 | 96.4% | 77.3% | 85.8% |
| en-pt | 41.8% | 59.3% | 87.1% | 0.01 | 91.8% | 82.8% | 87.1% |

All three development-selected points also meet the development 80%-precision
target with at least 30 predictions. The fixed .001 threshold is similarly
strong: the min-AER choice does not improve the test AER in every pair, and
for Italian it is slightly worse. No unknown score cells appeared in the
sample. No threshold is promoted as a general production default. The reader
shows the fixed-threshold raw neural evidence for the tested direction and
exact model digest when the softmax method is selected; it remains an explicit
experimental model outside its registered pairs. It does not assert reverse
direction, other methods, full reader-pipeline scores, or classical-language
performance.

### Candidate gold sets still held

- Arabic–English XL-WA development/test files require contacting the data
  provider. No access request or restricted copy was made. GALE requires
  LDC licensing. The Quranic Arabic Corpus's downloaded morphology is not
  independent translation-link gold; its grant also contains a no-change
  condition, so it is not an acquisition here.
- Latin–English Ugarit guidelines describe a manually aligned
  [Bellum Alexandrinum sample](https://ugarit.ialigner.com/guidelines/Latin-English.pdf).
  [Scaife ATLAS](https://atlas.perseus.tufts.edu/text-alignments/) lists 338
  alignment records for that title. The data-preparation repository's MIT
  software licence is not an explicit edition/annotation grant and the
  alignment JSON has no such metadata. Hold redistribution and do not assume
  these records comprise the guideline's full 559-sentence gold.
- The Perseus [Dynamic Lexicon](https://static.perseus.tufts.edu/lexicon/)
  offers CC BY-SA automatically aligned Greek/Latin texts. Useful candidate
  silver evidence, but not independent human gold.
- PhilBerta-WordAlignment's related experimentation repository uses Ugarit
  and New Testament data; training membership for a specific checkpoint must
  be established before calling any score on Ugarit independent. The
  Ugarit-derived Dragoman model explicitly used Ugarit gold in training.
