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

## Classical extraction-method comparison (local model, Dec 29)

Reuse the same verified existing awesome-align-co GGUF (model digest and
revision above); `WordMatcher.judgeMethods` amortizes encoding one sentence
pair over all seven matching methods, yielding the same single-method results
and preserving unread-cell NaNs. Softmax, entmax15, intersection (mutual
argmax), itermax, maximum-weight bipartite matching (mwmf), forward and reverse
argmax use the same subword vectors here. Neither this model nor the extraction
rules are retrained. This is a decoder comparison on mBERT, **not** an independent
multilingual E5 encoder comparison.

### Ugarit (Greek–English/Latin/Portuguese)
Take 12 development and 24 test rows evenly spaced within the previously
verified, duplicate-grouped partitions of each language pair, for 108 model
evaluations. Select method and minimum-AER operating point on development
labels before evaluating test scores; also test the fixed .001 softmax rule.
All seven methods use the same 10-threshold grid and min. 30 development
predictions. Pure statistical comparison uses only the same 24 test texts,
not the full 557-row corpus from above; this can reduce statistical support.

Two JIT attempts were killed by the local resource limit and yielded no
final receipts. AOT compilation and serial per-pair execution completed every
sampled row without an unknown score cell. The three reports were combined
without changing their identical input/model metadata or per-pair results.

```sh
dart compile exe tool/benchmark_ugarit_models.dart -o /tmp/ugarit-models
for pair in en la pt; do
  /tmp/ugarit-models /tmp/ugarit-gold /path/to/awesome-align-co-q8_0.gguf 12 24 "$pair" > "/tmp/ugarit-$pair.json"
done
```

[Aggregate receipt](benchmarks/ugarit-neural-extraction.json):

| Pair | Statistical AER | Fixed softmax .001 AER | Dev-selected method / threshold | Held-out precision | Held-out recall | Held-out AER |
| --- | ---: | ---: | --- | ---: | ---: | ---: |
| grc-en | 80.4% | 65.2% | mwmf / .7 | 30.5% | 39.0% | 65.9% |
| grc-la | 60.2% | 42.7% | inter / .7 | 59.3% | 54.7% | 43.0% |
| grc-pt | 80.0% | 65.9% | itermax / .7 | 35.5% | 33.7% | 65.4% |

The neural model improves on the sampled transductive statistical baseline.
Choosing a different decoder on development does not reliably beat fixed
softmax on these small held-out samples. Not one of the tested methods meets
the 80% precision target with 30 development proposals for any pair.
The existing reader support flags, default matching method, link confidence
flags and thresholds remain unchanged. No model-training overlap audit
was exhaustive; these are neither new trained-independent gold nor
validated sentence-level alignment.

### New Latin–English external reference: Alpheios Propertius

Found two published alignment examples for *Elegies* 1.1 and 1.2 with P. J. F.
Gantillon's 1884 English translation. [Poem 1](https://www.alpheios.net/alpheios-texts/Perseus.text.1999.02.0066/book1_poem1.html)
and [poem 2](https://www.alpheios.net/alpheios-texts/Perseus.text.1999.02.0066/book1_poem2.html)
both identify the edition and link to [CC BY-NC-SA 3.0 United States](https://creativecommons.org/licenses/by-nc-sa/3.0/us/).
The exact jurisdictional grant is not the SPDX unported 3.0 licence.
CrispFolio recognizes `LicenseRef-CC-BY-NC-SA-3.0-US` as Tier B only with
non-commercial and share-alike restrictions; no store packaging. We do not use it for training.
This is a noncommercial local benchmark, not an acquisition/publication.
The Alpheios page describes these as alignment examples; whether a human
adjudicated every word is not independently established. They are an external
editorial reference, **not** fully reviewed scholarly gold.

`prepare_alpheios_alignment.py` verifies both HTML payloads (280,560 total
bytes), their exact licence links, legacy `nrefs` and corresponding selector
ID sets. Legacy bare-ID lists only pass if their sets match the source's
explicit legacy references. Neither punctuation nor synthetic links are
introduced: coordinates are the original lexical span order within each
source segment. It records ten repeated legacy references, 37 bare selector
references and two duplicate target token IDs; two affected poem 1 segments
(s7, s9) are withheld rather than selecting a duplicate. Of 33 segments,
31 remain, with 636 reciprocal links (sure-reference proxy) and nine one-way
links (possible-reference proxy). These proxies are based on the published
two-way markup, not an independent judgment of correctness. Separate poem
1 (16 segments) for threshold selection and poem 2 (15) for held-out
evaluation; verify no exact source or target segment occurs in both. The
statistical raw learner uses both sets of paired texts without their links.
The source pages and the local converter output have exact SHA-256 receipts.
No text or individual links are committed, and the two partial poems are
not offered as a complete reader edition.

```sh
# Download the two exact licensed HTML pages to a local scratch directory.
python tool/prepare_alpheios_alignment.py /tmp/alpheios /tmp/alpheios-local.json > /tmp/alpheios-audit.json
dart compile exe tool/benchmark_alpheios_alignment.dart -o /tmp/alpheios-bench
/tmp/alpheios-bench /tmp/alpheios-local.json /path/to/awesome-align-co-q8_0.gguf > /tmp/alpheios-report.json
```

[Aggregate receipt with page audit](benchmarks/alpheios-propertius-alignment.json):

| Method | Held-out precision | Held-out recall | AER |
| --- | ---: | ---: | ---: |
| Position | 22.7% | 14.2% | 82.5% |
| Existing statistical, all links | 22.6% | 23.2% | 77.1% |
| Folded raw statistical, dev-chosen .001 | 23.1% | 23.5% | 76.7% |
| Softmax .001 (dev-chosen method) | 62.4% | 38.7% | 52.2% |
| Inter, dev-chosen .7 | 71.9% | 35.2% | 52.7% |
| Mwmf, dev-chosen .7 | 47.3% | 50.0% | 51.4% |

The neural model does better than the statistical baselines, but no
development threshold/method meets the 80%-precision target and the samples
are limited to one historical verse translation. Do not extrapolate to Latin
scholastic prose, Arabic, or full application links. Evidence is aggregate;
no automatic supported-pair or confidence changes.

The additional candidate search did not clear comparable Arabic–English
word-level gold: Alpheios lists an English–Arabic *P.Tebt.* example, but its
old Perseids viewer could not be reached via the available lookup and its
record-level grant/coordinates are unverified. Clear-Bible/Alignments is
already used by the reader for existing biblical links; it is not a newly
found independent Arabic/Latin word benchmark. Jisr-WordAlign's evaluation
labels are LLM-adjudicated, not human gold; its card explicitly notes large
label disagreement, and the referenced gold set was not shown as openly
downloadable. The grosenthal Latin–English corpus describes transformed
copyrighted English Loeb translations, so its MIT dataset label alone does
not clear the affected editions; also its labels are sentence pairs rather
than word-level links. Keep those data out of the reader/dataset pending
rights and annotation verification. Next seek independent Arabic–English
human word links and a larger, adjudicated Latin–English prose set; compare
separately licensed multilingual encoders and human-reviewed semantic spans.

## E5 contextual-word comparison and sentence retrieval (Dec 29)

The already registered multilingual E5-small Q8_0 encoder
([immutable model](https://huggingface.co/cstr/multilingual-e5-small-GGUF/resolve/178420da727e544c2689e89b6648b205ad176eda/multilingual-e5-small-q8_0.gguf))
has 131,624,960 bytes and SHA-256
`0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8`.
Its immutable README declares MIT (base model intfloat/multilingual-e5-small);
the registry already pins the same digest. No model file is added to the
repository. `--encoder=e5-small` on both classical extraction CLIs selects
that exact file; default awesome-align behavior remains unchanged.

[Aggregate extraction receipt](benchmarks/e5-small-classical-extraction.json):
the same 108 Ugarit and 31 Propertius segments, same development/test samples,
seven extraction methods, and unchanged dev-only threshold grid. E5 word
scores use final-layer contextual token vectors, **not** pooled sentence
embeddings. Method/threshold combinations were selected independently on
development by minimum AER (at least 30 predictions), not on test.

| Pair | Awesome-align dev-selected test AER | E5 dev-selected test AER | E5 precision / recall |
| --- | ---: | ---: | ---: |
| grc–en | 65.9% | 76.5% | 38.6% / 16.8% |
| grc–la | 43.0% | 58.3% | 41.0% / 42.5% |
| grc–pt | 65.4% | 79.5% | 15.8% / 30.7% |
| la–en (Propertius reference proxy) | 52.2% | 62.2% | 37.6% / 38.1% |

E5 is not a replacement for the alignment-trained encoder on these data.
However, for the Propertius reference proxy, dev-selected entmax15/.5
reached 82.1% precision on 39 development links and 84.6% precision
on 39 held-out links (10.6% held-out recall). Dev-selected softmax/.3
fell from 83.3% to 71.4% precision. The entmax result is a narrow
precision-oriented prospect, with severe abstention, on one verse
translation whose reciprocal markup is only a reference proxy.
An observed precision gate is not calibrated confidence across editions.

The new offline agreement evaluator compares two prespecified options:
both encoders' fixed mutual-best cosine rule (inter/.7), and each encoder's
individually development-selected minimum-AER rule. Report intersection
and union independently, and select an intersection as a candidate only if
its development precision is at least 80% with at least 30 predictions.
These are experimental proposals, not adjudicated word links.

[Aggregate agreement receipt](benchmarks/classical-encoder-agreement.json)
(fixed mutual-best intersection on both models):

| Pair | Development precision (links) | Held-out precision (links) | Held-out recall | Dev gate |
| --- | ---: | ---: | ---: | --- |
| grc–en | 85.2% (27) | 82.3% (62) | 8.3% | Insufficient support |
| grc–la | 81.2% (48) | 80.9% (110) | 26.9% | Pass |
| grc–pt | 45.0% (20) | 75.0% (56) | 9.8% | Fail |
| la–en (Propertius proxy) | 95.5% (66) | 94.2% (52) | 15.5% | Pass |

When the alternatives are compared solely on dev, the individual
dev-min-AER intersection is selected for Propertius (87.6% dev precision
on 113 links, 87.6% held-out precision on 89 links, 24.8% held-out recall);
fixed mutual-best remains selected for Greek–Latin. No choice for the
other two pairs. Even these qualified pilots cannot establish a calibrated
production threshold for independent prose, different editions, or
every token. The union increases coverage but reduces precision.

The pooled E5 retrieval experiment uses the reader's symmetric query
prompt, evaluates both directions, and ranks against all unique target
segments in each split, without relying on candidate order/position.
Exact repeated query strings admit all their corresponding reference
translations. Incorrect ties are pessimistic; zero margins abstain.
A development margin gate requires at least 90% observed precision and
eight accepted queries. The length-only baseline uses the development
median log token-count ratio. This tests selection among already segmented
reference translations, not the discovery of exact sentence boundaries in
a work. It does not validate any particular reader projection.

[Aggregate retrieval receipt](benchmarks/classical-semantic-retrieval.json)
for the Ugarit, Propertius and new Latin prose references, zero texts truncated:

| Pair | E5 forward correct/queries | Length-only | E5 reverse correct/queries | Length-only |
| --- | ---: | ---: | ---: | ---: |
| grc–en | 16/24 | 4/24 | 20/24 | 5/24 |
| grc–la | 17/24 | 0/24 | 22/24 | 1/24 |
| grc–pt | 8/23 | 5/23 | 12/24 | 5/24 |
| la–en (Propertius) | 11/15 | 4/15 | 10/15 | 3/15 |
| la–en (Bellum Alexandrinum) | 41/48 | 10/48 | 44/48 | 10/48 |

The Greek–English reverse development margin .005 retained 15/24 held-out
queries, all 15 correct. In Greek–Latin the development-selected zero
margin accepted all 24 queries in each direction, but forward precision
fell to 70.8% (reverse 91.7%). Propertius's .005 accepted 11/15 forward
(9 correct) and 13/15 reverse (10 correct). No qualifying development
margin in either Greek–Portuguese direction or Greek–English forward.
These small samples, even the 15/15 observation, do not justify promoting
the margin into the reader without broader independent evidence.

### New Latin prose editorial reference

The [LDLT Bellum Alexandrinum source repository](https://github.com/Library-of-Digital-Latin-Texts/balex/tree/0e6ee82976a6ffeff41b5515594826719bfdfb0f)
contains the edition (`ldlt-balex.xml`) and Cynthia Damon et al.'s English
translation (`translation.xml`, not the obsolete README filename). Both
TEI headers explicitly grant CC BY-SA 4.0, Tier B. This is a different
immutable revision from the existing reader's Latin-only LDLT entry.
No reader pin is changed here. The translation is a good candidate for
a later verified Tier B reader acquisition; do not infer a grant for the
separate ATLAS links or the 559-sentence Ugarit word-alignment example.

[Editorial segment audit](benchmarks/balex-editorial-segment-audit.json):
338 Latin and 337 English numbered segments. Hold all of paragraphs 3, 62
and 78 because their numbered segment sets differ, not just individual
missing addresses. Exclude gap-bearing selected readings and one apparatus
without a unique lemma. The parser chooses the lemma, excludes notes,
variant readings and surplus material, retains supplied readings, and
rejects unknown reading structures. It yields 320 paired editorial
references (174 from paragraphs 1–39, 146 from 40–78); exact source/target
duplicates across the split would be held. The local JSON contains no
word links and is not committed. These are editorial-reference proxies for
retrieval, not independently adjudicated sentence gold.

An actual deterministic run sampled 24 development and 48 held-out pairs,
encoding 144 distinct strings without truncation. The forward .005 margin
selected on development retained 42/48 held-out queries, 41 correct (97.6%
precision, 87.5% coverage). The reverse development zero-margin rule retained
48/48, 44 correct (91.7%). Unlike word alignment this compares competing
editorial segments, not exact translation spans. It is encouraging prose
evidence on one work, not a general calibration or a reader default.

```sh
python tool/prepare_balex_retrieval.py /tmp/balex /tmp/balex-local.json
dart compile exe tool/benchmark_classical_retrieval.dart -o /tmp/balex-retrieval
/tmp/balex-retrieval balex /tmp/balex-local.json en /path/to/e5-small-q8_0.gguf
```

### Full-census Latin prose retrieval stress test

The [aggregate receipt](benchmarks/balex-full-pool-retrieval.json) uses the
same verified model and editorial source, all 174 development and 146 test
pairs, and ranks against every distinct target in the relevant split.
All 640 distinct inputs were encoded without truncation. No ordering
or paragraph-distance information enters the rank.

| Direction | Top-1 correct | Length only | Dev margin | Correct/accepted | Coverage |
| --- | ---: | ---: | ---: | ---: | ---: |
| Latin → English | 127/146 | 7/146 | .01 | 105/106 (99.1%) | 72.6% |
| English → Latin | 129/146 | 6/146 | .005 | 116/120 (96.7%) | 82.2% |

The earlier pilot margins (.005 forward, zero reverse) are frozen for a
second evaluation. On the full pool the forward gate retains 117/121
correct (96.7% precision, 82.9% coverage); reverse retains 129/146.
Of the 98 test query strings absent from the previous 48-pair pilot,
forward has 89/98 top-1 and the frozen margin accepts 82, 80 correct
(97.6% precision, 83.7% coverage). Reverse has 88/98 correct and the
zero margin accepts all 98. These subset ranks still use the full
146-target pool, not a smaller subset reranking. All results share
one work and editorial segmentation, so neither the larger census
nor held-out-within-work queries establish cross-work generalization.

```sh
/tmp/balex-retrieval balex /tmp/balex-local.json en /path/to/e5-small-q8_0.gguf --full-balex
```

The previous pilot remains intact. No reader thresholds, model defaults,
training data, or published corpus files changed.

### Repacked editorial-region alignment and missing-content stress

[Statistical TextMatcher receipt](benchmarks/balex-span-statistical.json).
A central contiguous 32-row window in each distinct LDLT development/test
partition was repacked in differently sized paragraphs (three Latin vs
four English editorial segments per paragraph; no shared reference IDs).
Token text and following punctuation are retained, original leading
punctuation is not retained. The omission scenario independently drops
row indices congruent to 3 (Latin) or 7 (English) modulo 11. No thresholds
were adjusted. Gold regions are the token intervals of the retained
editorial addresses, not word gold. Rectangle intersection area measures
the overlap of proposed and reference regions; it does not assert that
all words within each rectangle translate each other. Exact spans are
reported separately.

| Scenario | Dev region F1 | Test region F1 | Test exact spans |
| --- | ---: | ---: | ---: |
| Intact, regrouped | 86.4% | 75.8% | 8/32 |
| Asymmetric omissions | 55.5% | 63.8% | 3/26 |

The statistical matcher marked all four cases reliable. In the held-out
omission scenario 33/60 unmatched source tokens and 86/211 unmatched
target tokens were nonetheless included in predicted regions. The
existing trust label is therefore not a sufficient omission detector.
Keep the estimated navigation spans separate from reviewed equivalence
and develop calibrated gap/abstention feedback rather than interpreting
this label as a probability. The full model-enabled run was killed by
memory pressure, including a bounded-window retry; no semantic-span
performance is claimed. Reuse the local diagnostic vector cache when
landed, to separate model inference from scoring.

```sh
dart compile exe tool/benchmark_balex_spans.dart -o /tmp/balex-spans
/tmp/balex-spans /tmp/balex-local.json - test gaps
# Replace "-" with the verified E5 model path to evaluate semantic guidance.
```

### Cross-work transfer: Cicero's De amicitia

The [Perseus Latin repository](https://github.com/PerseusDL/canonical-latinLit/tree/b90cd90b1721c76bbf692540a9d006a2373c1e8a/data/phi0474/phi052)
contains the Falconer 1923 printing (1927 reprint), CTS versions
`perseus-lat2` and `perseus-eng2`. Both source TEI licences explicitly
grant CC BY-SA 4.0 (Tier B). The [source audit](benchmarks/cicero-section-source-audit.json)
pins their exact revision and SHA-256 digests and verifies 104 ordered
sections in both editions. Notes, printed speaker labels, milestone
markers and bibliographic annotations are excluded; unknown tags,
mismatched or missing sections and changed licences fail closed.
Address correspondence is not independently annotated sentence or word
gold. No text is published by this benchmark.

The [cross-work receipt](benchmarks/cicero-frozen-margin-retrieval.json)
uses a deterministic 48-section sample, the same verified E5 model and
both frozen previously published Balex margin pairs. No Cicero material
selects a threshold. Length ratio is estimated from Balex development
only. Nine of 96 unique inputs exceeded 256 model tokens and were
truncated; this is a material limitation in longer section retrieval.

| Method | Latin → English | English → Latin |
| --- | ---: | ---: |
| E5 unfiltered top-1 | 29/48 | 39/48 |
| Length only | 4/48 | 4/48 |
| Frozen prior pilot margin, correct/accepted | 27/33 | 39/48 |
| Frozen full-census margin, correct/accepted | 23/25 | 33/33 |

The full-census margins retain 52.1% and 68.8% coverage respectively;
the reverse 33/33 observation is not a universal 100% accuracy claim.
This is meaningful different-work/translator evidence, but section
length and genre vary. Next compare pooled nontruncating windows against
the same frozen thresholds, then independently reviewed spans and wider
classical/Arabic prose; do not promote defaults yet.

```sh
python tool/prepare_cicero_retrieval.py /tmp/cicero /tmp/cicero-local.json
dart compile exe tool/benchmark_cicero_retrieval.dart -o /tmp/cicero-retrieval
/tmp/cicero-retrieval /tmp/cicero-local.json /tmp/balex-local.json /path/to/e5-small-q8_0.gguf
```

Further open-philology candidates are promising but not cleared for
redistribution: the [Perseids alignment prototypes](https://pubs.perseids.org/alignment-prototypes/)
list Bodin's Latin/French/English alignment, Aristotle's Greek/Arabic
Poetics (Bekker 1837 and Badawī 1953), and Hafez's Persian/Clarke English
alignment. Their public prototype HTML lacks an explicit annotation
grant; the Hafez edition and alignment metadata must each be established.
Scaife ATLAS lists 1,470 Hafez English word-alignment records and separate
German links, but its data-preparation software grant alone is not
sufficient for those annotations. Alpheios's *Herodotus* English–Arabic
excerpt and *P.Tebt.* example still point to unavailable old viewers;
GALE Arabic–English requires LDC access. Do not copy these held alignments
or treat generated/LLM-adjudicated Arabic links as human gold.

## Reciprocal semantic retrieval with missing candidates (Dec 29)

This separate diagnostic tests cross-domain similarity local scaling (CSLS,
two times cosine minus the mean of each side's ten nearest candidates) and a
unique mutual-top-one policy. No positions, source ordinal, word links or
candidate labels enter the score. Tied top destinations are ambiguous even
if all are correct. Both directions use the same score matrix; only unique
reciprocal matches qualify as mutual. The development operating-point search
considers cosine/CSLS, reciprocal or unrestricted, and a fixed gap grid,
requires 90% observed precision and at least 30 accepted development queries,
then maximizes accepted count and precision, with stable ties. It has no access
to test labels. All observations, including abstentions, enter the denominator.

### Parallel Universal Dependencies: Arabic, German and English

The [source audit](benchmarks/pud-retrieval-source-audit.json) freezes the
three edition-specific repository revisions, README, licence and CoNLL-U
digests. The Arabic, German and English PUD editions explicitly grant
CC BY-SA 3.0 including their text. Cite the Universal Dependencies PUD
treebanks, the CoNLL 2017 shared task, and the contributors in the pinned
READMEs. The references are translated news and Wikipedia segments, not
classical prose, not word gold, and upstream model pretraining overlap is
unknown. They are Tier B and no source text or vectors are committed.

All three editions have exactly 1,000 identical segment IDs, with 397
document-ID groups confirmed against their actual new-document markers.
The deterministic split partitions whole documents by genre and hashed ID:
133 development groups and 264 test groups. One segment is sampled from each
of 60 development and 120 test documents (half news and half Wikipedia).
There were no cross-split exact text duplicates in any of the three languages.
The 180 sample refs and input hashes are retained, but not the texts.

The local E5-small run encodes 540 distinct texts without truncation. All
six directions rank against the complete respective 120-candidate test pool
([aggregate receipt](benchmarks/pud-mutual-retrieval.json)).

| Direction | Length only | Cosine top-1 | CSLS top-1 |
| --- | ---: | ---: | ---: |
| Arabic → German | 1/120 | 117/120 | 120/120 |
| German → Arabic | 0/120 | 118/120 | 119/120 |
| Arabic → English | 2/120 | 118/120 | 120/120 |
| English → Arabic | 1/120 | 119/120 | 120/120 |
| German → English | 1/120 | 120/120 | 120/120 |
| English → German | 2/120 | 120/120 | 120/120 |

This is a closed candidate set containing the correct translation for every
query. For an open-set stress test, remove every fifth unique candidate in
the prespecified sample order, preserving the queries. In each direction
24/120 test queries have no correct destination, and 12/60 dev queries have
no correct destination. These are controlled synthetic omissions, not an
independent annotation of omissions in real texts. Rank zero means no
available true reference and contributes zero to MRR; accepting such a query
is a false acceptance. Recompute neighborhood densities and reciprocity on
the actual surviving pool.

| Direction | Closed-set chosen rule: absent accepted | Fixed reciprocal CSLS: present correct/accepted | Absent accepted |
| --- | ---: | ---: | ---: |
| Arabic → German | 24/24 | 95/95 | 0/24 |
| German → Arabic | 24/24 | 95/95 | 0/24 |
| Arabic → English | 24/24 | 96/96 | 0/24 |
| English → Arabic | 24/24 | 96/96 | 0/24 |
| German → English | 24/24 | 96/96 | 0/24 |
| English → German | 24/24 | 96/96 | 0/24 |

There are 96 available true matches in every direction. With the separately
development-selected omission margin, the coverage-oriented choice still
accepts 6–14 false missing-target proposals on test, and two directions
fall below 90% precision. The fixed reciprocal rule is a prespecified
comparator, **not** a new production default chosen from this test. In future,
freeze a policy that limits missing-target false acceptance on development and
test on untouched documents and independent classical works. A 100%-precision
closed-pool result does not guarantee safe scrolling when an edition omits text.

### Historical Latin prose transfer

Apply the same prespecified scoring and omission protocol to the previously
audited CC BY-SA 4.0 LDLT *Bellum Alexandrinum* reference, taking 60 evenly
spaced rows from the 174 development references and 120 from the 146 test
references. The partitions still separate paragraphs 1–39 from 40–78.
All 360 strings encoded without truncation. This is a new candidate-pool
protocol on previously studied editorial material, not a new independent
work ([aggregate receipt](benchmarks/balex-mutual-retrieval.json)).

| Direction | Length only | Cosine top-1 | CSLS top-1 | Reciprocal CSLS, omitted pool correct/accepted | Missing targets falsely accepted |
| --- | ---: | ---: | ---: | ---: | ---: |
| Latin → English | 6/120 | 107/120 | 111/120 | 92/93 (98.9%) | 1/24 |
| English → Latin | 5/120 | 107/120 | 112/120 | 89/91 (97.8%) | 2/24 |

The fixed reciprocal CSLS comparator therefore recovers 92/96 and 89/96
available references, with one and two false missing-target proposals.
The closed-set dev-selected CSLS rule accepts all missing targets and
retrieves only 92/120 correctly in either direction when omissions are added.
The omission-specific, coverage-maximizing dev choices still accept nine of
24 missing destinations in each direction and yield 85/94 and 89/99 correct
(90.4% and 89.9%). This is a limitation of optimizing aggregate acceptance
without a separate omission-specific guard. Do not select thresholds after
looking at these test numbers; a follow-up must freeze the risk objective
and validate on previously unexamined works or samples. The real reader
also needs reliable paragraph segmentation and omission adjudication.

For reproduction, use the PUD files at the exact source-audit revisions:
save each CoNLL-U as `ar.conllu`, `de.conllu`, or `en.conllu`, and the
corresponding `README.md` and `LICENSE.txt` as
`ar.README.md`, `ar.LICENSE.txt` etc. The converter verifies every byte,
every document marker and the declared grant. The encoder and scorer can
run as separate local processes on memory-constrained machines; the local
vector cache binds model/input digests, the prompt and the ordered text
sequence, rejects incomplete/stale records, and contains no raw text. Its
hash in the result records the actual scoring input, not a guarantee of
execution authenticity. Keep the local vectors and text out of Git/HF.

```sh
python tool/prepare_pud_retrieval.py /tmp/pud-sources /tmp/pud-local.json
dart compile exe tool/benchmark_mutual_retrieval.dart -o /tmp/mutual-retrieval
/tmp/mutual-retrieval pud /tmp/pud-local.json /path/to/e5-small-q8_0.gguf --encode-out=/tmp/pud-vectors.jsonl
/tmp/mutual-retrieval pud /tmp/pud-local.json /tmp/pud-vectors.jsonl --vectors > /tmp/pud-receipt.json
/tmp/mutual-retrieval balex /tmp/balex-local.json /path/to/e5-small-q8_0.gguf --encode-out=/tmp/balex-vectors.jsonl
/tmp/mutual-retrieval balex /tmp/balex-local.json /tmp/balex-vectors.jsonl --vectors > /tmp/balex-receipt.json
```

All benchmark code is offline and no production defaults, reader pins,
word-alignment layers, assets or publisher workflows are changed.

### Frozen omission-risk objective: untouched PUD documents

The initial pilot suggested explicitly penalizing acceptance when the true
translation is absent. Before encoding any new validation material, froze
the local selection rule: at least 30 accepted development queries, at
least 90% observed precision, at most 5% acceptance among missing-target
development queries; maximize **correct** proposals, then precision, then
reciprocity, with a stable grid order. The 12 development omissions mean
that the 5% constraint permits zero false missing-target proposals there.
No qualifying gate means abstention. The comparator is fixed reciprocal
CSLS (k=10, positive top-two gap), not a newly tuned test threshold.

Reuse the 60 earlier development references and exclude every document
from both earlier samples (180 document groups). From 144 remaining
original test groups (83 news, 61 Wikipedia), take 50 new documents per
genre, one deterministic hash-selected segment per document, holding exact
text repeats with either prior sample or other validation rows in any of
the three languages. The [source audit](benchmarks/pud-validation-source-audit.json)
records all sampled IDs, input digests and the unchanged CC BY-SA 3.0
grant; the 100 validation documents are disjoint from both previous
samples. The model encoded all 480 distinct strings without truncation.

| Direction | Intact cosine / CSLS top-1 (of 100) | Old coverage gate correct/accepted | Risk gate correct/accepted | Fixed reciprocal CSLS correct/accepted |
| --- | ---: | ---: | ---: | ---: |
| Arabic → German | 97 / 99 | 78/83 | 79/79 | 79/79 |
| German → Arabic | 99 / 100 | 80/95 | 79/79 | 79/79 |
| Arabic → English | 100 / 100 | 80/94 | 80/80 | 80/80 |
| English → Arabic | 99 / 100 | 79/90 | 80/80 | 80/80 |
| German → English | 100 / 100 | 80/85 | 79/79 | 80/80 |
| English → German | 99 / 100 | 80/84 | 79/79 | 80/80 |

With 20 omitted destinations per direction, the risk gate recovered
476/480 available references and accepted none of 120 absent references.
Fixed reciprocal CSLS recovered 478/480 with zero false missing-target
proposals; the development-selected risk gate used reciprocal cosine for
German/English and reciprocal CSLS otherwise. The previous
coverage-maximizing omission gate found 477/480 valid references but
accepted 54 absent ones. On the intact pool the risk gate recovered
596/600 correct references. See the [complete aggregate receipt](benchmarks/pud-validation-risk-retrieval.json).

The six directions share the same 100 document groups, so their pooled
counts are descriptive rather than independent trials or a universal
precision estimate. Fixed reciprocal CSLS did slightly better than the
risk gate on these held-out modern texts. Declining to choose a more
complex model on this result is important: further historical validation
needs independent works, naturally abridged text, unequal segment sizes,
and reviewed sentence and word evidence, not just artificial omissions.
Do not enable a default based on this modern document benchmark.

Reproduce with the same verified source files and model:

```sh
python tool/prepare_pud_retrieval.py /tmp/pud-sources /tmp/pud-validation.json --validation
dart compile exe tool/benchmark_mutual_retrieval.dart -o /tmp/mutual-retrieval
/tmp/mutual-retrieval pud-validation /tmp/pud-validation.json /path/to/e5-small-q8_0.gguf --encode-out=/tmp/pud-validation-vectors.jsonl
/tmp/mutual-retrieval pud-validation /tmp/pud-validation.json /tmp/pud-validation-vectors.jsonl --vectors > /tmp/pud-validation-receipt.json
```

### Nontruncating Cicero window pooling (Dec 29)

[Receipt](benchmarks/cicero-window-pooling.json) compares the original E5
256-token truncation policy with greedy nonoverlapping prompt-inclusive
windows (word-weighted normalized means). The original deterministic
48-section panel and its disjoint 56-section complement are scored in
separate candidate pools. All 104 eligible editorial reference pairs are
represented, not manually adjudicated word alignments. The comparison
changes only long inputs (9/96 and 17/112 respectively); each short input
retains its exact original embedding. No Cicero parameter fitting.

| Panel / direction | Top-1 original → pooled | Reciprocal CSLS correct / accepted, original → pooled | Missing candidates accepted, original → pooled |
|---|---:|---:|---:|
| 48, Latin → English | 29 → 25 | 35/36 → 32/32 | 2/10 → 1/10 |
| 48, English → Latin | 39 → 39 | 35/36 → 32/32 | 1/10 → 1/10 |
| 56, Latin → English | 37 → 30 | 42/43 → 41/41 | 1/12 → 0/12 |
| 56, English → Latin | 49 → 47 | 42/43 → 41/41 | 1/12 → 1/12 |

Pooling eliminated all truncation but reduced raw retrieval accuracy,
especially Latin → English. Reciprocal CSLS with zero margin produced
no incorrect closed-pool accepted pairs after pooling, at the cost of
fewer correct accepts; the missing-candidate stress still allows false
accepts. Frozen Balex cosine margins also lose correct forward accepts.
This does not justify replacing the default model or enabling word-level
confidence. Next assess local-window matching rather than averaging
entire long inputs, with an untouched work and explicit missing-target risk.

```sh
dart compile exe tool/benchmark_cicero_pooling.dart -o /tmp/cicero-pooling
/tmp/cicero-pooling /tmp/cicero-local.json /path/to/e5-small-q8_0.gguf pilot
/tmp/cicero-pooling /tmp/cicero-local.json /path/to/e5-small-q8_0.gguf complement
```

### Reader span evaluation with cached E5 vectors (Dec 29)

[Receipt](benchmarks/balex-span-semantic-cache.json) completes the four
previously measured statistical-only scenarios with the same fixed
model-assisted TextMatcher. Run encoding and scoring in separate processes:
no encoder model remains loaded beside the matcher. The cache binds the
input and model hashes, prompt and ordered unique reader sentence pieces;
centering is recomputed separately on the actual source and target. All
525 distinct-per-scenario vectors were encoded without truncation. No
source text or vectors are committed.

| Split / scenario | Statistical region F1 | E5 region F1 | E5-supported precision / recall | Missing source / target tokens wrongly linked (statistical → E5 → supported) |
|---|---:|---:|---:|---:|
| Development intact | 86.4% | 87.5% | 96.1% / 24.2% | 0/0 → 0/0 → 0/0 |
| Development omissions | 55.5% | 85.6% | 97.8% / 38.3% | 58/92 → 29/16 → 12/0 |
| Test intact | 75.8% | 76.1% | 99.7% / 23.4% | 0/0 → 0/0 → 0/0 |
| Test omissions | 63.8% | 72.4% | 99.6% / 26.7% | 33/86 → 44/31 → 0/0 |

Semantic support is a much more conservative region subset, not a
calibrated probability. It did not universally reject missing material
(12 development source tokens remained linked) and excludes most correct
region area. The matcher calls both omission scenarios reliable even with
wrongly linked material; this is not reliable omission detection. Keep
navigation separate from confidence and test an explicit omission gate on
independent works and untouched groups before changing reader defaults.

```sh
dart compile exe tool/benchmark_balex_spans.dart -o /tmp/balex-spans
/tmp/balex-spans /tmp/balex-local.json /path/to/e5-small-q8_0.gguf test gaps --encode-out=/tmp/balex-span-vectors.jsonl
/tmp/balex-spans /tmp/balex-local.json /tmp/balex-span-vectors.jsonl test gaps --vectors
```

### Global alternatives and reciprocal anchors (Dec 29)

[Receipt](benchmarks/balex-span-global-anchors.json) replays the four existing
verified Balex vector caches, holding the navigation beads and original
score threshold (.18), margin (.08) and 20-letter minimum fixed. First
compare each constituent with every opposite-side piece, rather than only
four nearby pieces outside the bead. Retain complete globally supported
beads, then recover unique reciprocal one-to-one pieces inside each
otherwise rejected bead, discarding crossed anchors. No fallback link is
created for an unsupported piece. Neither the global gate nor the anchors
are enabled in the reader by default.

| Scenario | Existing supported precision / recall | Global whole-bead precision / recall | Global anchors precision / recall | Unmatched tokens linked (existing → anchors) |
|---|---:|---:|---:|---:|
| Development intact | 96.1 / 24.2% | 100 / 12.7% | 100 / 34.8% | 0 → 0 |
| Development omissions | 97.8 / 38.3% | 100 / 12.2% | 100 / 38.8% | 12 → 0 |
| Test intact | 99.7 / 23.4% | 100 / 15.9% | 99.9 / 23.7% | 0 → 0 |
| Test omissions | 99.6 / 26.7% | 100 / 19.3% | 99.9 / 26.7% | 0 → 0 |

All original statistical, E5 and supported-region metrics and all four
cache digests reproduce exactly. This is exploratory reuse of the existing
32-row windows (including the previously examined test data), not fresh
validation or word gold. The all-candidate gate is quadratic in piece
counts; do not enable it for large works without locality/indexing and
physical-device measurements. Next validate naturally abridged and
independently translated classical texts, including languages besides
Latin and English.

```sh
/tmp/balex-spans /tmp/balex-local.json /tmp/balex-span-vectors.jsonl test gaps --global-vectors
```

### Local-window late interaction prototype

The optional Cicero diagnostic compares word-weighted bidirectional best
window dot products, rather than averaging directions into one vector.
Single-window similarity is the original dot product; symmetric coverage
penalizes unmatched windows. The scorer has synthetic unit tests, but no
new real-model retrieval receipt: the shared execution environment killed
the full inference at 88/96 inputs and killed the first restarted batch.
The restartable 12-input batch path writes separate atomic local files,
bound to input/model/prompt/sequence hashes. The no-model scoring path
passed a synthetic 96-vector one-hot cache replay, and rejected stale and
incomplete caches. These synthetic checks are not evidence of retrieval
quality. Model inference and comparison with the previous two panels
remain pending. No source text or vectors are committed.

```sh
# 8 batches for pilot (0–7), 10 for complement (0–9).
/tmp/cicero-pooling /tmp/cicero-local.json /path/to/e5-small-q8_0.gguf pilot --local-cache=/tmp/cicero-cache --batch=0
# After every batch has completed:
/tmp/cicero-pooling /tmp/cicero-local.json - pilot --local-cache=/tmp/cicero-cache
```

### Independent Greek prose and unequal section boundaries (Dec 29)

The Perseus [Xenophon Anabasis editions](https://github.com/PerseusDL/canonical-greekLit/tree/7d430e754771db61a4ae6dc3e79965bf937623e9/data/tlg0032/tlg006)
provide Marchant's Greek text (Oxford 1904) and Brownson's English
translation (1921–1922). Both TEI headers grant CC BY-SA 4.0 (Tier B).
The [source audit](benchmarks/xenophon-section-source-audit.json)
records exact payload and metadata byte counts and SHA-256 digests, the
shared 1,469-section census, and all 205 book-one section references.
Both editions order 6.3.16–18 before 6.3.14–15; this exception is preserved
and not scored, rather than silently normalizing the source order.
The converter excludes notes, milestones, heads, deleted readings and
bibliographic annotations, selects the correction in a sic/corr choice,
and retains additions and standalone printed sic. It rejects unreviewed
tags in scored readings and mismatched or empty addresses.

The complete book-one mode is retained. The first attempted full-census
encoder was killed by the shared executor before any retrieval scores;
a resource-bounded panel was fixed before scoring: all 47 sections of
the first, lower-middle and last chapters (1, 5 and 10). These are new
editorial reference proxies, not independent word/sentence annotations.

Frozen comparison: whole-input E5 vs. overlapping windows of 24
whitespace words, stride 12. Local similarity is the symmetric arithmetic
mean of each side's best window matches. No address information enters
the similarity. Compare raw similarity and CSLS (k=10), strict reciprocal
top-one and top-two sets; ties at the cutoff abstain. In the unequal
scenario combine adjacent English units within a chapter (leave a final
odd unit single); score every true membership edge rather than claiming
one top choice recovers both original sections. Independently omit
every fifth source or target unit, retaining the opposite queries.
Fully missing units and partially surviving grouped units are counted
separately. This simulates unequal section boundaries; it does not
establish natural omission detection.

Reproduce with verified source files as named in the converter:

```sh
python tool/prepare_xenophon_retrieval.py /tmp/xenophon-source /tmp/xenophon-local.json
dart compile exe tool/benchmark_xenophon_windows.dart -o /tmp/xenophon-windows
/tmp/xenophon-windows /tmp/xenophon-local.json /path/to/e5-small-q8_0.gguf --encode-out=/tmp/xenophon-vectors.jsonl panel
# If interrupted, validate and resume the same identity and scope:
/tmp/xenophon-windows /tmp/xenophon-local.json /path/to/e5-small-q8_0.gguf --resume-out=/tmp/xenophon-vectors.jsonl panel
/tmp/xenophon-windows /tmp/xenophon-local.json /tmp/xenophon-vectors.jsonl --vectors panel
```

Use a new cache with `full` instead of `panel` for the whole book.
Resume verifies ordered text-sequence/model/input digests, the full
completed vector prefix, dimensions and finite nonzero values; only a
final unterminated record may be discarded, not a malformed complete
line. Untruncated local windows are enforced on encoding and replay.
Keep local converted text and embeddings out of Git and HF.

[Panel receipt](benchmarks/xenophon-window-retrieval.json): 682 distinct
real E5 vectors, including 116 whole inputs and 572 unique local windows
(overlap between these sets is deduplicated). Seven whole inputs were
truncated and no local window was truncated. The 47 English units were
combined into 25 unequal-boundary units.

| Scenario | Available gold edges | Whole CSLS reciprocal top-one correct/accepted | Local CSLS reciprocal top-one correct/accepted | Whole CSLS reciprocal top-two correct/accepted | Local CSLS reciprocal top-two correct/accepted |
|---|---:|---:|---:|---:|---:|
| Equal, intact | 47 | 28/31 | 30/32 | 34/53 | 32/48 |
| Equal, target omissions | 37 | 22/25 | 23/27 | 25/44 | 26/43 |
| Equal, source omissions | 37 | 21/25 | 24/27 | 25/46 | 25/43 |
| Unequal, intact | 47 | 16/17 | 16/17 | 28/39 | 26/36 |
| Unequal, target omissions | 38 | 14/14 | 12/13 | 21/31 | 20/31 |
| Unequal, source omissions | 37 | 12/15 | 13/15 | 21/32 | 21/31 |

Equal-boundary local reciprocal top-one improves correct edge counts
in all three panels but accepts three completely absent source units
in the target-omission case, versus one for whole E5. In the opposite
case local accepts one completely absent target versus two. In the
unequal intact pool top-two recovers more valid membership edges
but adds eleven wrong whole-E5 or ten wrong local-window edges.
Nine grouped target units partially survive the source omissions;
partial units remain genuine queries, not missing targets. The
unequal target-omission panel recovers 14 correct links with whole
top-one and 12 with local top-one. The broader cosine/CSLS, edge and
directional metrics are retained in the receipt, not selected after
looking at results. The fixed local method helps some classical
retrieval cases but does not support a new default or establish
natural omission handling. Next: test non-overlapping/overlapping
local alignment paths with explicit gap operations, on disjoint
chapters or a different work; calibrate on separate references,
not these examined panels.

### Exact single-pass global evidence (Dec 29)

[Receipt](benchmarks/balex-span-onepass-evidence.json) replays the same
four cached scenarios and compares the new global whole-bead and anchor
regions with the previous receipt. All five region metrics in each panel
(statistical, semantic, local supported, global supported and global
anchors), as well as vector cache hashes, are unchanged. The scorer also
checks exact equality of the whole-bead region sets against the original
implementation and verifies that a budget one below the required count
abstains without evaluating any similarity.

| Scenario | Legacy whole-bead-only score calls | New combined evidence score calls |
|---|---:|---:|
| Development intact | 4,982 | 2,961 |
| Development omissions | 3,748 | 2,347 |
| Test intact | 8,658 | 5,920 |
| Test omissions | 7,021 | 4,940 |
| Total | 24,409 | 16,168 |

The 33.8% reduction is against the **whole-bead check alone**, not the
previous total including anchor recovery. No wall-clock speed claim is
made. Both directions accumulate inside/outside maxima and the first two
global choices in the same pass; each eligible pair with at least one
matched piece is scored once. Omitted pieces remain competitors for all
matched pieces. A pair of unmatched pieces cannot affect a proposed
region and is skipped. Prefix/suffix extrema detect crossed anchors in
linear time rather than checking each anchor against every other one.
Memory is O(source pieces + target pieces), not a full pair matrix;
worst-case comparison work remains quadratic. The optional caller-supplied
`maxComparisons` is a strict, preflight budget with explicit required and
actual counts. On exceeding it the method returns empty confidence
regions, leaving existing navigation unchanged. No production confidence
policy or threshold changes; for large works a separately validated
candidate index or partition strategy remains necessary.

### Completed Cicero late-interaction retrieval (Dec 29)

[Receipt](benchmarks/cicero-local-window-retrieval.json) completes the
previously blocked local-window prototype. Real E5 inference succeeded in
18 restartable batches, 208 unique inputs across the disjoint 48/56
reference pools. The hashes of each local vector batch are recorded; no
source texts or vectors are committed. Every prior baseline and pooled
metric reproduces exactly. Late interaction is word-weighted bidirectional
best window similarity, not a fitted classifier.

| Panel / direction | Original top-1 | Mean pooling top-1 | Local-window top-1 | Original → local reciprocal correct/accepted | Original → local missing targets accepted |
|---|---:|---:|---:|---:|---:|
| 48 Latin → English | 29 | 25 | 30 | 35/36 → 35/36 | 2/10 → 2/10 |
| 48 English → Latin | 39 | 39 | 39 | 35/36 → 35/36 | 1/10 → 1/10 |
| 56 Latin → English | 37 | 30 | 37 | 42/43 → 41/42 | 1/12 → 1/12 |
| 56 English → Latin | 49 | 47 | 49 | 42/43 → 41/42 | 1/12 → 1/12 |

Across the separate pools, top-1 improves by one forward reference (66→67
of 104) and is unchanged in reverse (88/104); all 26 long inputs are
covered without truncation. Reciprocal CSLS yields two fewer correct
accepts across the complement directions and no omission benefit compared
to the original. Frozen Balex margins also lose two correct forward
accepts on the complement. This recovers most of the mean-pooling
regression, but results do not support promoting a new default. These are
previously examined editorial reference proxies, not independent word gold.
Evaluate untouched works and naturally omitted material next. The earlier
prototype section describes the first failed inference attempt; this receipt
supersedes that pending status.

### Xenophon gap-aware ordered blocks (Dec 29)

Added a standalone exact monotone gap path with 1:1, 1:2, 2:1, and
2:2 blocks, free omissions, no positional fallback, and strict per-edge
score floors. The reward is half the sum of directional maxima above the
floor, minus a penalty per extra unit. The optional stricter guard requires
each unit to prefer its best in-block edge over every outside competitor.
An exact top-(maximum group size + 1) summary suffices for that guard.
Distinct optimal match sequences within 1e-12 abstain; different orders of
skips alone do not constitute ambiguity. The DP stores one winning
backpointer per state and has a preflight one-million-state budget; the
dense input matrix and worst-case DP storage remain quadratic. This is
offline tooling, not a production reader integration.

Three non-overlapping chapter panels of the same pinned Xenophon edition
(CC BY-SA 4.0 digital witness; MIT E5 model) were evaluated. No raw text or
vectors are committed. The initial 47-reference panel (1.1, 1.5, 1.10)
reproduces all previous retrieval metrics exactly. Fixed exploratory
settings (CSLS k=10, floor .02, extra-unit penalty .015) yield zero wrong
accepted edges across six intact/omitted, equal/merged-boundary scenarios
on that panel (63/63 strict local-window edges), and on the 30-reference
validation panel (1.4, 1.6; 59/59). They accept no multi-unit blocks in
either panel and lose many correct edges versus reciprocal retrieval.

A development-only grid of 30 policies on the original 47 references
optimizes correct edge counts subject to at least 90% precision in each
scenario, 95% aggregate precision, no wholly absent-unit links and no
ambiguous/budget cases. Eight policies qualify. The selected unguarded
floor .01 / penalty .0025 accepts 112/115 correct edges with four multi-unit
blocks and zero wholly absent-unit links. It was frozen before evaluating
chapter 1.3 (21 references, 329 real embedding inputs), with the exact
development receipt SHA-256 recorded in the qualification receipt.

| Qualification / local CSLS | Gold edges | Reciprocal top-1 correct/accepted | Strict path correct/accepted | Frozen path correct/accepted | Frozen absent-unit edges |
|---|---:|---:|---:|---:|---:|
| Equal, intact | 21 | 13/13 | 9/9 | 15/15 | 0 |
| Equal, target omitted | 16 | 11/12 | 6/6 | 12/13 | 1 |
| Equal, source omitted | 16 | 10/11 | 6/6 | 11/12 | 1 |
| Unequal, intact | 21 | 7/7 | 6/6 | 10/10 | 0 |
| Unequal, target omitted | 16 | 5/5 | 4/4 | 7/7 | 0 |
| Unequal, source omitted | 16 | 5/6 | 5/5 | 7/8 | 0 |
| Scenario total | 106 | 51/54 | 36/36 | 62/65 | 2 |

The frozen path recovers 11 more correct edges than reciprocal top-1
(58.5% vs 48.1% scenario-weighted recall), with precision 95.4% vs 94.4%;
it recovers seven multi-unit blocks but **fails the development omission
gate** (two wholly absent-unit edges vs one for reciprocal top-1).
The strict path avoids both but recovers only 34.0% of gold edges.
These sums count the same reference units across stress variants and
are not independent trials or confidence intervals. The panels share
one edition and translator, simulated omissions/merged boundaries, and
editorial section addresses rather than independently adjudicated gold.
Do not retune on qualification chapter 1.3 or promote either path to a
reader default. Next: independent works/translators, naturally abridged
texts, omission-aware constraints and scale-qualified candidate retrieval.

Receipts: [development](benchmarks/xenophon-gap-path-development.json),
[validation](benchmarks/xenophon-gap-path-validation.json),
[qualification](benchmarks/xenophon-gap-path-qualification.json).

### Monotone gap-aware section paths on held-out Xenophon (Dec 29)

Reuse the previously examined 47-section panel (chapters 1, 5, 10)
as development only. Before scoring new data, fix all 39 sections of
chapters 4 and 7 (the one-third and two-thirds positions of book one)
as holdout, from the same verified source audit. No shared section
addresses or exact full Greek/English texts between the samples. The
575 unique held-out real E5 inputs include five truncated whole
inputs and no truncated local windows. The two samples share a work
and translator: this is independent passage validation, not independent
work or sentence/word gold.

This diagnostic complements, rather than replaces, the reader's existing
`TextMatcher`. It operates on presegmented section similarities
(whole-input or balanced local windows, CSLS k=10). A monotone dynamic
program allows 1:1, 1:2, 2:1, and free single-side gaps. No address,
length-ratio label, or chapter boundary feeds the path score. Each unit
of a matched move must have a best within-move score above the floor;
the reward is half the sum of excess evidence minus a penalty per
additional unit. Quantize at 10^-6 for exact optimal-path tie checks.
Only matched moves forced in *every* maximum-score path become proposals.
For each forced move, quantify the alternative-path loss when that exact
move is forbidden: every path crosses the start diagonal cut exactly
once. Forward and backward optima plus the best two distinct crossings
per cut give exact regret without a per-move rerun. Exhaustive small
path enumeration tests the tie counts and regret calculation; the
algorithm is explicitly cell-budgeted. Regret is **not** a probability
of correct translation.

Development calibration required **every** scenario to achieve at
least 90% edge precision, 50% edge recall and at most 5% acceptance
among wholly absent units on each side. Optimize correct edges,
then aggregate precision, with stable grid ties. The initial 72
floor/merge choices yielded no operating point, so the low-score
interval was refined on development only (224 choices, still none).
Before scoring holdout, added six exact regret thresholds including
zero, yielding 1,344 choices. **None qualified**. The unchanged limits
prevent a high-precision but too-sparse or omission-prone policy from
being promoted. No test threshold is fitted or selected; the fixed
zero-floor/zero-merge and positive-floor comparators remain diagnostic.

[Full receipt](benchmarks/xenophon-gap-path.json), held-out results
(correct/accepted reference-membership edges):

| Scenario | Available edges | Whole reciprocal top-one | Whole zero-floor path | Local reciprocal top-one | Local zero-floor path |
|---|---:|---:|---:|---:|---:|
| Equal, intact | 39 | 25/26 | 28/32 | 30/31 | 34/36 |
| Equal, target omitted | 31 | 19/21 | 23/28 | 25/27 | 29/30 |
| Equal, source omitted | 31 | 18/21 | 22/29 | 24/27 | 29/32 |
| Unequal, intact | 39 | 13/15 | 26/26 | 18/18 | 31/31 |
| Unequal, target omitted | 31 | 10/12 | 17/19 | 14/15 | 25/26 |
| Unequal, source omitted | 31 | 12/13 | 20/23 | 16/18 | 24/27 |

The local zero-floor path recovers markedly more unequal-boundary
reference edges than reciprocal retrieval, including 31/39 with zero
false edges on the intact merged pool (versus 18/39). However, the
equal-boundary source-omission case links three wholly absent target
units, and the equal and unequal target-omission cases each link one
wholly absent source unit. Partial units in the unequal scenario
remain distinct from fully absent ones. The fixed positive-floor
path is too sparse. These are controlled section membership proxies;
no promotion of a default, word links, or claims of natural omission
detection. Future work: combine the existing reader's lexical evidence
with exact path margins and compare on independently reviewed
naturally abridged works before choosing a reader operating point.

Reproduce with the previous development cache and the verified input:

```sh
dart compile exe tool/benchmark_xenophon_windows.dart -o /tmp/xenophon-windows
/tmp/xenophon-windows /tmp/xenophon-local.json /path/to/e5-small-q8_0.gguf --encode-out=/tmp/xenophon-holdout.jsonl holdout
dart compile exe tool/benchmark_xenophon_gap_path.dart -o /tmp/xenophon-gap-path
# Development only, before reading holdout scores:
/tmp/xenophon-gap-path /tmp/xenophon-local.json /tmp/xenophon-vectors.jsonl
# Frozen policy and independent passage evaluation:
/tmp/xenophon-gap-path /tmp/xenophon-local.json /tmp/xenophon-vectors.jsonl /tmp/xenophon-holdout.jsonl
```

The previous window-retrieval receipt is unchanged byte-for-byte; source
parsing and verified vector cache identities are shared. No original
text, model or vectors are committed or published.

Both experiments are preserved and use one source/matrix preparation and
one block scorer. The original floating-score path retains its exact
outside-competitor guard and whole-path ambiguity rule; the microunit
diagnostic measures unavoidable moves and exact alternative-path regret
on its predeclared restricted shapes. The two evaluation protocols
share the same 47 development sections and overlap in chapter 1.4 of
their later panels. Do not combine their counts as independent evidence
or qualify a new policy on those already scored passages. All four
gap-path receipts remain historical results, not production thresholds.

### Forced-unit omission margins on independent works (Dec 29)

Extends the exact floating-point rectangular path's shared
`GapCandidateScorer` with a suffix score grid. For source unit i, the
best alignment constrained to omit it is the maximum over j of the
best prefix at (i,j) plus the best suffix at (i+1,j). The symmetric
target constraint uses (i,j+1). Every path that skips that unit crosses
one such gap transition, so the difference from the unconstrained
optimum is exact for the same score matrix and policy. This is
complementary to the quantized forbidden-*move* regret diagnostic;
a unit can be necessary even when a particular counterpart is not.
The added work is one suffix DP plus linear scans of the two score
grids, not a separate optimization per unit. The coordinate-state
budget remains strict; auxiliary memory increases by one Float64
grid and the margin arrays. Distinct near-tied paths and budget
failures abstain. Filtered rectangles are retained whole or dropped
whole, never reoptimized or reduced to fabricated partial links.
Margins are objective differences, not calibrated probabilities.

Independent evaluation uses Perseus *Lycurgus* by Plutarch (Bernadotte
Perrin, first five chapters, 26 editorial addresses) for development
and Lysias *In Defense of Mantitheus* (W. R. M. Lamb, complete speech,
21 addresses) for qualification. Both original and translated
digital witnesses are individually CC BY-SA 4.0; exact Git blobs and
SHA-256 are verified at pinned canonical-greekLit revision
`7d430e754771db61a4ae6dc3e79965bf937623e9`. The conversion tool
retains reading markup and excludes editorial meta-text. No source
text or vectors are committed. E5 (MIT) encoded 442 and 333 unique
local windows with no truncation. No source publication.

The initial development-only experiment with 15 overlapping stress
scenarios gave 208/208 correct edges already at zero margin. To create
a harder development test before reading qualification scores, added
staggered both-side omissions, offset excerpts and fully disjoint
negative controls. Equal, target-merged and source-merged boundaries
each have 11 scenarios (33 total, 27 overlapping and 6 disjoint).
On the expanded development panel, three of nine predeclared margin
values meet the safety gate (no wholly absent-unit errors, at least
one accepted edge and 90% precision in each overlapping scenario,
95% overall precision, all disjoint controls abstaining). The selected
threshold .01 is frozen before qualification and its receipt hash is
bound in the qualification output. Base policy remains the previously
frozen Xenophon floor .01 / extra-unit penalty .0025, unguarded. CSLS
is recomputed for each excerpt pool.

| Panel / method | Gold edges | Correct / accepted | Absent directional edges | Disjoint false links |
|---|---:|---:|---:|---:|
| Plutarch reciprocal top-1 | 495 | 293/313 | 38 | 11 |
| Plutarch previous path | 495 | 324/342 | 31 | 13 |
| Plutarch strict path | 495 | 166/173 | 14 | 6 |
| Plutarch selected margin | 495 | 133/133 | 0 | 0 |
| Lysias reciprocal top-1 | 406 | 147/210 | 60 | 19 |
| Lysias previous path | 406 | 181/208 | 32 | 10 |
| Lysias strict path | 406 | 102/106 | 7 | 2 |
| Lysias frozen margin | 406 | 64/64 | 0 | 0 |

An edge involving absent units on both sides counts twice in directional
absent-edge sums. No-overlap negative controls have zero gold edges
and require complete abstention; precision and recall there are
undefined, encoded as zero in the generic metrics. Scenario totals
reuse references, so are not independent trials. The Lysias margin
filter removes all false edges, including all 19 reciprocal disjoint
false acceptances, but recall falls to 15.8% (previous path 44.6%,
strict path 25.1%) and 15/27 overlapping scenarios abstain entirely.
No multi-unit block survives either panel. Thus the frozen margin
**fails the overlapping-scenario coverage gate on qualification**,
despite meeting its omission safety gate. Neither this nor the
forbidden-move regret result supports production promotion. Next:
develop independent comparability/no-overlap detection and
block-size-aware support on new development texts, and freeze before
new independent Latin/Arabic and naturally abridged qualification;
do not tune on Lysias now that it has been examined.

Receipts: [development](benchmarks/gap-omission-plutarch-development.json)
and [qualification](benchmarks/gap-omission-lysias-qualification.json).

### Absolute and contrastive member-window support (Dec 29)

Tested a fresh author/translator split in Latin–English: Caesar's
*De bello Gallico*, book 1 chapters 1–12 (McDevitte/Bohn) on development;
Tacitus's *Germania* chapters 1–12 (Church/Brodribb) on qualification.
Both Latin and English digital editions explicitly grant CC BY-SA 4.0
(Tier B) at canonical-latinLit revision
`b90cd90b1721c76bbf692540a9d006a2373c1e8a`. Exact input file SHA-256,
Git blobs, converted SHA-256 and cache identities are in the receipts.
These are editorial chapter-membership proxies, not independent
human-reviewed sentence or word links. The 351 and 307 unique local E5
windows encoded without truncation. No source text or vectors are
committed or published. The alternative Sallust and Suetonius witnesses
were held because their examined headers lacked individual licences.

The shared exact block scorer and omission-evidence method remain
unchanged. Construct 24-whitespace-word windows (stride 12) within each
chapter. Artificial merged units reuse the constituent windows,
preserving all inputs; score the two directions of local maxima and
apply CSLS k10 within each excerpt. The prior frozen unguarded path
(.01 floor, .0025 extra-unit penalty) proposes whole rectangles. For
each proposed block, measure how many windows of **each** source and
target member have a best in-block cosine above a fixed floor. Use the
worst member fraction, not an average that could hide an omitted
member, and drop whole unsupported blocks without reoptimization.
Optional contrastive support also requires each counted window's
best in-block score to strictly beat its best outside-block competitor
in the current excerpt by a fixed margin. Outside competitors are
drawn from actual windows, not labels, and missing competitors abstain.

The fixed initial 72-policy grid was evaluated only on Caesar and
qualified no operating point under the nonempty/90% precision per
overlapping scenario, 95% aggregate precision, 35% aggregate recall,
zero absent-unit and zero disjoint-control error gate. Diagnostic
fallback recovered 101/179 edges, with two empty overlapping cases.
Before encoding or scoring Tacitus, extended the same grid by 96
contrastive policies without relaxing any gates. Six qualified on
Caesar. Frozen choice: absolute cosine .72, worst member coverage
at least .25, outside-window margin strictly greater than .01,
zero positive forced-omission-margin threshold (unavoidable unit
evidence still required). The exact development receipt SHA-256
`ef0caaad78bc3836792a5f7c87f608a00cf8a4f2342687b332b0a1b824accf04`
was recorded before qualification.

| Panel / method | Gold edges | Correct / accepted | Absent directional edges | Disjoint false links | Empty overlapping cases |
|---|---:|---:|---:|---:|---:|
| Caesar reciprocal top-1 | 179 | 125/149 | 48 | 16 | 0 |
| Caesar previous path | 179 | 161/168 | 13 | 6 | 0 |
| Caesar previous omission margin | 179 | 101/101 | 0 | 0 | 2 |
| Caesar selected contrastive support | 179 | 149/149 | 0 | 0 | 0 |
| Tacitus reciprocal top-1 | 179 | 124/146 | 43 | 15 | 0 |
| Tacitus previous path | 179 | 150/156 | 11 | 5 | 0 |
| Tacitus previous omission margin | 179 | 94/94 | 0 | 0 | 4 |
| Tacitus frozen contrastive support | 179 | 103/103 | 0 | 0 | 1 |

The frozen contrastive support recovers nine additional correct
qualification edges (57.5% vs 52.5% recall), with zero false accepts
and zero disjoint false edges, and improves the number of retained
multi-unit blocks from 6 to 19. It clears the aggregate safety and
recall limits but **still fails qualification**, because the
source-merged offset-suffix/prefix scenario abstains completely.
No production promotion or test refit. The 30 scenario totals repeat
the same underlying chapters (24 overlapping, 6 disjoint), so do not
interpret them as independent observations. Directional missing edges
count twice when both units are absent. Natural omissions, dissimilar
languages and independent semantic/word gold remain to be tested.

Receipts: [initial Caesar](benchmarks/gap-window-support-caesar-initial.json),
[expanded frozen Caesar](benchmarks/gap-window-support-caesar-development.json),
[Tacitus qualification](benchmarks/gap-window-support-tacitus-qualification.json).
Reproduce from the pinned TEI files with
`tool/prepare_gap_window_support.py` and
`tool/benchmark_gap_window_support.dart`; use `--contrast` for the
expanded development and frozen qualification runs, without it for
the initial development grid. Qualification requires the exact
development receipt as a final positional argument before `--contrast`.

### Independent span and natural-omission scoring

`tool/semantic_span_gold_eval.py` is a standard-library-only, local evaluator
for independently annotated passage units. It is not an encoder, annotation
project, or new qualification result. In particular, Arabic/Latin
translation gaps cannot be established just by absence of an editorial
address, a low embedding score, or an unannotated token. This tool keeps
confirmed absence distinct from partial translation and unreviewed material.

Gold manifest (`span-gold-v1`):

- `work` and `translator`: canonical identifiers (use the same IDs across
  different spellings or editions of the same work/person); `split` is
  `development` or `qualification`.
- `annotationSource`, `annotationRevision`, `annotationLicence`: identify
  the independent review and its edition-specific grant. The tool checks
  their presence, not the truth of rights or annotation claims.
- `reviewScope`: `exhaustive-within-reviewed-units`. Only use this scope if
  the reviewer actually assessed all potentially corresponding units in
  the supplied excerpt. Incomplete review must be marked `unknown`.
- `source` and `target`: `edition`, `language`, `licence`, `revision`,
  `segmentationSha256` (digest of the ordered model input, including its
  stable unit IDs and exact texts), and ordered `units` of `{id, status}`.
  Status is `covered`, `partial`, `absent` (reviewed, no counterpart in the
  excerpt) or `unknown`. A `covered` or `partial` unit must have at least
  one positive link; `absent` and `unknown` cannot have a positive link in
  this schema. Split partially assessed units or hold them as unknown;
  do not call a missing annotation an omission.
- `sure` and `possible`: arrays of `[sourceId, targetId]`, with possible
  meaning possible-only (disjoint from sure). Multiple links on either
  side are allowed, including crossing links; no requirement that the
  gold follows a monotone alignment or is one-to-one.

Prediction manifest (`span-predictions-v1`): `policySha256` is the hash of
an exact frozen policy file (include the scorer/model revision, settings,
segmentation rules and fixed thresholds); `sourceSegmentationSha256` and
`targetSegmentationSha256` must match the gold manifest's two identities.
Supply either `edges` (explicit ID pairs, including an empty list to
abstain) or `blocks` (rectangles with integer `from`, `to`, `start`, `end`
using zero-based, half-open indices in the model's original ordered units,
as in `GapBlock`). A 2:2 rectangle claims all four possible edges; it does
not get credit merely for overlapping two correct diagonal links. Invalid,
duplicate or overlapping claims fail closed; rectangle expansion is capped
at one million edges. Keep the gold manifest out of the model input.

Metrics: sure recall, judged precision (sure plus possible-only accepted
links), conservative precision lower bound over *all* accepts, unjudged
accepts and judged coverage. An edge involving a confirmed absent unit
counts as false even when its opposite is unknown; otherwise unreviewed
endpoints are not silently treated as negatives. Report each direction's
covered, partial, absent and unknown units with linked/supported counts.
Undefined ratios are JSON `null`, not perfect precision or zero recall.
All outputs are aggregate receipts, without passage text or link IDs.
Do not choose a threshold using qualification results. Exact work/translator
identity and disjoint segmentation hashes are necessary checks, not proof
that two samples are intellectually independent or that no text overlaps.

Run once on development and save its receipt before producing qualification
predictions:

```sh
python tool/semantic_span_gold_eval.py /tmp/development-gold.json \
  /tmp/development-predictions.json --policy /tmp/frozen-policy.json \
  > /tmp/development-receipt.json
python tool/semantic_span_gold_eval.py /tmp/qualification-gold.json \
  /tmp/qualification-predictions.json --policy /tmp/frozen-policy.json \
  --development-gold /tmp/development-gold.json \
  --development-predictions /tmp/development-predictions.json \
  --development-receipt /tmp/development-receipt.json
```

Qualification verifies the supplied policy bytes and exact reproducible
prior receipt, checks split identities, and binds all input hashes. It
cannot prove when the receipt was produced or that predictions did not
consult the gold; those remain external protocol requirements. No reader
threshold is promoted automatically. The eight synthetic regression tests
cover unknown versus absent, partial coverage, rectangle false claims,
undefined ratios, invalid labels/links, split leakage, and receipt tampering.
Next: obtain independently reviewed natural-omission span annotations
for held-out Latin and Arabic texts (not new artificial chapter deletions),
rights-audit each witness, and run frozen model predictions on their exact
segmentation. No historical qualification is claimed by this addition.

### Exact-input prediction bridge and independently annotated literary controls

`tool/predict_semantic_spans.dart` consumes strictly label-free `span-input-v1`
JSON: two editions with `edition`, `language`, `licence`, `revision` and an
ordered `units` list of `{id,text}` only. IDs are not encoded; unexpected
fields (including links, refs and review statuses) fail closed. The separate
Python helper `tool/span_prediction_input.py` writes the two exact segmentation
identities and, optionally, checks their edition provenance and ordered IDs
against gold before prediction. The interoperable segmentation digest is
SHA-256 over UTF-8 `crispfolio-span-segmentation-v1\n` followed by each ID and
exact text, in order, each preceded by a four-byte unsigned big-endian byte
length (no text normalization before hashing). The model uses the existing
whitespace-token window implementation; changing even raw whitespace changes
input, segmentation and vector-cache identities.

The fixed [policy](../tool/span_prediction_policy.json) reuses the earlier
Caesar-selected diagnostic's 24/12 overlapping word windows, balanced
window scores, CSLS k=10, free gaps and forced-omission evidence, followed
by absolute and outside-window support. It is not a new selected policy.
E5-small Q8_0 weights are checked against the exact earlier 131,624,960-byte
model and SHA-256. Replay checks exact input/model/prompt/window cache identity,
complete ordered vectors, no truncation, 384 dimensions and unit norm; the
cache producer is still not an independent attestation of model inference.
Bounded to 256 units/side, 250,000 window pairs, 4,096 unique windows, 8 MiB
input and 64 MiB cache. Too few competitors, ties or an ambiguous path do not
invent links. The predictor returns half-open rectangles and input/model/cache
hashes, never gold links or passage text. No app defaults change.

A local actual-model synthetic Latin–English smoke recovered both intended
pairs and left the intentionally unmatched source sentence unlinked (2/2 sure
edges, zero false or absent edges). This is only an end-to-end software check.

A more direct source of natural sentence-level null annotations is Xu/Yvon's
[TransRead corpus](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels)
([LREC 2016](https://aclanthology.org/L16-1099/)). It has 13 language-pair
witnesses, 7,620 links and 9,021/8,705 sentence units as reported upstream.
Use the **specific novels README and LICENCE_EN**, which state CC BY-SA 4.0
for annotations/database rights, rather than the less specific root CC-BY
statement. The Voyage alignment refines the initial André Farkas alignment
(© 2014 FarkasTranslations.com, per the novels README). Text rights are
separate. No underlying texts, label files, or
vectors are committed or placed in store assets/HF. The following two
witnesses have historical original/translation identities checked against
actual Project Gutenberg edition text (normalized alphanumeric sentence
fingerprints across the complete cut files, not a byte-identical transcription
claim; edition labels name the identified Gutenberg witness and original
work/translation date, not a purported match to a particular printed copy):

| Corpus / split | English witness | French witness | Complete cut sentence fingerprint matches | Reviewed CES groups |
| --- | --- | --- | --- | ---: |
| Jane Eyre / development | [PG1260](https://www.gutenberg.org/ebooks/1260), Brontë (d. 1855) | [PG16235](https://www.gutenberg.org/ebooks/16235), Lesbazeilles-Souvestre 1854 translation ([d. 1902](https://classiques.ecoledesloisirs.fr/passeur/Noemi-Lesbazeilles-Souvestre)) | 188/190 EN; 217/217 FR | 174 |
| Voyage au centre de la Terre / qualification | [PG3748](https://www.gutenberg.org/ebooks/3748), Malleson 1877 translation (d. 1897) | [PG4791](https://www.gutenberg.org/ebooks/4791), Verne (d. 1905) | 765/767 EN; 712/715 FR | 714 |

`tool/prepare_transread_span_gold.py` pins all six exact local CES XML files
by SHA-256 and size. The full selected cut files cover every sentence ID
exactly once in the review: Jane 205 EN/229 FR, Voyage 821 EN/754 FR.
The adapter independently clips each language to its fixed first 32 or 64
units, preserving original token boundaries. Prefix sizes target a small
null-containing diagnostic, not a random representative sample. An explicit
one-sided CES group is absent; a counterpart clipped out is unknown, not
absent; partially clipped positive groups are partial. Only singleton-to-
singleton links are sure; Cartesian edges of larger annotated groups are
possible-only because the annotation is at group level. Positive possible
hits are therefore upper-bound group support, not independently validated
individual sentence equivalence. There are 18 sure and 15 possible edges,
4 EN/1 FR explicit absent units and one FR unknown in Jane; 52 sure and 15
possible edges, one EN absent and one FR unknown in Voyage. Gold is independent
of our policy selection, but boundaries are corpus-supplied and model-training
independence is not established. The English→French direction
is translation→original for Voyage. These are literary controls, not Latin or
Arabic historical qualification. The other usable candidate, [Alibi hierarchical
word alignments](https://github.com/fyvo/AlibiWordAlignments/tree/4cb0097dfa1217623223382eb8de8bc716c507b7),
provides explicit null subspans (CC BY-SA 4.0 annotation/database); hold for
edition-by-edition source checks and distinguish word/subsentence omissions
from omitted passages. The Daudet English translator remains unidentified.

Local replay pattern (use independently downloaded exact source files and
separate scratch directories; keep the two labels outside model commands):

```sh
python tool/prepare_transread_span_gold.py development /tmp/ces-jane /tmp/dev
python tool/span_prediction_input.py /tmp/dev/input.json --gold /tmp/dev/gold.json
dart run tool/predict_semantic_spans.dart encode /tmp/dev/input.json /tmp/e5.gguf /tmp/dev/vectors.jsonl
dart run tool/predict_semantic_spans.dart predict /tmp/dev/input.json /tmp/dev/vectors.jsonl > /tmp/dev/predictions.json
python tool/semantic_span_gold_eval.py /tmp/dev/gold.json /tmp/dev/predictions.json --policy tool/span_prediction_policy.json > /tmp/dev/receipt.json
```

Only after saving that receipt, prepare and score the fixed qualification
panel with the same model/policy, supplying the development inputs and receipt
as described above. No fitting on either panel. Natural independently reviewed
Latin/Arabic passage omissions and device calibration remain open.

Actual local model results, no refitting, 156 development and 240 qualification
unique verified/untruncated windows. Aggregate [development receipt](benchmarks/transread-span-development.json),
[qualification receipt](benchmarks/transread-span-qualification.json), and
[provenance](benchmarks/transread-span-provenance.json) (preserve the exact
prior receipt bytes because qualification binds their digest):

| Panel | Sure hits / gold | Possible-only hits / gold | Supported / accepted edges | Explicit absent edges | Sure recall | Group-support precision |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Jane Eyre | 17/18 | 13/15 | 30/31 | 1 | 94.4% | 96.8% |
| Voyage | 43/52 | 7/15 | 50/50 | 0 | 82.7% | 100.0% |

All accepted edges are judged under the corpus-group protocol, and 5/6
explicit null units across both panels stay unlinked. One false edge involves
an explicit development omission, so the prior zero-absent criterion is **not
met across both panels**. The qualification excerpt has only one known null;
its zero false edges are encouraging but not reliable omission calibration.
Seven of its accepted links are possible-only group edges, not independently
verified singleton correspondences. No default, word-link certainty or
classical parity promotion. Next: use additional disjoint independent works
for hard-negative/omission calibration and specific Latin/Arabic gold, without
refitting the held-out Voyage panel.

### Independent Latin–English and Arabic–English Tatoeba retrieval

The [LASER v1 test data](https://github.com/facebookresearch/LASER/tree/d7e2544234c1d2a7076280944bdc2637f98ef3c2/data/tatoeba/v1)
(Artetxe & Schwenk, 2019; Tatoeba snapshot 2018-11-17) supplies 1,000
published paired sentences in each of Latin–English and Arabic–English.
The dataset README points to [Tatoeba's terms](https://tatoeba.org/en/terms_of_use),
whose default text grant is CC BY 2.0 FR. These are independently supplied
translation references, not adjudicated exhaustive word/span links or
historical works; individual contributor attribution is not available in
these four paired-line files. Keep them local; publish only aggregate
receipts, immutable source pins, and sampled line IDs. No reader or HF
text redistribution. `prepare_tatoeba_retrieval.py` verifies all four
exact file hashes and the README hash, discards nonunique normalized
endpoints (including English across pairs), takes deterministic hash-ordered
samples and excludes exact normalized text repeats across every split.
48 development, 96 qualification and 64 further confirmation pairs per
language: 416 distinct reference pairs total. The initial development and
qualification input bytes are unchanged after adding the third sample.
Template paraphrases or model-training overlap are not ruled out; these
are held-out evaluation samples, not independent translator censuses.

The reader's pinned MIT E5-small Q8_0 (`0a34067a…`) really encoded all
832 unique query-prompt strings and another 448 passage-prompt strings,
with zero truncation. The same `MeaningModel` and resume cache format as
previous evaluations were used; no model/text/vector assets committed.
The benchmark scorer requires NumPy and SciPy (BSD-licensed), not a new
runtime dependency. Four overlapping scenarios (intact, every-fifth
source or target removal, staggered both-side removal) and two disjoint
controls are evaluated independently in each language. Reciprocal CSLS
k10 is the unchanged baseline. An incorrect reference ID is a proxy for
an incorrect semantic link; another valid paraphrase is not adjudicated
by these data. Omission tests remove known references artificially. In
both-direction absence metrics an edge with two absent units counts in
both directions; scenario totals repeat the same sentences, not
independent trials.

The first frozen experiment compares (a) one round of residual reciprocal
matching with original-pool CSLS, absolute floors, both-direction margins
and pessimistic ranks (360 policies), (b) assignment with free dummy
targets, positive score reward, candidate rank limits and exact regret
from forbidding each selected edge (576 policies; 1,000,000-cell preflight
budget, maximum 1,000 source units), and (c) a distinct baseline-preserving
72-policy extension diagnostic. The first two require at least 90%
observed precision in every overlapping development scenario, no more
incorrect or absent-direction links than baseline in *each* scenario,
and optimize correct count then false count. The third retains every
baseline edge and applies the user's no-additional-wrong-reference
criterion directly, without claiming improved baseline precision or
promotion. All three are frozen on original development before reading
qualification scores, and separately receipt-hash-bound. The diagnostic
extension was added after the initial development sweeps, not after
qualification scoring. No tuning on the qualification data.

| Qualification method | Correct / gold | Wrong reference edges | Absent source / target edges | Per-case safety | Strict recall gain |
|---|---:|---:|---:|---|---|
| Fixed reciprocal CSLS | 507/610 | 106 | 93 / 93 | comparator | — |
| Residual, absolute-filtered | 490/610 | 79 | 67 / 68 | failed | no |
| Exact assignment regret | 442/610 | 52 | 46 / 48 | passed | no |
| Baseline-preserving extension | 510/610 | 109 | 94 / 94 | failed | yes |

Assignment reduces wrong-reference edges by 50.9%, but sacrifices 65
correct edges. The extension adds three correct and three wrong edges;
reject it. The filtered residual produces a local Arabic staggered
regression despite fewer aggregate errors. No option qualifies.

A second independent diagnostic keeps the original development sample
and uses two E5 prompt views (`query: ` and `passage: `); it does not fit
on the first qualification sample. A third, unexamined 64-pair-per-language
confirmation sample, with disjoint line IDs and normalized text, is encoded
in both views. The 270-policy residual consensus and 175-policy score
fusion grids require no added incorrect or absent-direction links in
every development scenario. Neither found an extra correct development
link; fusion selected the baseline, consensus selected query/passage
reciprocal residual agreement with .72 raw floor, .04 margin and rank cap 2.
Both policy receipts were frozen before reading confirmation scores.

| Confirmation language | Available edges | Query reciprocal correct / wrong | Two-prompt consensus correct / wrong | Difference correct / wrong |
|---|---:|---:|---:|---:|
| Latin–English | 204 | 149 / 31 | 156 / 31 | +7 / 0 |
| Arabic–English | 204 | 191 / 37 | 195 / 39 | +4 / +2 |
| Total | 408 | 340 / 68 | 351 / 70 | +11 / +2 |

Latin consensus has no local wrong-edge or absent-edge increase across
its six scenarios, but the joint policy fails in two Arabic scenarios
(staggered and disjoint). The fusion result is identical to baseline.
No language-specific threshold can be selected on this examined sample;
Latin's result is a promising diagnostic, not qualification of a new
reader policy. Future work: independent historical prose and truly
adjudicated natural omissions, stronger independently licensed encoder
agreement, and new unseen samples for any language-specific policy.

Receipts: [development residual](benchmarks/tatoeba-development-receipt.json),
[qualification residual](benchmarks/tatoeba-qualification-receipt.json),
[development assignment](benchmarks/tatoeba-development-assignment.json),
[qualification assignment](benchmarks/tatoeba-qualification-assignment.json),
[development extension](benchmarks/tatoeba-development-extension.json),
[qualification extension](benchmarks/tatoeba-qualification-extension.json),
[consensus development](benchmarks/tatoeba-consensus-development.json),
[consensus confirmation](benchmarks/tatoeba-consensus-confirmation.json),
[fusion development](benchmarks/tatoeba-fusion-development.json),
[fusion confirmation](benchmarks/tatoeba-fusion-confirmation.json).

Historical gold sourcing remains open: the LDC Arabic Treebank 10K-word
English translation ([LDC2003T07](https://catalog.ldc.upenn.edu/LDC2003T07))
has independently verified split/merge sentence alignments, but is a
fee/licence-controlled news corpus. The Wikipedia-derived
[Maha Althobaiti corpus](https://github.com/Maha-J-Althobaiti/Ara_Eng_Parallel_Corpus)
is automatically aligned and CC BY-NC-ND, so it is held. Previously held
Loeb-derived and Ugarit records remain held. Do not equate any Tatoeba
results with historical word/span review or confirmed natural omissions.

### Exact bounded-memory CSLS candidate retrieval

`tool/streaming_csls.py` computes the same reciprocal CSLS result using
two exhaustive score-tile passes. The first accumulates the top k raw
values in both directions, the second keeps the two best scaled scores
and IDs per unit. Strict score ties abstain, including ties across tiles.
The algorithm requires O((n+m)k + tile²) score-state space (plus input
embeddings and temporary arrays), not a full n*m score matrix. Pairwise
work is still quadratic: not ANN or sublinear retrieval. It is not yet a
Dart/Flutter integration, and close floating-point ties need independent
physical-device validation. Above all, exact baseline equivalence is a
memory improvement, not a precision or recall improvement.

[Scale receipt](benchmarks/tatoeba-streaming-receipt.json): identical edge
sets in all 36 comparisons (12 real Latin/Arabic qualification scenarios
at tile sizes 7, 32, 128). A separate deterministic synthetic scale fixture
(2,048 x 3,072 units, 384 dimensions) yields 1,425 identical reciprocal
edges. One dense float64 score matrix is 50,331,648 bytes vs a maximum
single score tile of 131,072 bytes (384x smaller); these are *matrix/tile
sizes*, not actual peak memory. On the local single-BLAS-thread run the
diagnostic measured approximately 0.81 seconds dense and 0.53 seconds
tiled, not a reproducible mobile latency claim or guaranteed speedup.

Reproduce locally from the pinned LASER checkout (do not publish texts
or vectors), standard workspace Dart package dependencies and pinned E5:

```sh
python tool/prepare_tatoeba_retrieval.py /tmp/laser/data/tatoeba/v1 /tmp/tatoeba
dart compile exe tool/encode_tatoeba_retrieval.dart -o /tmp/tatoeba-encode
/tmp/tatoeba-encode /tmp/tatoeba/development.json /path/to/e5.gguf /tmp/dev-query.jsonl
python tool/benchmark_tatoeba_retrieval.py development /tmp/tatoeba/development.json /tmp/dev-query.jsonl > /tmp/dev.json
# Also freeze the separate development --assignment and --strict-extension receipts.
/tmp/tatoeba-encode /tmp/tatoeba/qualification.json /path/to/e5.gguf /tmp/qual-query.jsonl
python tool/benchmark_tatoeba_retrieval.py qualification /tmp/tatoeba/qualification.json /tmp/qual-query.jsonl --development-receipt /tmp/dev.json
# Repeat with each matching mode and its frozen development receipt.
/tmp/tatoeba-encode /tmp/tatoeba/development.json /path/to/e5.gguf /tmp/dev-passage.jsonl --passage
python tool/benchmark_tatoeba_consensus.py development /tmp/tatoeba/development.json /tmp/dev-query.jsonl /tmp/dev-passage.jsonl > /tmp/consensus-dev.json
# Freeze the separate --fusion development receipt too, then encode confirmation.
/tmp/tatoeba-encode /tmp/tatoeba/confirmation.json /path/to/e5.gguf /tmp/confirm-query.jsonl
/tmp/tatoeba-encode /tmp/tatoeba/confirmation.json /path/to/e5.gguf /tmp/confirm-passage.jsonl --passage
python tool/benchmark_tatoeba_consensus.py confirmation /tmp/tatoeba/confirmation.json /tmp/confirm-query.jsonl /tmp/confirm-passage.jsonl --development-receipt /tmp/consensus-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_streaming_csls.py /tmp/tatoeba/qualification.json /tmp/qual-query.jsonl
```

### Two different E5 encoders: fresh Latin and Arabic qualification

The registered MIT [multilingual E5-base GGUF](https://huggingface.co/cstr/multilingual-e5-base-GGUF) (revision
`da4250447f282af221d862c22984cfdcab15c637`, 301,746,048 bytes, SHA-256
`30d86626b15209ccabd0ff286153b32cfa3e7509e787a8e7d85d031275722abf`)
previously failed to load in the Dart BERT encoder because its
architecture is `xlmr`. The encoder now uses the architecture-specific
metadata and required explicit position offset (2 for this model). Its capacity
subtracts the reserved position rows. Mean pooling, normalized output
and 768-dimensional vectors were exercised by real local encoding.
The offset fixture compares with physically sliced position rows.
This does not independently establish numerical equivalence with the
original unquantized model or native/browser backends.

On the original development set, the shared policy was selected from
445 predeclared residual and fusion candidates: preserve small-model
reciprocal CSLS, use both encoders' residual reciprocal evidence, raw
cosine floor .72, strict scaled margin .04 and original rank cap 3.
It gave 250 vs 249 correct and 53 vs 53 wrong-reference edges.
A fourth completely disjoint sample (48 Latin–English and 48 Arabic–English
paired references) was frozen before evaluation.

| Fresh qualification (304 positive edges across repeated omission scenarios) | Correct | Wrong reference | Recall |
|---|---:|---:|---:|
| E5-small reciprocal CSLS | 263 | 50 | 86.51% |
| E5-base reciprocal CSLS | 273 | 46 | 89.80% |
| Frozen two-encoder residual | 267 | 50 | 87.83% |

The residual policy passes the **relative** qualification gate in all
12 scenarios: +4 correct, all Latin, no additional wrong-reference or
absent-direction edges. Arabic is unchanged. Base alone increases the
wrong-reference count in Arabic both-staggered (0 to 2) despite good
aggregate totals. The baseline still accepts disjoint false edges; the
residual policy neither repairs nor legitimizes that. Do not promote
either to a reader default. These are positive reference retrieval
proxies, not exhaustive human judgments, and scenario denominators reuse
the same sentences. Independent historical passage and natural omission
qualification remain open; the additional encoding cost is material.

Receipts: [development](benchmarks/tatoeba-encoder-development.json),
[fresh qualification](benchmarks/tatoeba-encoder-qualification.json).
Run `tool/benchmark_tatoeba_encoders.py` with the development small and
base caches (same query prompt, encode base using `--base`), then its
`encoder-qualification` mode with the matching frozen development receipt.

### Bounded-memory Dart CSLS primitive

The pure-Dart `reciprocalCsls` is exposed in folio_core for future
worker/isolate integration. Rather than allocate score tiles, it streams
individual pairwise scores twice and retains typed top-k / best-two
summaries. It preflights both score calls and typed-array summary cells
using exact integer arithmetic, and rejects nonfinite scores. It is
synchronous and exhaustive; do not call it on the UI thread for large
inputs. It is not integrated into a reader default.

[Local receipt](benchmarks/tatoeba-dart-csls.json): identical edge sets,
scores and directional margins in 144 dense-reference comparisons
(12 real qualification matrices, four neighborhood sizes, three margin
floors). A 2,048 x 3,072 synthetic 16-dimensional scale fixture completed
12,582,912 score calls with a conservative 71,680 summary-cell budget.
This is not a measured peak memory figure, mobile latency measurement,
or quality improvement. The standalone `tool/verify_dart_csls.dart`
also checks strict ties, both no-partial-result budgets and nonfinite scores.

### Independent natural chapter-boundary source: Liber de causis

[Source audit](benchmarks/causis-source-audit.json): exact edition hashes
from the Arabic and Latin Corpus v0.4.0, [DOI](https://doi.org/10.5281/zenodo.21065898).
Arabic Badawi 1955 and Latin Pattin 1966 / Gerard of Cremona each declare
CC BY-SA 4.0 in their TEI headers. This material is **Tier B, local benchmark
only**: no TEI text, text windows or vectors added to the app or Git.
There are 31 Arabic and 32 Latin chapters; the unnumbered Latin chapter
following IV represents a natural division of Arabic IV (two target
reference edges). The reference label is editorial chapter membership,
not reviewed sentence/word alignment or a verified natural omission.
`tool/prepare_causis_benchmark.py` verifies source bytes and licences,
extracts heading-free text and fixed 32-word windows; the local
encoding inputs contain no reference IDs.

[Historical run](benchmarks/causis-receipt.json): 436 unique local E5-small
windows, none truncated. Apply the previously frozen gap/window parameters
without refitting. On the intact historical book, reciprocal CSLS finds
24/32 reference edges with zero wrong edges, the gap path 20/32 with zero
wrong, and the contrast-filtered path only 1/32 with zero wrong. **None
recovers either edge of the natural Arabic IV split.** Across three
overlapping probes and one disjoint probe (82 repeated reference edges),
the reciprocal/path/filtered variants return respectively 63/6, 53/2,
and 3/0 correct/wrong edges. The contrast filter is much too conservative
for this work, even though it removes the disjoint errors.

This is a failed historical transfer qualification, worth retaining:
develop a size-aware split candidate and a less brittle contrast guard on
a separate development work, then test on a further untouched work.
Do not tune on this receipt or infer true translation omissions.

Reproduction (local files only):
```sh
python tool/prepare_causis_benchmark.py /path/to/arabic.xml /path/to/latin.xml /tmp/causis
/tmp/tatoeba-encode /tmp/causis/encoding.json /path/to/e5-small.gguf /tmp/causis-vectors.jsonl
dart run tool/benchmark_causis.dart /tmp/causis/encoding.json /tmp/causis/chapters.json /tmp/causis-vectors.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_streaming_csls.py /tmp/tatoeba/qualification.json /tmp/qual-query.jsonl --dart-matrices /tmp/csls-matrices.json
dart run tool/verify_dart_csls.dart /tmp/csls-matrices.json
```


### ARI-06: parallel historical editions under synthetic disorder

The local-only `tool/prepare_parallel_stress.py` / `tool/benchmark_parallel_stress.dart`
diagnostic consumes local downloads of immutable edition inputs and checks byte
counts, SHA-256, reference counts and (for Alcorpus) the source TEI grant.
Ugarit annotations are CC BY-SA; the underlying historical editions are
not newly cleared for redistribution. No source text, synthetic text, model
vectors or new reader assets are committed.

| Pair | Witness | Sample / available |
| --- | --- | ---: |
| Greek–German | Aristotle, *Poetics*, Kassel / Gudemann 1921 | 8 / 32 columns |
| Greek–English | Aristotle, *On Memory*, Ross / Beare 1908 | 9 / 9 columns |
| Arabic–Latin | Averroes, *Middle Commentary on De interpretatione*, Alcorpus v0.4.0 | 12 / 96 numbered paragraphs |
| Greek–Latin | Ugarit Greek–Latin gold-standard sentence pairs | 24 / 100 rows |

References are used only to compute evaluation edges, never by the similarity
model or retrieval/path decisions. The first three panels have edition-address
proxies, not independent gold word or sentence correspondences. The Ugarit
panel uses independently annotated sentence pairs but this test does not
evaluate their word links. Select evenly spaced indices, including the first
and last, before encoding. Do not select by similarity or by passage length.

Ten fixed scenarios per panel: intact, source/target periodic omissions,
contiguous target omission, adjacent swaps, deterministic SHA-index global
permutation, target damage, both-side damage, combined omission/permutation/
target damage, and a disjoint excerpt. Within selected units 2, 5, 8, …, delete every fifth canonical word and the
last Unicode scalar of retained words at original positions 3, 10, 17, …
when they contain at least three Unicode scalars. Encode the damaged text, not simulated
scores. This is a deliberately synthetic test of missing or noisy units, not
evidence of naturally missing translations; the same original pairs are
reused across all scenarios.

The pinned multilingual E5-small MIT GGUF encodes 24-word non-overlapping
windows (stride 24 to bound local cost). Balanced best-window cosine is
scored with CSLS k=10. Compare the existing monotone gap path
(max group 2, min score .01, extra unit penalty .0025), strict reciprocal
top-one, and both with the prior Caesar diagnostic support rule (absolute
cosine .72, every-member window coverage .25, outside contrast .01).
The rule is reused without a threshold sweep, but this different window
stride and retrieval use are not an independent qualification of the
earlier overlapping-window method. No new end-user confidence or default.

Reproduce with the files at the exact URLs in the aggregate receipt, named as
expected by the preparer; all source files and vector caches must remain local.
Use the registered E5-small model and normal Dart workspace dependencies:

```sh
python tool/prepare_parallel_stress.py /tmp/local-editions /tmp/parallel-panels.json
dart compile exe tool/benchmark_parallel_stress.dart -o /tmp/parallel-stress
/tmp/parallel-stress /tmp/parallel-panels.json /tmp/parallel-vectors.jsonl encode /path/to/e5.gguf
/tmp/parallel-stress /tmp/parallel-panels.json /tmp/parallel-vectors.jsonl score > /tmp/parallel-stress.json
```

[Aggregate receipt](benchmarks/parallel-stress.json): 989 unique normalized
384-dimensional vectors, zero truncated windows, 40 scenarios (405 repeated
positive reference edges, not 405 independent gold passages). Two additional
diagnostics on the identical vectors compare raw-cosine reciprocal links and
the intersection of raw and CSLS reciprocal links, without threshold fitting.
The full encoding used code at `61f4802`; after the concurrent XLM-R
encoder change, 12 sampled windows across the four panels were re-encoded
at `448643f` and every vector component matched exactly. The small model
is BERT with no explicit positional offset; E5-base is a separate model.

| Policy | Correct / accepted | Precision | Recall | Wrong | Disjoint false links |
| --- | ---: | ---: | ---: | ---: | ---: |
| Monotone gap path | 280 / 307 | 91.2% | 69.1% | 27 | 10 |
| Strict reciprocal CSLS | 335 / 358 | 93.6% | 82.7% | 23 | 8 |
| Raw cosine reciprocal | 224 / 256 | 87.5% | 55.3% | 32 | 7 |
| Raw/CSLS intersection | 224 / 244 | 91.8% | 55.3% | 20 | 7 |
| Supported monotone path | 91 / 91 | 100% | 22.5% | 0 | 0 |
| Supported reciprocal CSLS | 104 / 106 | 98.1% | 25.7% | 2 | 2 |

| Panel | CSLS intact correct / gold | Global permutation | Both corrupted | Mixed correct / gold |
| --- | ---: | ---: | ---: | ---: |
| *Poetics* | 8/8 | 8/8 | 2/8 | 1/4 |
| *On Memory* | 3/9 | 3/9 | 2/9 | 2/4 |
| Averroes | 12/12 | 12/12 | 12/12 | 6/6 |
| Ugarit Greek–Latin | 23/24 | 23/24 | 21/24 | 12/12 |

On global permutation, strict reciprocal CSLS recovers 46/53 gold edges
with one false edge, versus 20/53 with one false edge for the ordered
path. In the mixed condition it recovers 21/26 with four false edges
versus the ordered path's 10/26 with seven false edges. The Greek–German
corruption failure (8/8 intact, 1/8 target-damaged, 2/8 both-damaged) and
low Greek–English recall warn against generalising from the strong
Arabic–Latin results. All four disjoint controls combined have eight false
links under reciprocal CSLS. The prior support gate is too restrictive for
the Greek–German and Greek–English pools (zero accepted links), and still
fails the disjoint test for Greek–Latin reciprocal retrieval. No policy is
qualified here: no reader change, no new translation claims, no tuning on
these panels. Next test independent works and translators, alternate
encoders and robust window aggregation on separate development data;
then freeze a gate and evaluate a genuinely untouched qualification set.

### Independent Arabic–Latin paragraph and chapter splits (ALCorpus)

Four additional edition-checked structural-reference panels from [Arabic
and Latin Corpus v0.4.0](https://doi.org/10.5281/zenodo.21065898).
All eight TEI witnesses match pinned checksums and declare CC BY-SA 4.0.
Only local text and vector caches are used; no source text or vectors are
published in Git or included in store assets. Common unique editorial IDs
are structural positives; unknown/duplicate IDs and unnumbered prefaces
are excluded, not treated as natural translation omissions.

| Panel | Reference units per language | Unique E5-small windows |
|---|---:|---:|
| Alcabitius, Introduction to Astrology (development) | 48 paragraphs | 237 |
| Nicolaus Damascenus, On Plants (initial qualification) | 48 paragraphs | 130 |
| Abū Maʿšar, Abbreviation of the Introduction (confirmation) | 7 chapters | 411 |
| Aristotle, Meteorology (confirmation) | 12 chapters | 457 |

The source audits preserve exact editions, translators, witness/manifest
hashes, sample IDs and exclusion counts. All 1,235 encodes completed without
truncation. Simulated one-to-two / two-to-one unit merges, omitted units,
reversals, permutations and disjoint controls use the same fixed local
windows; no artificially aligned text or inferred editorial labels reach
the scorer. The ten scenarios reuse the same underlying references.

#### Size-aware candidate extension

`tool/semantic_split_support.py` retains reciprocal balanced-window
CSLS baseline edges, considers contiguous singleton and split groups
with 1:1, 1:2 or 2:1 edges, requires global window-level CSLS evidence
against outside competitors for every member, and distinct bidirectional
support for each constituent edge. Competing maximal groups abstain.
There is no monotonic position shortcut; split members must be adjacent
in the supplied order, and permutation can reduce recovery. This is an
offline diagnostic with dense window scores, not a bounded-memory reader
integration.

The 80-policy development grid chose raw cosine >= .84, outside scaled
margin > .01, minimum per-member directional coverage .5. Freeze on
Alcabitius, then evaluate on *On Plants* without refit.

| Panel | Baseline correct / wrong | Extension correct / wrong | Relative safety |
|---|---:|---:|---|
| Alcabitius development (392 positive edges) | 108 / 33 | 114 / 33 | pass |
| On Plants qualification (392 positive edges) | 226 / 34 | 246 / 35 | **fail** |
| Liber de causis (previously viewed replay, 82 positive edges) | 63 / 6 | 63 / 6 | no gain |

Qualification recovers 17 additional split edges but adds one wrong edge
in the disjoint case (both absent-direction counts rise by one). It does
not qualify. The actual *Liber de causis* chapter IV split is still not
recovered. The failure receipt must remain visible.

#### Document-overlap guard refinement

After the initial failure, treat both paragraphs panels as examined
development for a new, explicitly separate refinement. Keep the original
candidate policy unchanged; require an independent census of supported
existing reciprocal anchors before adding links. The 24-gate grid chooses
at least 3 such anchors and at least 5% of the smaller unit pool.
Across both examined panels this yields 355 vs 334 correct and 67 vs 67
wrong edges (including +17 split edges) and no relative per-case
regression. It blocks the additional disjoint false edge but also blocks
some valid additions on Alcabitius.

| Untouched confirmation work | Baseline correct / wrong | Guarded correct / wrong |
|---|---:|---:|
| Abū Maʿšar (55 repeated positive edges) | 41 / 1 | 41 / 1 |
| Meteorology (96 repeated positive edges) | 75 / 2 | 75 / 2 |

The gate never opened on either confirmation work: the longer chapter
units contained too few anchors satisfying the strict per-window
support floor. This is **safe abstention, not improved independent
historical recall**. It does not repair the baseline's disjoint errors.
No reader default changes. Next develop length-aware support and
independently corroborated anchor/context evidence on examined works,
then qualify on a further untouched work; do not lower thresholds on
these confirmation receipts and claim qualification.

Receipts:
[paragraph development](benchmarks/alcorpus-split-development.json),
[initial qualification](benchmarks/alcorpus-split-qualification.json),
[previously viewed Causis replay](benchmarks/alcorpus-split-causis-replay.json),
[overlap development](benchmarks/alcorpus-split-overlap-development.json),
[Abū Maʿšar confirmation](benchmarks/alcorpus-split-overlap-chapter-confirmation.json),
[Meteorology confirmation](benchmarks/alcorpus-split-overlap-meteorology-confirmation.json).
Source audits use the matching `alcorpus-split-*-source-audit.json` names.

Reproduce with locally downloaded, pinned ALCorpus TEI witnesses named
`<work>.ar.xml` and `<work>.la.xml` (see `tool/alcorpus_works.json`).
For each of development, qualification, chapter-confirmation and
meteorology-confirmation:
```sh
python tool/prepare_alcorpus_paragraph_splits.py /tmp/local-tei "$split" "/tmp/$split"
/tmp/tatoeba-encode "/tmp/$split/encoding.json" /path/to/e5-small.gguf "/tmp/$split-vectors.jsonl"
```
Use `benchmark_paragraph_splits.py development` with its manifest, units
and vector cache, then `qualification` with `--development-receipt`.
Use `benchmark_split_overlap.py development` with the first panel's
manifest, units and vector cache, `--second` followed by the other
panel's three files, and `--original-receipt` pointing to the first
development receipt. Finally use each confirmation mode with its three
files, the original receipt and `--gate-receipt` pointing to the frozen
overlap development receipt.

### Length-aware window evidence for complete historical chapters

The previous fractional-coverage guard was too conservative on longer
chapters. The new offline experimental path in
`tool/semantic_length_support.py` preserves reciprocal unit-CSLS edges
and requires a sublinear number of distinctive window votes for every
member of a proposed 1:1, 1:2 or 2:1 block (ceil(scale × sqrt(window count)),
capped by the member's size). It can additionally correct for the other
group's share of the window pool, requiring more support than that
footprint alone would suggest. This is a deterministic heuristic, **not**
a statistical significance test; adjacent windows are correlated.

Each constituent edge must be supported independently in both directions;
conflicting maximal blocks abstain. A separate unit-level CSLS margin on
supported baseline anchors gates additional links, rather than treating
a single locally attractive match as proof of document overlap. Both
scales use the same embedding model, not independent neural models.

Development is explicitly on three already examined chapter works:
Abū Maʿšar, *Meteorology*, and *Liber de causis* (the latter's real
chapter-IV split therefore cannot independently qualify the policy).
The 3,888 policy/grid combinations are evaluated against the same
case-by-case relative false/absent-edge gate, including both disjoint directions and two cross-work negatives (Abū Maʿšar versus Meteorology). The fresh target work is
Avicenna's *On Generation and Corruption*, chapters 10–15, selected
before embedding evaluation to cap the CPU budget. The Arabic printed
ordinals and Latin numbered, topically corresponding chapter headings
were verified independently of model scores; all 15 chapter IDs were
checked before taking the last six. See the [source
audit](benchmarks/avic-generation-source-audit.json) for exact edition
credits, witness hashes and the input census. This is CC BY-SA Tier B
local benchmark material, not human word/span annotation or evidence
of natural omissions; no source text or vectors are added to Git.

The [additional source audit](benchmarks/alcorpus-heading-candidates.json)
identifies six other verified Arabic–Latin works which should **not**
yet be treated as gold. In particular *On Actions and Passions* has
matching Arabic section/Latin chapter topics, but Latin part 1 contains
a duplicate chapter number 4, requiring explicit heading mapping.
Equal division counts alone do not prove correspondence.

| Frozen policy comparison | Reference edges | Correct baseline → selected | Wrong baseline → selected | Split correct baseline → selected |
|---|---:|---:|---:|---:|
| Three examined works + cross-work negatives (development) | 233 | 179 → 196 | 24 → 24 | 30 → 47 |
| Untouched Avicenna qualification (11 scenarios) | 46 | 36 → 44 | 2 → 2 | 10 → 18 |

Selected from 3,888 combinations: raw floor .70, strict outside margin
.01, vote scale 1, distinct support at least one per direction, footprint
correction off; at least two supported baseline anchors with positive
unit-level directional margins. The optional footprint guard did not win
development selection. 2,876 combinations met the relative development
safety criterion. The selection yields +17 correct split edges without
additional wrong/absent-direction edges on development, and **+8 correct
split edges and zero additional wrong/absent-direction edges on the
fresh qualification panel**. Recall changes from 78.26% to 95.65% across
the 46 repeated reference edges; split-edge recall from 50% to 90%.
Every case individually passes the relative safety gate, including both
disjoint directions: the guard blocks the proposed extra wrong link in
each disjoint case. Existing baseline disjoint errors remain, so the
result is not a claim of absolute zero false positives.

For the untouched intact Avicenna chapters both methods obtain 6/6;
all improvement is on simulated merges/omissions/reversal scenarios.
The arbitrary permutation case gains no split links. The real *Liber de
causis* IV split still yields zero of two correct edges even on development.
Thus the **relative synthetic chapter split/merge transfer is qualified**,
but natural-split and independently annotated word/span qualification
remain open. No production default change or on-device claim.

The three development caches were re-encoded in a new workspace and
all matched their previously published vector hashes exactly. The new
546-window Avicenna cache also completed without truncation (1,850
total encodes this run). No text or embedding vectors are committed.
See [development receipt](benchmarks/alcorpus-length-development.json)
and [qualification receipt](benchmarks/alcorpus-length-qualification.json).

Reproduce locally from the pinned TEI witnesses and existing verified
E5-small encoder. Recreate the three previously examined chapter panels
using `prepare_alcorpus_paragraph_splits.py` and
`prepare_causis_benchmark.py` as documented above, including the
`/tmp/ari06/causis` directory and cache named `causis-vectors.jsonl`.
Prepare the fourth panel and encode it:

```sh
python tool/prepare_avicenna_generation.py /tmp/local-tei /tmp/ari06/avic-generation
/tmp/tatoeba-encode /tmp/ari06/avic-generation/encoding.json /path/to/e5-small.gguf /tmp/ari06/avic-generation-vectors.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_length_support.py development /tmp/ari06 > /tmp/length-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_length_support.py qualification /tmp/ari06 --development-receipt /tmp/length-dev.json
```

### Closed anchor-gap recovery of historical splits (ARI-06)

The length-aware global-window rule misses both actual Latin parts of
*Liber de causis* IV. The Arabic unit has 13 windows, the Latin units 9
and 7; distinct windows prefer each Latin unit, but global competition
against other chapters is too strong for the previous filter. Reciprocal
unit-CSLS already identifies chapters III and V on both sides. A separate
experimental rule, `semantic_bracket_support.py`, exploits this narrow
context without changing the existing reciprocal or length-aware result:

- Require an exact interior 1:2 or 2:1 gap between consecutive reciprocal
  anchors, both with positive bidirectional unit margins; reject crossed
  anchors and occupied endpoints outside the proposed block.
- Orient to 1:2 and require strict, distinct per-member window winners,
  positive gain from the union over either singleton, contrast against
  the two flanking anchors in both directions, bounded global loss of
  each split member, and an absolute mean cosine floor. Do not equate
  fitted confidence with a calibrated probability.
- Do not fill terminal gaps, force arbitrary cardinalities, infer
  omissions from missing IDs, or add Cartesian links to 2:2 blocks.
  Order is now an explicit additional signal, not universally applicable.
  Model/production reader defaults remain unchanged.

On the four already examined development works, synthetic stresses and
cross-work controls, select from 729 combinations against the frozen
previous length-aware extension. Prioritize recovery of the two IV links
and then total correct links, subject to *no additional false or absent
edges in every scenario*. The frozen rule uses anchor margin >0, at least
15% strict distinct winners per split member, union gain >.001, positive
flank margin, mean global loss ≤.006 and per-member mean cosine ≥.80.
All 729 combinations passed the relative development safety screen;
the chosen rule recovers IV's two links and two further correct edges.
Across 41 development scenarios (including reversal and cross-work),
reciprocal / previous / new results are 239 / 264 / 268 of 311 correct,
26 / 26 / 26 wrong; split correct 40 / 65 / 69 of 88. On intact
*Causis*, 24 → 26/32, zero wrong before and after; IV 0 → 2/2.
This targeted development replay is not independent confirmation.

Fresh, frozen-rule qualification is sourced from:

- ALCorpus *On Plants* II: full chapters, paragraph 206 crosses chapter
  II.6/II.7; three edges in the actual partial 2:2 relationship. IDs 194
  and 196 are unknown on the other side, not labelled omissions.
- ALCorpus Alcabitius *Introduction to Astrology*: chapter excerpts,
  Latin prologue contains I.2–4 and the following chapter starts I.5.
  This is a genuine terminal split, outside the two-sided bracket rule.
  Both ALCorpus natural boundaries are previously untested portions of
  known works, **not independent authors**.
- ALCorpus Zahel *On Elections* and al-Battani *On the Stars*: two
  previously unexamined authors/works, corresponding printed heading
  topics/ordinals; first 128 reading words per chapter, fixed before
  scoring to bound CPU. The headers are removed from encoder input.
  Simulated merges and omissions on these panels are not historical gold.
- Independent STEPBible TVTMS (Tyndale House Cambridge/STEPBible.org,
  CC BY 4.0, pinned revision) specifies genuine subdivisions at Job
  16:4, Numbers 20:28 and Amos 6:10. The eBible.org Van Dyck and
  Clementine Vulgate public-domain witnesses match the conditional
  chapter-final counts. Isaiah 45 is withheld because the actual Latin
  edition has 25 not the required 26 verses. These verse panels use
  eight-word windows instead of 32; this is short-span domain transfer,
  not a human word alignment gold standard. The reference convention
  is checked prior to encoding, not given to retrieval.

Source hashes, edition credits, exact reference memberships and input
hashes: [ALCorpus source audit](benchmarks/alcorpus-bracket-source-audit.json)
and [Bible source audit](benchmarks/bible-bracket-source-audit.json).
No source text, model weights, or cached embeddings enter Git or store
assets. ALCorpus remains local Tier B only.

Freeze and reproduce (the original four development panels/caches as
above; download the witness URLs at the pinned revisions in the two
audits, and the eBible VPL ZIPs from their edition links):

```sh
python tool/prepare_natural_boundary_panels.py /tmp/local-tei /tmp/ari06
python tool/prepare_bible_boundary_panels.py /tmp/local-bible /tmp/ari06
OPENBLAS_NUM_THREADS=1 python tool/benchmark_bracket_support.py development /tmp/ari06 > /tmp/bracket-dev.json
# Encode every new panel using the pinned existing E5-small encoder.
for name in plants-ii alcabitius-boundary zahel-elections albat-stars bible-job16 bible-num20 bible-amos6; do
  /tmp/tatoeba-encode "/tmp/ari06/$name/encoding.json" /path/to/e5-small.gguf "/tmp/ari06/$name-vectors.jsonl"
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_bracket_support.py qualification /tmp/ari06 --development-receipt /tmp/bracket-dev.json
```

See [development receipt](benchmarks/alcorpus-bracket-development.json)
and [qualification receipt](benchmarks/alcorpus-bracket-qualification.json).

| Fresh panels (56 scenarios, including 4 cross-work negatives) | Gold edges | Reciprocal correct / wrong | Previous correct / wrong | With bracket correct / wrong |
|---|---:|---:|---:|---:|
| *On Plants* II | 39 | 32 / 4 | 32 / 4 | 32 / 4 |
| Alcabitius boundary | 20 | 18 / 2 | 20 / 2 | 20 / 2 |
| Zahel chapter openings | 87 | 58 / 12 | 63 / 12 | 63 / 12 |
| al-Battani chapter openings | 73 | 41 / 5 | 41 / 5 | 41 / 5 |
| Job 16 | 36 | 10 / 18 | 10 / 18 | 10 / 18 |
| Numbers 20 | 32 | 10 / 11 | 10 / 11 | 10 / 11 |
| Amos 6 | 36 | 22 / 8 | 22 / 8 | 22 / 8 |
| Cross-work negative panels | 0 | 0 / 16 | 0 / 16 | 0 / 16 |
| **Total** | **323** | **191 / 76** | **198 / 76** | **198 / 76** |

The frozen previous rule transfers to the genuine Alcabitius opening:
intact 5→6/6 correct, both prologue/chapter edges recovered (1→2/2),
zero wrong. Zahel synthetic challenges provide the other five added
correct edges. Overall split recall 33→40/102, with unchanged false and
absent-direction edge counts in every scenario. The new bracket rule
had only three eligible geometric gap candidates across the entire
fresh panel collection, and abstained on all three. It independently
passes the relative safety check but **does not independently qualify
for improved recall**. The reciprocal baseline's errors remain, notably
on the short Arabic–Latin Biblical verse tests, where no real split
edges were recovered; no tuning on those results. All 896 fresh vectors
completed without truncation. No production promotion.

Next: develop a *partial 2:2 boundary bridge* using simulated boundary
shifts with known memberships on already examined works, not full
Cartesian expansion; separately test terminal gaps and weaker-anchor
cases. Compare diacritic-preserving and normalized Arabic inputs and
short-span versus chapter embeddings on these now-examined verse
panels, then reserve new TVTMS passages/independently mapped texts for
a further frozen qualification. Consider utilizing verified explicit
editorial reference layers separately from semantic matching; never
count reference-based alignments as semantic benchmark gains.

### Whole-excerpt comparability veto (Dec 30)

Do not assume that a reciprocal nearest neighbor means the two candidate
pools overlap: CSLS produces high-ranking competitors even on unrelated
excerpts. The earlier overlap gate only vetoed *new* split proposals;
baseline false edges could remain. The standalone
`semantic_excerpt_comparability.py` instead takes balanced unit-level
window scores and counts distinct strict reciprocal CSLS anchors, requiring
a raw score floor, both global runner-up margins, and count and fraction
of the smaller pool. It is independent of positions, reference labels,
and the path solver. A failing gate drops every candidate link; a passing
gate leaves the existing baseline untouched and may enable the unchanged
prior size-aware split extension (raw floor .84, outside margin .01,
member coverage .5). This is not a calibrated overlap probability.
Singleton pools have no reciprocal runner-up evidence and abstain.

Development reuses already examined Arabic–Latin *Liber de causis*,
Abū Maʿšar's *Abbreviation of the Introduction*, and Aristotle's
*Meteorology*, with exact pinned vector/input provenance. Fourteen
fixed scenarios per work include both-side omissions, merges, reversals,
permutations, offset excerpts and disjoint controls. Classify structural
overlap by editorial membership **only after scoring**; the natural
*Liber de causis* split can make some nominal even/odd controls overlap.
Cross-work controls are identity negatives, not adjudicated passage nulls.
Of 450 fixed policies, ten pass development. Freeze raw floor 0, strict
CSLS margin .005, at least three anchors and at least 10% of the smaller
pool. All 32 overlapping development scenarios pass; all ten actual
disjoint scenarios and all six different-work comparisons veto, while
all three same-work comparisons pass. No correct development baseline
links lost.

Fresh Latin–English qualification: Suetonius *Divus Julius*, first 16
shared numbered chapters, Maximilian Ihm and Alexander Thomson/J. Eugene
Reed, pinned Perseus canonical-latinLit revision
`b90cd90b1721c76bbf692540a9d006a2373c1e8a`. Both digital
editions individually declare CC BY-SA 4.0, exact bytes and Git blobs
verified. Exclude notes, lost-text markers and deleted readings; expand
abbreviations and keep corrected readings. The additional English
appendix is not a reviewed omission and is outside this sample.
No source text or vectors are committed. The initial local vector prefix
(142 real untruncated E5 windows) was scored before reading the remaining
Arabic–Latin work-identity results, using the same frozen policy.

| Panel | Gold edges | Reciprocal correct / wrong | Veto correct / wrong | Veto + extension correct / wrong |
|---|---:|---:|---:|---:|
| Examined Arabic–Latin development | 446 | 342 / 33 | 342 / 9 | 343 / 9 |
| Unseen Suetonius qualification | 129 | 119 / 11 | 119 / 1 | 127 / 1 |

Latin qualification retains every overlapping scenario and rejects all
four disjoint controls. The extension adds eight correct edges (including
eight additional split edges) without extra wrong or absent-direction
edges in any scenario, recovering 127/129 reference-membership edges,
98.4% recall versus 92.2% for reciprocal CSLS. The one remaining wrong
edge means neither exhaustive omission safety nor independent word-level
accuracy has been established. Scenario counts reuse the same 16
chapters, not independent trials.

Fresh Arabic–Latin work-identity qualification uses four previously unexamined
ALCorpus v0.4.0 pairs: Alexander of Aphrodisias (*On the Senses*),
al-Fārābī (*On the Intellect*), al-Kindī (*On Sleep and Dreams*), and
Sahl ibn Bishr (*On Elections*). All eight source witnesses are hash-pinned
and individually audited for CC BY-SA 4.0. Without shared numbered passage
addresses, each work is independently partitioned into eight contiguous
groups and sampled with up to six 32-word windows per group. These are
identity controls, not passage-level or independently adjudicated gold.
The frozen veto accepts 2/4 same-work pairs (Alexander and al-Kindī)
and 0/12 different-work pairs. It incorrectly rejects al-Fārābī and Sahl,
each with two supported anchors instead of three. The complete 526-window
run contains no truncated vectors and reproduces the Latin results exactly.
**Overall qualification fails** despite structural qualification passing.
Do not retune on these held-out cases; develop relative or multi-scale
coverage evidence on separate works and qualify on a further untouched
set. No production default promotion.

The opt-in research-only Dart wrapper (`tool/semantic_excerpt_veto.dart`)
uses the existing exact bounded-memory CSLS primitive. It preflights
2*n*m + min(n,m) score calls, makes at most one extra raw similarity
call per reciprocal anchor, and never materializes a dense matrix.
Guard and score-call budgets fail closed; tested on 80 deterministic
permutation/transpose trials, ties, singleton and both budgets.
Python and Dart gate decisions, supported counts, and surviving edges
agree exactly on 51 real development matrices and 14 Latin qualification
matrices; the full qualification agrees on all 30 matrices (including 16 Arabic–Latin
identity comparisons). No production reader behavior changes.

Receipts: [development](benchmarks/excerpt-comparability-development.json),
[Latin qualification](benchmarks/excerpt-comparability-latin-qualification.json),
[full qualification](benchmarks/excerpt-comparability-qualification.json),
[qualification source audit](benchmarks/excerpt-comparability-source-audit.json).

### ARI-06 — Greek–English failure analysis and window robustness (2026-12-30)

The earlier Greek–English aggregate is not a controlled language comparison.
The source audit ([receipt](benchmarks/parallel-robustness-source-audit.json))
counts 2,493 Greek and 4,759 English whitespace words in Aristotle's
*On Memory* (Beare). Parentheses contain 31 Greek words (1.2%) and 544
English words (11.4%); these are descriptive counts, not a reason to delete
the translator's text. Three manually inspected example references cross
Bekker columns (triangle, tune, dwarf); shared column labels are therefore a
structural proxy, not exhaustive semantic gold.

Compare the *same* eight Greek *Poetics* columns with English and German.
In three-window sampling, the intact baseline is 7/8 in English and 5/8
in German; window-level scaling reaches 8/8 and 7/8, respectively.
On separately annotated Ugarit short sentence pairs the English baseline
is 13/24 and Latin 23/24, with no wrong accepted links in either intact
sample. Those Greek inputs differ, so this is not a language-controlled
comparison. Ugarit annotations are CC BY-SA, for local benchmarking only.

The new offline diagnostic encodes nonoverlapping 24-whitespace-word
windows using the pinned MIT E5-small model and one consistent query
prompt. A separate label-free encoder input is bound by SHA-256 to a
reference/scenario manifest. Compare balanced bidirectional best-window
pooling, centroid, strongest-two-thirds trimmed pooling, window-level
CSLS before pooling, per-pool centering followed by renormalization and
pooling, and a balanced/centroid blend. Unit-level CSLS and reciprocal
matching follow. All policies are position- and reference-blind; labels
are used only for scoring. Synthetic cases include independent omissions,
contiguous omissions, adjacent swaps, arbitrary permutations, damaged
tokens, mixed corruption, and disjoint negatives. No edition is changed.
All complete vector caches validate model, prompt, exact input and
sequence hashes, vector count, normalization, dimension and truncation.

| Full-window diagnostic (same model) | Repeated expected links | Balanced correct / wrong | Window-scaled correct / wrong | Centered correct / wrong |
|---|---:|---:|---:|---:|
| *Poetics* Greek–German, 324 windows | 61 | 44 / 4 | 61 / 4 | 61 / 5 |
| *Poetics* Greek–English, 311 windows | 61 | 44 / 1 | 60 / 3 | 61 / 3 |
| *On Memory* Greek–English, 402 windows | 68 | 24 / 11 | 51 / 4 | 63 / 7 |

Intact *On Memory* improves from 3/9 (one wrong) to 7/9 or 9/9 (zero
wrong). The German *Poetics* target-damage case improves from 1/8 to 8/8,
both damaged from 2/8 to 8/8, mixed from 1/4 to 4/4. Full English *Poetics*
improves from 6/8 intact to 8/8, both damaged from 4/8 to 7/8 or 8/8.
But disjoint wrong edges increase: German *Poetics* 2 → 4 (both methods),
English *Poetics* 1 → 2 (both), and *On Memory* 1 → 2 or 4.
Full-window results are exploratory (previously seen works), not
qualification. See [German Poetics](benchmarks/parallel-robustness-full-poet.json),
[English Poetics](benchmarks/parallel-robustness-full-Poet-eng.json) and
[On Memory](benchmarks/parallel-robustness-full-Mem.json).

The compact experiment uses at most three evenly spaced windows per
unit; it is a separate resource-constrained protocol, not a substitute
for full-window evidence. On the *same* 71 compact *On Memory* windows,
E5-small balanced obtains 14 correct / 26 wrong (2/9 intact), E5-base
balanced 7 / 17 (1/9 intact) and E5-base trimmed 15 / 11 (2/9 intact).
Neither larger-model performance nor the alternate scoring is qualified.
[Small](benchmarks/parallel-robustness-mem-small.json) /
[base](benchmarks/parallel-robustness-mem-base.json).

#### Frozen guard evaluation

Require nondecreasing correct links and no increase of wrong or
absent-direction edges **in every scenario**, plus positive total gain.
The first grid has 688 policies (baseline-preserving extensions and
consensus repairs); the second grid has 1,712 (additional pairwise
consensus repairs). Six examined development panels include Aristotle
Greek–English and Greek–German, Averroes Arabic–Latin, and Ugarit
Greek–Latin and Greek–English. Two untouched Greek–English works are
reserved for the first transfer (*De Interpretatione*, *Movement of
Animals*); only after that failure are they included in the second
development selection, with a second untouched transfer (*On Indivisible
Lines*, *Sophistical Refutations*). Selection is frozen before each
transfer, with exact receipt and vector hashes. No position/reference
anchors enter the scorer.

| Compact split | Repeated expected | Baseline correct / wrong | Selected correct / wrong | Per-case gate |
|---|---:|---:|---:|---|
| First development (421 distinct vectors) | 650 | 455 / 66 | 468 / 63 | Pass on development only |
| First transfer (126 vectors) | 122 | 58 / 16 | 59 / 16 | Fail |
| Second development (same examined sets) | 772 | 513 / 82 | 525 / 80 | Pass on development only |
| Second transfer (131 vectors) | 122 | 48 / 12 | 50 / 17 | Fail |

The first selected policy (215 eligible) requires two consensus
anchors, raw floor .84, window margin >0, centered margin >.02 and
overlap at least .25. The first transfer adds a wrong/absent-source
edge in one *De Interpretatione* scenario, despite unchanged aggregate
wrong count. The second development (521 eligible) chooses centered
margin >.04; transfer to *On Indivisible Lines* loses a correct edge
in source omission and adds wrong edges, including in the intact case.
All examined and failed receipts are retained:
[development](benchmarks/parallel-robustness-development.json),
[transfer](benchmarks/parallel-robustness-qualification.json),
[second development](benchmarks/parallel-robustness-refinement.json),
[second transfer](benchmarks/parallel-robustness-confirmation.json).

**No robustness policy is qualified for default promotion.** Do not
reuse these ten examined panels as fresh confirmation. Next: use all
windows where feasible, separate unrelated candidate rejection from
reranking, test directional support and split/merge evidence, and
qualify on unseen works/translators with independent natural span
annotations. Keep independently matched short sentences, natural
translation omissions and synthetic permutations separate; never claim
word-level accuracy from column identifiers. The separate Arabic–Latin
length-support qualification above remains valid for its own protocol.

#### Reproduction (free local compute)

Input filenames and edition checks are given by
`tool/prepare_parallel_robustness.py` and
`tool/prepare_parallel_stress.py`; use the immutable sources recorded in
the receipts. The existing Dart diagnostic encoder writes one cache per
manifest. SciPy/NumPy are optional local diagnostic dependencies (not
added to application/hosted CI requirements). No source texts, model
weights or embedding vectors are committed or published.

```sh
python tool/prepare_parallel_robustness.py /tmp/local-editions /tmp/robust --limit 3
python tool/prepare_parallel_robustness.py /tmp/local-editions /tmp/robust --limit 3 --confirm-only
python tool/prepare_parallel_robustness.py /tmp/local-editions /tmp/robust --full-controls-only
dart compile exe tool/encode_tatoeba_retrieval.dart -o /tmp/encode
/tmp/encode /tmp/robust/development/encoding.json /path/to/e5-small.gguf /tmp/dev.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_parallel_robustness.py /tmp/robust/development /tmp/dev.jsonl > /tmp/dev-receipt.json
/tmp/encode /tmp/robust/qualification/encoding.json /path/to/e5-small.gguf /tmp/qual.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_parallel_robustness.py /tmp/robust/qualification /tmp/qual.jsonl --development-receipt /tmp/dev-receipt.json > /tmp/qual-receipt.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_parallel_refinement.py refine /tmp/robust/development /tmp/dev.jsonl --receipt /tmp/dev-receipt.json --examined /tmp/robust/qualification /tmp/qual.jsonl /tmp/qual-receipt.json > /tmp/refined.json
/tmp/encode /tmp/robust/confirmation/encoding.json /path/to/e5-small.gguf /tmp/confirm.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_parallel_refinement.py confirm /tmp/robust/confirmation /tmp/confirm.jsonl --receipt /tmp/refined.json
```

For the full-window controls use `full-poet`, `full-Poet-eng`, and
`full-Mem` in the same standalone encoder/scorer commands. For the
E5-base control use `base-memory` and pass `--base` to both encoder
and scorer. The optional `reuse_parallel_vectors.py` preserves exact
verified vector prefixes and encodes only missing strings with the same
model/prompt; it never substitutes a new model or generates vectors.

### Distributed fine-window rescue and catalogue-relative retrieval (Dec 30)

The earlier whole-excerpt gate can reject genuine pairs when the coarse
partition does not coincide across languages. This follow-up compares a
second, order-free local scale: strict reciprocal CSLS at the fine-window
level, mapped back to coarse parent groups. A repeated phrase or many
windows in one parent cannot create multiple independent parent votes.
Require support on both sides, with the smaller of the two coverage
fractions, plus coarse reciprocal evidence. The Dart implementation
preflights the combined exhaustive comparison and summary-cell budgets
and returns only the original coarse links or no links. No production
behavior changes.

Independent sampling development uses four previously examined works
(*Abbreviation of the Introduction*, *Liber de causis*, Avicenna's
*On Generation and Corruption*, Aristotle's *Parts of Animals*). Fresh
qualification uses Ibn Rušd the Younger (*On the Active Intellect*),
Avicenna (*Logic: Isagoge* and *On Actions and Passions*),
al-Ġazālī (*The Aims of the Philosophers*) and Ibn Tūmart
(*Profession of Faith*). These editions are disjoint from the previous
work-identity qualification and selected before running the new gate.
Both sides partition the full verified TEI prose into eight equal-count
groups of 32-word windows; sample three evenly spread windows per group.
All 18 witnesses pin the registry's ALCorpus v0.4.0 bytes and individual
CC BY-SA 4.0 licence. The 432 distinct sampled windows (192 development,
240 qualification) are encoded locally without truncation. No source
text, vectors or numeric parity fixtures are committed. The sparse
samples represent work identity only; common themes, translation scope,
and unrelated excerpts within the same work remain possible.

The 960 fixed multiscale policies are screened against the previous
42 structural stress cases and both development identity rosters.
Require no lost correct, no added wrong baseline edges, every
overlap accepted, all disjoint controls vetoed, and zero different-work
accepts. Of these, 148 policies satisfy safety; select maximal genuine
work accepts, fewer rescues, then stable grid order. The selected
policy keeps the earlier coarse criterion or rescues with at least two
coarse anchors, fine cosine floor .72, strict CSLS margin .01, at least
two distinct groups on each side and at least 50% coverage **on both
sides**. All three development structural panels keep their earlier
results. The selected gate misses three of seven development identities,
so is not qualified. The old qualification is replay only; neither
it nor the subsequent new qualification was used to choose parameters.

| Whole-work identity panel | Earlier genuine accepts | Multiscale genuine accepts | Earlier false accepts | Multiscale false accepts |
|---|---:|---:|---:|---:|
| Development (two rosters) | 4/7 | 4/7 | 0/18 | 0/18 |
| Prior qualification replay | 2/4 | 4/4 | 0/12 | 0/12 |
| Fresh sampled qualification | 2/5 | 3/5 | 1/20 | 1/20 |

The new rescue recovers Ibn Rušd the Younger, while Avicenna's logic
and actions/passions pairs already pass. Al-Ġazālī and Ibn Tūmart still
fail; the false Avicenna actions/passions → al-Ġazālī work-identity
accept was already present in the earlier gate. No additional false
work accepts on either panel, but **overall qualification fails**.
These are edition-identity controls, not independently adjudicated
word, passage or omission labels. The Suetonius replay retains all
earlier structural decisions (no correct loss or additional wrong).
Dart and Python match exactly on 67 development + 30 old replay +
25 fresh qualification matrices, including strict ties, transposes,
fine permutation and resource budgets.

Separately, catalogue-relative retrieval uses mean or balanced top-k
fine-window similarity scores across candidate works, strict reciprocal
direct or CSLS work rankings and explicit score/margin abstention.
This is only meaningful with a candidate roster. Score intact, every
single-source/target omission and disjoint candidate subsets; require
zero false selections for development policy selection. Best safe
development policy is direct balanced-top-1 with raw floor .86 and
strict margin >0. Intact recall 6/7 and 36/43 repeated scenario links,
zero false; full development recall not achieved. On old replay,
3/4 intact, 22/28 scenario correct with seven false; on new qualification
2/5 intact, 18/45 correct and seven false. This method is not suitable
as an absolute overlap veto or catalogue production default.

Next: improve representative multilingual coverage (e.g. longer
overlapping encoder windows and bounded stratified sampling) and
contrast against same-topic/distinct-work negatives on separate
development inputs. Then freeze and test independently adjudicated
passages and further untouched editions. Do not tune on the five new
qualification works and describe them as held out.

Reproduction: use `tool/prepare_multiscale_identity.py <local-tei> development <out>`
and likewise `qualification`; encode the manifest with the existing
pinned E5 diagnostic. Run `benchmark_multiscale_comparability.py development
<development-out> --historical-cache <prior-caches>` then qualification
with `--development-receipt`. Run `benchmark_work_retrieval.py` with the
same arguments. Use replay and `--previous-qualification` pointing
at the previously prepared Suetonius/Arabic local scratch to replay the
old data. The research prerequisites are pinned in
`tool/requirements-benchmarks.txt`.

Receipts: [multiscale development](benchmarks/multiscale-comparability-development.json),
[replay](benchmarks/multiscale-comparability-replay.json),
[fresh qualification](benchmarks/multiscale-comparability-qualification.json);
[development source audit](benchmarks/multiscale-comparability-development-source-audit.json),
[qualification source audit](benchmarks/multiscale-comparability-qualification-source-audit.json);
[catalogue development](benchmarks/catalogue-retrieval-development.json),
[replay](benchmarks/catalogue-retrieval-replay.json),
[qualification](benchmarks/catalogue-retrieval-qualification.json).

CI follow-up: concurrent main commit c033a3c added a digest-specific,
reviewed-metadata exception for the exact earlier 530,191-byte
development receipt. Preserve that receipt and its qualification hashes
verbatim, rather than rewriting the receipt or widening the general
size gate. New receipts are each below 512 KiB. The existing CI tool
test step installs the pinned NumPy dependency in an isolated venv;
no additional hosted jobs or app dependencies. The two inherited
collection formatting errors are corrected without changing values.

### Partial 2:2 boundary repair and Arabic vocalization (ARI-06)

The previous *De plantis* II.6–7 benchmark contains the genuine
three-edge relationship VI→VI, VII→VI, VII→VII (not a Cartesian 2:2).
Arabic paragraph 206 starts VII while Latin paragraph 206 ends VI;
fixed 32-word windows obscure this short crossing. We now generate
additional first/last **paragraph** edge windows (up to 32 words), with
no paragraph identifiers in the semantic scorer. For other chapter
pools the first/last existing windows supply edge evidence. The
reciprocal baseline and all previously accepted links are preserved.

`semantic_boundary_bridge.py` compares the cross-boundary pair with
both original boundary choices, the opposite cross direction and
global competitors. A missing diagonal must sit in an exact, closed
1:1 reciprocal-anchor gap and have independent trimmed interior
evidence. Occupied/crossed endpoints and competing hypotheses abstain.
Never propose the unsupported fourth edge. The first 324-policy grid
included both already anchored diagonals and closed missing-diagonal
gaps; **none passed** the per-scenario no-added-wrong/absent-edge test.
The initial failure is retained, not erased by the second experiment.

On development only, separate the closed-gap hypothesis (which permits
more contextual evidence under the strong geometric constraint). The
972-rule second grid tests stronger opposite-direction contrast and
broader global-loss caps. 668 pass relative safety. The frozen choice:
positive anchor margin, boundary margin >.005, global loss ≤.06,
absolute cosine ≥.78, trimmed interior margin >−.04, opposite
cross-direction margin >.025, closed-gap only. The relatively weak
interior floor is explicitly a development heuristic, not confidence
calibration. Evidence is derived from the same model, not independent
neural model agreement.

Development includes the 11 previously examined historical panels,
normalized versions of the three older Bible panels, existing
negative controls and 120 additional synthetic one/two-window boundary
shifts (both directions/sides, plus omission and reversal variants).
Moved windows retain exact membership in the evaluator; synthetic
shifts are not new natural gold. The 235-scenario gate yields:

| Development comparison | Correct / gold | False | Split correct / split gold |
|---|---:|---:|---:|
| Reciprocal baseline | 1,333 / 2,026 | 133 | 553 / 1,112 |
| Frozen prior length + bracket | 1,374 / 2,026 | 140 | 594 / 1,112 |
| New closed boundary bridge | **1,408 / 2,026** | **140** | **628 / 1,112** |

The earlier stacked experimental policy itself adds seven wrong links
on this harder development set relative to reciprocal CSLS: the new
bridge's safety is **incremental relative to that policy**, not a
claim that the combined earlier system is safe versus reciprocal CSLS.
The 34 new correct links have no new wrong/absent edges in any
development case. In the actual *De plantis* II.6–7 replay,
**1→3/3 true boundary links** (intact 9→11/11 overall; zero wrong).
As this work was already examined, this achievement is development
evidence, not independent confirmation.

#### Independent normalization and boundary qualification

Five new genuine 2:2 verse-boundary passages were selected before
scores: Matthew 20:4–5, Acts 24:18–19, Romans 3:25–26 and 7:9–10,
and 2 Corinthians 10:4–5. The STEPBible TVTMS CC BY 4.0 introductory
merge note independently identifies these verse-boundary differences;
actual pinned public-domain AVD/Vulgate verse content was checked to
establish the exact cross edge and adjacent context. This is a
documented verse-boundary proxy, not reviewed word/span gold. The
four off-diagonal links from earlier Arabic verse to later Latin
verse, and the one reverse-direction link, are explicit in the
[source audit](benchmarks/boundary-bridge-source-audit.json).

The Arabic encoder-only normalization experiment removes vocalization
marks and folds alif wasla to plain alif, while preserving letter
hamza/madda and the original display/source text. Identical Latin
windows and unchanged strings are deduplicated across views. Previous
three verse panels are development: normalization improves aggregate
reciprocal correct 42→67/104, wrong 37→23, but **fails case-by-case
safety** (including absent-direction errors). This is why it is not
promoted globally.

Fresh raw and normalized views, 34 scenarios each including four
cross-work negatives per view (68 total). All 201 unique fresh
embeddings and 157 auxiliary development embeddings are untruncated.

| Fresh comparison (same 128 reference edges per view) | Correct | Wrong | Split-cluster correct / 60 |
|---|---:|---:|---:|
| Raw reciprocal / stacked | 55 | 45 | 12 |
| Normalized reciprocal | 83 | 24 | 24 |
| Normalized with prior + new bridge | 84 | 24 | 25 |

The normalization comparison passes the relative safety gate in **all
34 matched fresh scenarios**, including cross-work negatives. Intact
five-panel retrieval improves 16→25/36 correct, 2→0 wrong; split-cluster
coverage 3→6/15. However, the actual off-diagonal cross edges remain
**0/5** on both views. The bridge adds no independent links over the
preceding frozen policy in these 68 scenarios (139→139/256 correct,
69→69 false over both views). Thus new bridge incremental recall does
not independently qualify. Normalization is promising, independently
improved aggregate performance and passed fresh relative safety, but
earlier development failures preclude a universal default. No reader
promotion.

Reproduce with the existing pinned TEI and Bible inputs/caches, the
prior eleven panel manifests, plus the bundled edge/normalization
manifests. Source text and vectors remain local; CC BY-SA ALCorpus
material is not republished, and no new dependencies or paid jobs.

```sh
python tool/prepare_boundary_bridge_panels.py /tmp/ari06 /tmp/local-tei
for stage in dev fresh; do
  /tmp/tatoeba-encode "/tmp/ari06/bridge-$stage/encoding.json" /path/to/e5-small.gguf "/tmp/ari06/bridge-$stage-vectors.jsonl"
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_boundary_bridge.py development /tmp/ari06 --initial-grid
OPENBLAS_NUM_THREADS=1 python tool/benchmark_boundary_bridge.py development /tmp/ari06 > /tmp/bridge-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_boundary_bridge.py qualification /tmp/ari06 --development-receipt /tmp/bridge-dev.json
```

Receipts: [initial failed grid](benchmarks/boundary-bridge-initial-development.json),
[refined development](benchmarks/boundary-bridge-development.json),
[frozen independent qualification](benchmarks/boundary-bridge-qualification.json).

Next: independent short clause/prefix/suffix views near authentic verse
boundaries, where the actual cross can be a two-word phrase, and
consensus-gated raw/normalized support instead of unconditionally
replacing raw retrieval. Evaluate no-added-wrong controls including
unmatched and displaced boundaries, reserve new independent natural
split examples, and keep explicit editorial reference alignment
separate from model-only evaluation.

### ARI-06 — short-span boundary evidence and paired Arabic views

The earlier fixed-window boundary bridge recovered the known Plants II.6/7
split but recovered no cross edge in the five independent Biblical
2-to-2 panels (which are now development, not new validation). This
experiment compares fixed eight-word coarse windows with two- and
five-word heads/tails and the first/last punctuation-delimited clause
(capped at eight words). Arabic vocalization and alif wasla are normalized
only in the second comparison view; the original reading is unchanged.
Both views use the same pinned multilingual E5-small model; their agreement
is therefore complementary evidence, not independence of models.

The source audit reserves nine previously unscored AVD/Vulgate passage
panels with ten actual off-diagonal edges, including the two adjacent
shifts in 2 Corinthians 8. TVTMS documents the boundary variations; the
cross direction was checked against both witnesses and surrounding
verses before scoring. The independently published boundary notes plus
manual reference memberships are a verse-overlap proxy, **not** gold
word-level translation spans. The two edition families are unchanged;
the holdout consists of new passages, not new translators or genres.
No source text, embeddings or protected edition is bundled.

The additive consensus requires a normalized reciprocal unit, low raw
competition loss, shared reciprocal anchors, local ordering and no
claimed endpoint. The additive crossing gate compares exactly the same
short-span scale pair in both views; it requires opposite-direction
contrast, local contrast against the two expected diagonal boundary
choices, and bounded global loss. Common coarse anchors and conflicting
endpoint hypotheses constrain geometry; no full 2-to-2 clique is forced.
The development grid includes double, closed, terminal and weak anchor
geometries. Both the preceding bridge stack and the simpler raw reciprocal
baseline are measured, and the separately pre-registered strict
bracketed consensus is scored independently. Every development scenario
must add zero false or absent-direction links. No held-out tuning.

| Policy | Development correct / false (468 gold; 88 scenarios) | Qualification correct / false (377 gold; 99 scenarios) |
| --- | ---: | ---: |
| Raw reciprocal | 197 / 134 | 213 / 77 |
| Previous raw bridge stack | 197 / 134 | 214 / 78 |
| Normalized reciprocal | 309 / 68 | 249 / 59 |
| Previous normalized bridge stack | 310 / 69 | 255 / 59 |
| Consensus over raw reciprocal | 221 / 134 | **226 / 77** |
| Strict bracketed consensus over raw reciprocal | 203 / 134 | **223 / 77** |
| Consensus + short clause gate over raw reciprocal | 227 / 134 | 228 / 80 |
| Consensus over previous raw stack | 221 / 134 | 227 / 78 |
| Consensus + short clause gate over previous raw stack | 227 / 134 | 229 / 81 |

The frozen consensus added **24 / 13 correct edges** on dev/fresh and
zero wrong or absent-direction links in every scenario relative to
the raw reciprocal baseline. Split-member coverage rose 24→38/156
and 62→73/197 respectively. On the nine intact held-out panels,
correct links rose 32→36/55, with two false links unchanged. The strict
alternative also passed every scenario (+6/+10 correct links). These are
relative improvements over a fallible baseline, not evidence of perfect
precision. The preceding raw stack itself added one wrong edge on the
fresh cases, so the raw-reciprocal-derived consensus is the appropriate
comparison. Unconditional normalization improved aggregates but
violated per-scenario safety on five dev and nine fresh scenarios.

The short-clause stage recovered two of five real development
crossings (Matthew 20 and Acts 24), previously zero, and one of ten
fresh crossings (Luke 1). However, it added three fresh false edges
(Luke 6 intact, Romans 9 internal-target omission, 2 Corinthians 8
disjoint-reverse); **reject the clause stage**. The stricter consensus
and ordinary consensus recover no actual off-diagonal crossing edges
on the new intact panels; improvements in split-member coverage are
not the same thing. The normalized previous stack reached two of ten
crossings but failed scenario-level safety. No reader promotion,
including for the consensus: first test it on independent historical
translators and longer Arabic–Latin scholastic units. Preserve the
earlier Liber de causis IV and Plants II.6/7 research receipts unchanged.

288 consensus policies, 972 clause policies and 36 pre-registered
strict consensus policies were evaluated on the eight dev panels.
The nine fresh panels were scored once with the frozen policy.
All 2,256 unique-input windows across the two runs were verified
against the pinned manifests/model and no vector was truncated;
373 exact input vectors were reused from earlier verified receipts.

Reproduce with prior Bible and bridge caches as described above,
the pinned eBible and TVTMS inputs, and the same E5 GGUF:

```sh
python tool/prepare_clause_boundary_panels.py /tmp/ari06
for stage in dev fresh; do
  /tmp/tatoeba-encode /tmp/ari06/clause-$stage/encoding.json /path/to/e5-small.gguf /tmp/ari06/clause-$stage-vectors.jsonl
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_clause_boundary.py dev /tmp/ari06 > /tmp/clause-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_clause_boundary.py fresh /tmp/ari06 --development-receipt /tmp/clause-dev.json
```

Receipts: [source audit](benchmarks/clause-boundary-source-audit.json),
[development](benchmarks/clause-boundary-development.json),
[qualification](benchmarks/clause-boundary-qualification.json).

### Group-balanced pair-centred overlapping-window rescue (Dec 30)

The five previous work-identity qualification works are now explicitly
development (Ibn Rušd the Younger, Avicenna's *Logic* and *Actions and
Passions*, al-Ġazālī, Ibn Tūmart). The fresh work-identity roster reserves
Avicenna's *On the Soul*, *Metaphysics* and *On the Heaven* plus Averroes's
*Epitome of the Parva Naturalia*; the same-author and related-topic
negatives deliberately make this more challenging.

Split each independently verified full TEI witness into six equal
word-count strata. Take a centered contiguous 128-word block in each,
three 64-word windows with stride 32. Each witness yields 18 encodes
and 768 unique word positions. This is denser **local** context, not greater
whole-edition coverage than the previous 24 × 32-word sample; the sampled
fraction of a long work can be below 1%. Source revisions, exact byte
digests, credits, word counts and licence checks are in the audits.
All nine edition pairs are ALCorpus v0.4.0, CC BY-SA 4.0 (Tier B research
only); no source texts, vectors or parity fixtures are committed.

Subtract each excerpt's own group-balanced embedding mean (mean of
each parent group's mean), then L2-normalize the residuals; degenerate
residuals contribute zero. This removes part of the shared background
signal and retains variation within each side. Compare reciprocal
strict-CSLS coarse, fine and corroborated support, counting unique
parents on both sides, not overlapping windows as independent votes.
This is not a new encoder or a calibrated overlap probability. The Dart
research helper bounds both comparison work and residual allocation.

Freeze the prior multiscale raw gate and screen 2,160 predetermined
residual gates on four structural replays (56 scenarios) and two work
identity rosters (3 × 3 historical and 5 × 5 dense). Retain every prior
correct structural edge and every accepted genuine work; add no wrong
structural edges or newly accepted wrong work, pass all overlapping
scenarios and veto all disjoint scenarios. Of these, 412 policies pass
relative safety. The selected policy preserves the prior decision or
rescues with coarse centered cosine ≥ .10, strict two-sided CSLS margin
> .05, support from at least two groups and ≥ 50% coverage **on each
side**, and at least one original raw anchor.

| Development identity panels (same window inputs) | Prior | Centered rescue |
|---|---:|---:|
| Historical genuine accepts | 3/3 | 3/3 |
| Historical wrong accepts | 0/6 | 0/6 |
| Dense genuine accepts | 2/5 | 4/5 |
| Dense wrong accepts | 2/20 | 2/20 |
| Total genuine accepts | 5/8 | 7/8 |
| Total wrong accepts | 2/26 | 2/26 |

Dense rescue recovers Avicenna's Logic and Ibn Tūmart. Al-Ġazālī remains
missed; the prior gate wrongly accepts Ibn Rušd the Younger → Avicenna's
*Actions and Passions* and Ibn Tūmart → Ibn Rušd the Younger. All 56
structural cases keep their earlier decisions. Relative safety on the
same input is not a guarantee of absolute safety: the earlier sparse
five-work panel obtained 3/5 genuine and 1/20 wrong with the previous
policy. The new dense+centered comparison trades one additional wrong
accept for one additional genuine accept on those works. The development
gate is therefore **not qualified**.

The four untouched work identities produce 144 new untruncated vectors
(180 development + 144 qualification). Run only the frozen selected
policy; do not choose thresholds from the fresh results.

| Fresh identity panel (12 wrong-work controls) | Prior | Centered rescue |
|---|---:|---:|
| Genuine accepts | 3/4 | 3/4 |
| Wrong accepts | 3/12 | 4/12 |

The new false accept is Arabic *On the Soul* → Latin *Metaphysics*;
the genuine *On the Soul* pair is still missed. Earlier false accepts
are *Metaphysics* → *Epitome*, *On the Heaven* → *Epitome*, and
*Epitome* → *On the Heaven*. No earlier genuine acceptance is lost.
In the selection-independent but previously examined 14 Avicenna
*Generation and Corruption* structural scenarios, all pass/veto decisions
are unchanged (two overlapping scenarios still missed, zero disjoint
passes, no added false or lost correct structural links). This is a
**failed independent qualification**: the changed sampling and the
centered rescue cannot be promoted. Edition identity is only a proxy
for work comparability, not passage alignment or novel human gold.

Dart/Python exact decision parity holds on 90 development and 30 fresh
matrices, including 916 residual vectors and 240 synthetic transpose
trials. The source manifests and frozen development receipt reproduce
byte-for-byte. The next step is substantially better bounded coverage
for long works, stronger same-author and same-topic negative controls,
and independent genuine overlap/nonoverlap/partial annotations. Treat
the now-observed four identities as examined for any later tuning;
reserve distinct unseen identities and translators to confirm it.

Reproduction with existing pinned local TEI and historical diagnostic
caches (no hosted inference):

```sh
python tool/prepare_dense_identity.py /tmp/local-tei development /tmp/dense-dev
python tool/prepare_dense_identity.py /tmp/local-tei qualification /tmp/dense-qual
for stage in dev qual; do
  /tmp/tatoeba-encode "/tmp/dense-$stage/encoding.json" /path/to/e5-small.gguf "/tmp/dense-$stage/vectors.jsonl"
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_centered_comparability.py development /tmp/dense-dev --historical-cache /tmp/ari06 --prior-excerpt /tmp/previous-excerpt > /tmp/centered-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_centered_comparability.py qualification /tmp/dense-qual --historical-cache /tmp/ari06 --development-receipt /tmp/centered-dev.json
```

Receipts: [development](benchmarks/centered-comparability-development.json),
[frozen qualification](benchmarks/centered-comparability-qualification.json);
[development source audit](benchmarks/centered-comparability-development-source-audit.json),
[qualification source audit](benchmarks/centered-comparability-qualification-source-audit.json).
Add the Dart diagnostic regression to the existing tool test step only;
no new workflow job, dependency, HF upload or reader-default change.

### ARI-06 — Full-window directional coverage and complete split-block corroboration (Dec 30)

Follow-up to the failed three-window guard. Use **all** nonoverlapping
24-word windows, retaining the exact verified edition-local text. Develop
on the six previously examined multilingual panels and add both
directions of the *On Memory* / English *Poetics* cross-work control
(no edition correspondence by construction). Reference IDs are never
encoded; cross-work label namespaces exist only in the evaluator. The
first benchmark keeps the baseline reciprocal balanced-window unit-CSLS
and tests centered/window-scaled ranking, with separate directional
evidence. Each fine window chooses its unique best competing parent
group; ties abstain. A candidate's support is the **minimum of the
source and target support fractions**, so long parents cannot dominate
the vote. Require additional agreement of centered and window-scaled
reciprocal links across distinct parent groups to repair or abstain on
the pair. These are complementary views of one model, not independent
neural model agreement or calibrated probabilities.

Full development: 1,265 distinct E5-small vectors, zero truncation.
Of these 1,155 are exact-text/model/prompt verified vectors reused from
earlier caches (duplicate records agree bit-for-bit); 110 new vectors
are encoded. All caches bind the complete source sequence and model
digest. The 8,640-policy grid is frozen before scoring fresh works.
Require no lost correct and no added wrong/absent-direction edges in
any case, positive aggregate gain. Select fewest zero-gold negative
errors, highest gain, fewest wrong, then stable grid order. The 590
eligible policies are development only. The selected guard uses
window-scaled reciprocal candidates, raw balanced cosine floor .84,
at least .20 directional support in **both** views, at least two
consensus anchors, abstention if the guard fails and replacement of
conflicting baseline edges only. The previous multiscale gate was
included as an option but was not selected.

| Examined full-window panel | Baseline correct / wrong | Selected correct / wrong |
|---|---:|---:|
| *Poetics*, Greek–German | 44 / 4 | 56 / 0 |
| *On Memory*, Greek–English | 24 / 11 | 44 / 1 |
| Averroes, Arabic–Latin | 91 / 3 | 91 / 3 |
| Ugarit, Greek–Latin | 176 / 5 | 176 / 5 |
| *Poetics*, Greek–English | 44 / 1 | 55 / 0 |
| Ugarit, Greek–English | 93 / 24 | 94 / 17 |
| Two cross-work directions | 0 / 5 | 0 / 0 |
| **Total (650 repeated reference links, 62 cases)** | **472 / 53** | **516 / 26** |

Zero-gold wrong links decline 21→5: both cross-work directions and
all Greek–English/German Aristotle disjoint controls are vetoed;
two Arabic–Latin and three Greek–Latin disjoint errors remain.
The development gate is not proof of transfer.

#### Full-window split/merge transfer

Use the prior frozen Arabic–Latin length-support policy unchanged,
including raw absolute floor .70, vote scale 1, outside margin .01,
and two positive-margin supported baseline anchors. In addition to
simulated adjacent merges, omissions, reversals and permutations,
split actual parent windows at their midpoint; keep inherited reference
membership only in the evaluator. Both split pieces inherit a
structural label, not a claim of literal translation coverage. Short
independently annotated sentences are kept in the one-to-one
benchmark, not fabricated into long passages.

The optional routing matrix changes **which window wins against
outside competitors**, never the absolute raw similarity floor or the
reciprocal baseline. Compare the raw and centered routing under the
same preexisting policy, their strict intersection, and a new
complete-block corroboration. The latter preserves the raw extension,
relaxes its directional vote scale / margin only where the centered
view corroborates the *entire* 1:1, 1:2 or 2:1 block, requires both
anchor gates and abstains on conflicting additions. A half block
cannot masquerade as corroboration from a different proposed block.
The 36-policy development grid requires no correct losses or new
wrong/absent edges in any scenario, both versus reciprocal baseline
and fixed raw extension. The selected policy (33 eligible) uses raw
vote scale .25 with strictly positive outside margin, centered vote
scale .75, otherwise the prior absolute floor, distinct-member and
anchor conditions unchanged.

| Examined split/merge diagnostic | Correct / 484 | Wrong | Split-cluster correct / 220 |
|---|---:|---:|---:|
| Reciprocal baseline | 291 | 31 | 83 |
| Frozen raw length support | 298 | 31 | 90 |
| Centered routing only | 377 | 33 | 144 |
| Strict raw/centered intersection | 298 | 31 | 90 |
| Complete-block corroboration | **332** | **31** | **114** |

The unguarded centered view fails relative safety; the complete-block
policy gains 34 correct over raw extension and 41 over reciprocal
baseline, without new wrong/absent-direction edges on development.
No natural split, lexical or word-level gold is implied.

#### Frozen transfer: independently annotated sentence rows

In addition to the fresh historical works, reserve 16 unique Greek–English
and 16 unique Greek–Latin independently annotated Ugarit sentence pairs.
They come from the same annotation collections as the development
controls (not unseen works), but exact normalized text and reference
rows are disjoint from all six development samples, and the two
held-out sentence samples are also text-disjoint. The annotation
licence/source hash is checked through the earlier preparation
pipeline. The exact frozen full-window guard is used with no threshold
change; 111 actual embeddings, no truncation.

| Held-out sentence rows (20 synthetic scenarios) | Baseline correct / wrong | Selected correct / wrong |
|---|---:|---:|
| Greek–English (16 pairs) | 62 / 23 | 63 / 20 |
| Greek–Latin (16 pairs) | 120 / 4 | 120 / 4 |
| Total (246 repeated reference links) | **182 / 27** | **183 / 24** |

All cases pass the relative safety criterion; disjoint errors decline
6→3. This is a **modest positive held-out paired-sentence transfer**,
not universal passage-alignment qualification. Intact Greek–English
remains 8/16 correct, with two wrong, while Greek–Latin is 16/16 with
no wrong. The raw centered view gives 83 correct / 16 wrong across
the English scenarios, but is not the selected/frozen guard. These
are known paired-sentence references, not exhaustive word links or
natural omission gold. Do not select thresholds on these rows and
then describe them as untouched.

#### Frozen transfer: new historical translations

The held-out historical roster consists of eight evenly distributed
columns each of *De Anima* (Edwin Wallace, 1882), *Prior Analytics*
(A. J. Jenkinson, 1928), and the identical *Prior Analytics* Greek
columns with German (Eugen Rolfes, 1921). All five existing immutable
reader witnesses are checked for exact bytes, SHA-256, registry
edition and licence; no data is republished. The two directions of
*De Anima* / *Prior Analytics* English form additional new cross-work
controls. These works were not used in development. All 963 distinct
windows are actually encoded and untruncated. Bekker columns are
structural proxies, not independent exhaustive semantic annotations.

| Fresh one-to-one diagnostic (32 cases) | Baseline correct / wrong | Frozen selected correct / wrong |
|---|---:|---:|
| *De Anima*, Greek–English | 41 / 7 | 59 / 4 |
| *Prior Analytics*, Greek–English | 53 / 3 | 54 / 1 |
| *Prior Analytics*, Greek–German | 42 / 6 | 43 / 4 |
| Two cross-work directions | 0 / 4 | 0 / 2 |
| Total (183 repeated reference links) | **136 / 20** | **156 / 11** |

Intact *De Anima* improves 5/8→8/8 without wrong accepted links.
Zero-gold wrong links decline 9→4. However, the mixed English *Prior
Analytics* case gains one absent-source edge, and the reverse
cross-work control adds one wrong link (1→2). The frozen guard therefore
**fails per-case historical qualification**, notwithstanding +20
correct and −9 wrong aggregate. The independent sentence-row result
above remains separately valid.

| Fresh split/merge diagnostic (44 cases) | Correct / 315 | Wrong | Split-cluster correct / 144 |
|---|---:|---:|---:|
| Reciprocal baseline | 160 | 26 | 39 |
| Frozen prior raw length support | **173** | **26** | **45** |
| Centered routing only | 221 | 32 | 82 |
| Strict raw/centered intersection | 166 | 26 | 44 |
| New complete-block corroboration | 196 | 28 | 60 |

The prior raw length policy, originally developed and qualified on
Arabic–Latin chapters, **passes relative safety in every fresh
Greek–English/German synthetic case**: +13 correct, +6 split-cluster
correct, zero additional wrong or absent edges. This is a new
cross-language structural transfer of the earlier policy, not an
absolute zero-error claim. The new hybrid is stronger in aggregate
(+36 versus reciprocal baseline, +23 versus raw length extension)
but adds one absent-source and one absent-target wrong link in the
two *De Anima* omission scenarios, so its independent incremental
safety and qualification fail. No production defaults are changed.
Natural split/merge and independent word/span qualification are
still required.

The 1265 development + 963 historical + 111 separate sentence
windows total 2,339 distinct-per-panel-set verified encodes, of
which 1,184 are new this round (110 + 963 + 111); 1,155 are exact
reused vectors. No texts, vectors or model weights are committed.

Receipts: [full development](benchmarks/window-support-development.json),
[frozen historical qualification](benchmarks/window-support-qualification.json),
[independent sentence rows](benchmarks/window-support-sentences.json),
[split development](benchmarks/window-splits-development.json),
[split historical qualification](benchmarks/window-splits-qualification.json).

Next: retain the raw length heuristic as a qualified structural
research baseline, require natural clause/span gold before reader
promotion. Improve rejection of unmatched residual parents (including
omitted source or target) and same-topic cross-work controls; do not
refit on the examined Greek historical or Ugarit rows and call
them untouched. A dedicated short-sentence policy can use a separate
development roster and unseen annotations; the current full-window
policy has only marginal short-sentence gains.

Reproduce with the exact source URLs/hashes in the receipts and the
existing pinned E5-small encoder. Inputs use the established local
filenames from `prepare_parallel_stress.py` /
`prepare_parallel_robustness.py`; additionally fetch the five pinned
DA/APr witnesses as `DA-grc.json`, `DA-eng.json`, `APr-grc.json`,
`APr-eng.json`, `APr-deu.json`. No external service or paid compute
is required once the sources and model are available locally.

```sh
python tool/prepare_window_support.py development /tmp/local-editions /tmp/support-dev
python tool/prepare_window_support.py qualification /tmp/local-fresh-editions /tmp/support-qual
python tool/prepare_window_support.py sentence-qualification /tmp/local-editions /tmp/support-sentences
for split in dev qual sentences; do
  /tmp/encode "/tmp/support-$split/encoding.json" /path/to/e5-small.gguf "/tmp/support-$split/vectors.jsonl"
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_window_support.py /tmp/support-dev /tmp/support-dev/vectors.jsonl > /tmp/window-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_window_support.py /tmp/support-qual /tmp/support-qual/vectors.jsonl --development-receipt /tmp/window-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_window_support.py /tmp/support-sentences /tmp/support-sentences/vectors.jsonl --development-receipt /tmp/window-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_window_splits.py /tmp/support-dev /tmp/support-dev/vectors.jsonl --length-receipt docs/benchmarks/alcorpus-length-development.json > /tmp/split-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_window_splits.py /tmp/support-qual /tmp/support-qual/vectors.jsonl --length-receipt docs/benchmarks/alcorpus-length-development.json --development-receipt /tmp/split-dev.json
```

### ARI-06 — Exact-edge safety and multi-view residual transfer (Dec 30)

Follow up #279/#291 with a **strict individual-link safety check**, not
just an error count comparison. For each fixed scenario let `B` be the
baseline edge set, `P` the proposed edge set and `G` the reference edge
set. Require `(B ∩ G) − P = ∅` and `(P − G) − B = ∅`. A removed wrong
link cannot compensate for a new wrong link elsewhere; replacing one
correct link with a different correct link cannot conceal a recall loss.
This is relative safety, not a proof of absolute precision. Keep legacy
receipts reproducible and add a separate exact-edge replay.

The #291 replay on its original manifest/model/cache digests confirms
its sentence-row result (+1 correct, 3 wrong removed, no lost correct or
new wrong, 20 scenarios) and historical raw length-support transfer
(+13 correct, no new wrong or lost correct, 44 scenarios). The historical
one-to-one directional guard introduced two particular wrong edges and
removed eleven; the split hybrid introduced two wrong edges relative to
raw length support. Both remain unqualified. The previously examined
full-window development panel is also strictly safe for the frozen
policies. See [exact-edge replay](benchmarks/window-exact-edge-replay.json).

The new residual scorer retains **every baseline edge**. It compares
mutual strict winners of four score views on the unmatched endpoints:
balanced full-pool CSLS, window-scaled CSLS, centered pooled CSLS, and
balanced CSLS with k=3. These are correlated views of E5-small, not four
independent models. Original full-pool worst rank (including ties), raw
absolute cosine and residual margin still constrain every proposal;
conflicting additions abstain and neither reference IDs nor sequence
order influence the score. Anchor support uses distinct mutually agreed
baseline/centered/scaled edges (absolute balanced cosine ≥ .76 and
strict positive winner margins). Freeze each grid before evaluating a
new roster. A dedicated exact-edge test includes equal-count false-edge
swaps, lost-correct swaps, ties, conflicting residuals and label-blind
transposition. No model, source text or vectors are committed.

Round 1 used the six examined historical/annotation panels, cross-work
controls and the previously held-out Ugarit sentence rows as development.
The 1,440-policy grid retains 122 exact-safe improving policies; the
selected raw floor .84, ≥3 votes (both scaled and centered), residual
margin > .005, full-pool rank ≤3 and ≥2 anchors gains 24 correct on 896
reference links (654→678, 80 prior wrong unchanged).

The first independent retrieval roster adds 16 unique Greek–English and
16 unique Greek–Latin annotated Ugarit rows, excluding all previously
sampled passage-retrieval rows and normalized exact texts across the two
witnesses. The annotations are independent of these predictors, but the
source collections have been used for earlier word-level experiments;
this is not a new annotation project or an audited model-training holdout.
Additionally, sample eight verse references each from the Arabic Van
Dyck and Clementine Vulgate in Romans 12 and Ephesians 4 (public-domain
witnesses, independently checked identical chapter census and no chapter
exceptions listed in the pinned STEPBible TVTMS CC BY 4.0 map). These are
structural verse-reference proxies, not complete semantic span gold. Test
both cross-chapter directions as same-topic, zero-reference negatives.
All 167 actual E5-small windows are untruncated.

| First fresh roster | Baseline correct | Selected correct | New wrong |
|---|---:|---:|---:|
| Ugarit Greek–English | 68/123 | 73/123 | 0 |
| Ugarit Greek–Latin | 102/123 | 108/123 | 0 |
| Romans 12 Arabic–Latin | 29/61 | 29/61 | 2 |
| Ephesians 4 Arabic–Latin | 51/61 | 53/61 | 1 |
| Both cross-chapter directions | 0/0 | 0/0 | 2 |
| Total | 250/368 | 263/368 | 5 |

The sentence-row subset passes exact safety (+11 correct, 26 existing
wrong unchanged), but Arabic–Latin omissions and same-topic cross-work
negatives add five wrong edges: **the overall frozen rule fails**. No
promotion. Preserve the negative result and use these now-examined rows
only for subsequent development.

Round 2 extends the grid to stronger anchor census and coverage, including
all earlier full-window panels, the previously observed #291 historical
holds and the failed first-round independent roster as development. The
4,320-policy grid yields 715 exact-safe improving choices; freeze .84 raw
floor, ≥2 views, residual margin > .005, full-pool rank ≤2, ≥4 anchors and
anchor count / smaller candidate-pool size ≥ .40. Development improves
1040→1076/1447, 152 prior wrong unchanged. Source selection for the next
round is independent of model scores: another 16+16 disjoint Ugarit
retrieval rows and 8+8 new Arabic–Latin verse rows from Colossians 3 and
1 Corinthians 13 with two cross-chapter directions, checked against the
same independently pinned public-domain witnesses and TVTMS map.

| Second fresh roster | Baseline correct | Selected correct | New wrong |
|---|---:|---:|---:|
| Ugarit Greek–English | 79/123 | 79/123 | 0 |
| Ugarit Greek–Latin | 123/123 | 123/123 | 0 |
| Colossians 3 Arabic–Latin | 29/61 | 29/61 | 7 |
| 1 Corinthians 13 Arabic–Latin | 55/61 | 55/61 | 0 |
| Both cross-chapter directions | 0/0 | 0/0 | 0 |
| Total | 286/368 | 286/368 | 7 |

All 161 fresh encodes are untruncated. This round **fails**: higher
anchor coverage prevents any additional cross-chapter errors on this
roster, but an internally ambiguous passage still introduces seven
wrong edges across five scenarios. It adds no correct references. The
first frozen rule, replayed unchanged on the second roster after the
second scoring, also fails (+1 correct, +13 wrong). There is no positive
second-roster gain for either Greek short-sentence rule, although both
preserve all baseline links there. Neither policy is generally qualified.
The two fresh rosters contain 64 distinct Ugarit reference pairs and 32
verse-reference pairs, repeated only in the synthetic scenarios; 328
new model windows in total. The preexisting #291 raw length-support
structural result still passes exact relative safety; it is not evidence
for exhaustive natural span accuracy. Keep reader defaults unchanged.
Next: require independent local evidence for the residual itself, not
merely global anchor support; score unmatched/partially overlapping
parents against same-topic decoys and independently annotated natural
clauses. Evaluate a different encoder or lexical/word-level evidence
before another frozen transfer, with separate development and new
qualification sources. Do not treat either observed roster as untouched.

Reproduce locally with the pinned inputs and original E5-small encoder
(see #291 reproduction above; paths are illustrative):

```sh
python tool/prepare_strict_residual.py /tmp/local-editions /tmp/bible-sources /tmp/strict-fresh
/tmp/encode /tmp/strict-fresh/encoding.json /path/to/e5-small.gguf /tmp/strict-fresh/vectors.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_strict_residual.py development /tmp/support-dev /tmp/support-sentences --prior docs/benchmarks/window-support-development.json > /tmp/strict-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_strict_residual.py qualification /tmp/strict-fresh --prior docs/benchmarks/window-support-development.json --development-receipt /tmp/strict-dev.json
python tool/prepare_strict_residual.py /tmp/local-editions /tmp/bible-sources /tmp/strict-fresh2 --generation 2
/tmp/encode /tmp/strict-fresh2/encoding.json /path/to/e5-small.gguf /tmp/strict-fresh2/vectors.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_strict_residual.py development /tmp/support-dev /tmp/support-sentences /tmp/support-qual /tmp/strict-fresh --generation 2 --prior docs/benchmarks/window-support-development.json > /tmp/strict-dev2.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_strict_residual.py qualification /tmp/strict-fresh2 --generation 2 --prior docs/benchmarks/window-support-development.json --development-receipt /tmp/strict-dev2.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_strict_residual.py qualification /tmp/strict-fresh2 --prior docs/benchmarks/window-support-development.json --development-receipt /tmp/strict-dev.json
OPENBLAS_NUM_THREADS=1 python tool/audit_window_edge_safety.py /tmp/support-dev /tmp/support-sentences /tmp/support-qual --directional-receipt docs/benchmarks/window-support-development.json --split-receipt docs/benchmarks/window-splits-development.json
```

Receipts: [first development](benchmarks/strict-residual-development.json),
[first qualification](benchmarks/strict-residual-qualification.json),
[second development](benchmarks/strict-residual-v2-development.json),
[second qualification](benchmarks/strict-residual-v2-qualification.json),
[first policy on second roster](benchmarks/strict-residual-v1-second-replay.json).
No hosted models, added workflow jobs or changes to source publication.

### ARI-06 — Lexical and second-checkpoint corroboration (Dec 30)

Follow up the two failed residual policies in #296. Rather than relaxing
residual thresholds or relying on excerpt anchor census alone, require a
candidate to receive additional evidence against the **entire original
candidate pool**. The reciprocal balanced E5-small links are immutable;
only unused source/target endpoints can be added. Original small-model
raw cosine and pessimistic full-pool rank remain explicit guards. Every
corroborating view must be a strict full-pool reciprocal winner with a
positive bidirectional gap, not a match forced by removing used endpoints.
Conflicting proposals abstain. Exact safety checks individual edge sets:
no newly wrong edge and no previously correct link lost in any case.

Two types of corroboration are assessed:

- **Lexical:** local bilingual associations from pinned, separately
  selected training sources. Ugarit uses only sure token links in the
  40 previously examined retrieval rows per Greek–English/Latin pair.
  Arabic–Latin uses separately verified same-numbered, same-census
  chapters with no listed TVTMS exception, excluding all queried books:
  3,494 verse pairs from Genesis, Exodus, Matthew, Mark, Luke and Acts.
  A separate medieval table uses 350 unique shared editorial paragraph
  IDs from *On Plants* and Averroes's Middle Commentary on De interpretatione.
  These verse/paragraph pairs provide weak co-occurrence evidence, not
  manual word translations. Exact normalized queried unit text is removed
  from training across all three bundles before fitting; no evaluation
  link labels are used for that removal. Each association uses document
  presence counts, positive normalized PMI times Dice, minimum support,
  and common-word exclusion. Unicode normalization includes Arabic marks,
  mild Arabic proclitic handling and Latin i/j, u/v variants. Passage
  scores use maximum weight matching over distinct normalized words, not
  repeat counts. The two Arabic–Latin lexical tables are scored separately.
- **Checkpoint:** additional independent *scoring* by the pinned MIT
  E5-base GGUF (768 dimensions, revision
  `da4250447f282af221d862c22984cfdcab15c637`, SHA-256
  `30d86626b15209ccabd0ff286153b32cfa3e7509e787a8e7d85d031275722abf`),
  using the same full windows and exact query prompt as small. E5-small
  and E5-base are different checkpoints in the same model family, not
  independently trained model families or calibrated probabilities.

Train lexical tables before development; freeze the best exact-safe
improving policy in each of four predeclared families (lexical only,
checkpoint only, intersection, either). The previously examined first
and second #296 rosters are development only; no refit on the third
roster. Compare standalone E5-base reciprocal links separately, including
lost correct/new wrong edges, rather than assuming a larger checkpoint
is automatically more accurate. All source texts and tables are local;
only digest-bound training metadata and aggregate/reference-edge receipts
are committed. No additional dependencies or runtime changes.

The third roster is selected without similarity scores: 12+12 additional
Ugarit Greek–English/Latin annotated sentence pairs (excluding all prior
retrieval rows and normalized exact texts across the two collections),
eight references each in James 2 and 1 John 3 in the same pinned public-
domain Van Dyck/Vulgate witnesses, and six complete short Arabic–Latin
paragraphs from Abū Maʿšar's *Book of Religions and Dynasties* (*De magnis
coniunctionibus*), tractatus I, differentia 4, using the CC BY-SA 4.0
AlCorpus v0.4.0 TEI edition. Check the hierarchy and matching eleven
numbered paragraphs in both witnesses, then evenly sample six of the
short pairs bounded at 110 words on both sides. Test both directions of
James/1 John and 1 John/Albumasar as unrelated-reference negatives.
Ugarit is an independent annotated retrieval reference collection, but
older word-level experiments used the same collection; model-training
exclusion is not independently audited. Bible and AlCorpus references
are structural proxies, not exhaustive natural semantic-span gold.

Both checkpoints use 328 previously pinned full development windows
and 167 new full qualification windows, without truncation. No source
texts, vector cache, model weights, or derived lexical table are
published. The full qualification uses 46 original paired references
repeated under fixed omission, corruption, and order controls.

| Frozen rule | Development added correct / new wrong | Third-roster added correct / new wrong |
| --- | ---: | ---: |
| Lexical only | 22 / 0 | 7 / 2 |
| E5-base checkpoint only | 43 / 0 | 20 / 1 |
| Intersection (separately optimized) | 15 / 0 | 5 / 1 |
| Either | 58 / 0 | 26 / 3 |

Development baseline: 536/736 correct, 91 wrong. Third-roster baseline:
302/352 correct, 29 wrong. All four policies preserve every baseline edge;
none qualifies on the full third roster. The checkpoint rule alone adds
14 correct Greek–English and two Arabic–Latin Bible links with no new
wrong edge in those panels, but adds four correct and one wrong in
Greek–Latin. Every third-roster checkpoint cross-work negative stays
unchanged. Standalone E5-base yields 326/352 correct, 24 wrong; despite
this aggregate improvement it loses 11 earlier correct and adds 15 new
wrong edges, so a wholesale model replacement fails exact safety.

The lexical-only and checkpoint-only rules have disjoint new-wrong edge
sets in the third roster. Requiring agreement of those **two independently
selected frozen rules** (not the separately optimized intersection above)
recovers two correct edges with zero new wrong edges in a post-observation
replay. This is not qualification. Their conjunction is now tested
without refitting on a separate fourth roster: six additional annotated
Ugarit pairs per language pair, six verses each from Hebrews 11 and 2 Peter
1, and six complete short paragraphs from Albumasar I.2, with both
directions of the two cross-work controls. It has 30 original pairs and
112 full windows. Exact normalized query units (80) have zero overlap with
training or previous query units. Different references are used, but the
source collections and model family remain the same; this is not proof
of generalization to arbitrary editions or natural multilingual splits.

Reproduce locally (using the pinned input files from the prior receipts
and the original semantic diagnostic executable (compiled from tool/encode_tatoeba_retrieval.dart) as
`encode`; use a separate results directory):

```sh
python tool/prepare_dual_residual.py "$UGARIT" "$BIBLE" "$ALCORPUS" third
python tool/prepare_lexical_corroboration.py "$UGARIT" "$BIBLE" "$ALCORPUS" lexical dev1 dev2 third
# dev1 and dev2 are the complete, previously prepared #296 fresh bundles.
for bundle in dev1 dev2 third; do
  encode "$bundle/encoding.json" "$E5_BASE" "$bundle/base.jsonl"
done
encode third/encoding.json "$E5_SMALL" third/vectors.jsonl
python tool/benchmark_dual_residual.py development --bundle dev1 dev1/base.jsonl \
  --bundle dev2 dev2/base.jsonl --lexical lexical > development.json
python tool/benchmark_dual_residual.py qualification --bundle third third/base.jsonl \
  --lexical lexical --development-receipt development.json > third.json
# The fourth roster explicitly excludes the committed third-roster references.
python tool/prepare_dual_residual.py "$UGARIT" "$BIBLE" "$ALCORPUS" fourth --confirmation
encode fourth/encoding.json "$E5_SMALL" fourth/vectors.jsonl
encode fourth/encoding.json "$E5_BASE" fourth/base.jsonl
python tool/confirm_dual_agreement.py fourth --lexical lexical \
  --development-receipt development.json --third-receipt third.json \
  --ugarit "$UGARIT" --bible "$BIBLE" --alcorpus "$ALCORPUS" \
  --previous-bundles dev1 dev2 third > fourth.json
```

Fourth-roster result: **201/230 correct versus 200/230 baseline**, 29
wrong unchanged, +1 exact correct edge in *De magnis coniunctionibus* I.2,
zero newly wrong edges and zero lost correct edges across every panel and
all perturbation/negative cases. This passes the predeclared fourth-roster
research gate; the other language panels are unchanged. The modest gain
(+0.43 percentage points of case-weighted recall) is not evidence that the
rule is universally safe, nor a natural clause/span qualification. Retain
it as an alternative research policy only; do not activate it in the
reader. Next: independently annotated natural spans and differently
trained multilingual representations, with exact edge safety retained.

Total new local encodes: 279 E5-small qualification/confirmation windows
and 607 E5-base development/qualification/confirmation windows (886
vectors; all untruncated). All four reports are under `docs/benchmarks/`
with prefix `dual-residual-`. The source preparation and local lexical
audit are reproducible byte-for-byte; local vectors and source tables are
not included in the repository.
