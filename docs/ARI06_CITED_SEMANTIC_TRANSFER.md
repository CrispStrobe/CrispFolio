# ARI-06: unseen-translator semantic transfer and natural splits

The [2,503 edition-pinned reader intervals](ARI06_CITED_READER_RANGES.md)
supply independent **editorial retrieval references**. They are not exhaustive
human-annotated semantic/word links. This diagnostic uses the exact local
catalogue importer and checks both source file SHA-256 and pack SHA-256 against
the cited-reader receipt; it does not apply the reader citation lookup as a
semantic shortcut. The *Arabic and Latin Corpus* v0.4.0 sources are CC BY-SA
4.0, optional Tier B. Neither source text, embeddings, learned lexical table
nor model weights are committed or added to store builds.

## Translator separation and fixed scorer

- Fit a bilingual lexical table on 364 closed intervals from four other
  works (Gundisalvi, Avendauth, and the translation attributed to William
  of Luna), requiring document-level support across at least two works.
  The result contains 754 associations. Exact normalized development text
  is excluded from fitting; exact normalized held-out text overlap is zero.
- Select thresholds on Gerard of Cremona's Alexander and al-Fārābī and
  Constantine the African's Ibn al-Jazzār. The 15 adjacent interval blocks
  are selected evenly from length/tokenizer-eligible blocks without scores.
- Hold out **both** Hermann of Carinthia and John of Seville's *Great
  Introduction* translations and the shared Arabic witness, with 16 blocks
  per translation. These are unseen to this experiment's lexical fit and
  policy selection, not guaranteed unseen to E5 pretraining.
- Use the exact MIT multilingual E5-small Q8_0 reader checkpoint
  (SHA-256 `0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8`)
  and the existing tokenizer/encoder, 384 dimensions, query prompt, no
  truncation. Source and target candidates are independently shuffled;
  matcher inputs are vectors and lexical terms, never citations, translation
  IDs, positions, true split boundaries, or candidate labels.
- Immutable baseline: reciprocal full-roster CSLS k10. New candidates
  require full-pool competition, positive directional gaps, no conflicting
  new edge; split additions require both fine units to be unique top-two
  candidates for the same parent and their pooled vector to prefer that
  parent. The independent trained lexical evidence may corroborate this
  with distinct normalized terms. The model's pooled vector is **not** an
  independent encoder. The exact qualification gate is zero new false
  reference edges, zero lost baseline correct edges, and positive gain.

Each bounded pair is tested in complete, omission, disjoint same-work
distractor and one-to-two resegmentation rosters. Missing partners and
resegmentation are **synthetic controls** in this first experiment. Repeated
scenarios share the same source intervals, so their accumulated counts are
not independent observations or distinct text spans.

## Frozen development and unseen-translator transfer

Primary policy chosen from the 108-point development-only grid:
lexical family, cosine .68, directional/union gap .005, two-candidate
rank gap .005, nonnegative union gain, at least one lexical association.
All 90 development and 190 held-out distinct E5 vectors are untruncated.

| Panel | Reference edges | Correct baseline → new | Wrong baseline → new | New wrong | Lost correct |
| --- | ---: | ---: | ---: | ---: | ---: |
| Development (30 scenarios) | 210 | 109 → 120 | 24 → 24 | 0 | 0 |
| Hermann holdout | 232 | 66 → 67 | 45 → 45 | 0 | 0 |
| John holdout | 232 | 108 → 118 | 28 → 28 | 0 | 0 |
| Both held-out translators (22 scenarios) | 464 | 174 → 185 | 73 → 73 | 0 | 0 |

This improves held-out reference-edge recall from 37.5% to 39.9%,
with all baseline correct edges retained. The rather high absolute wrong
count in stress rosters is a limitation of the baseline, not a justification
to expose these links as certain.

## Genuine independently segmented translation test

Hermann and John cite different Arabic section granularities of the same
verified Arabic witness. There are 55 Hermann intervals that exactly equal
the union of two consecutive John intervals in Arabic token coordinates.
Ten groups fit the same no-truncation/whole-token limits. The benchmark
compares untouched Arabic broad ranges to actual Latin fine ranges and
vice versa. Unlike the preceding controls, these unequal scopes are not
artificially merged. Sixty untruncated E5 vectors; both directional
complete/omission/disjoint scenarios; 98 reference edges in eight scenarios.

**The primary policy failed this extra qualification.** Correct 39 → 39,
wrong 6 → 7, one new wrong edge in a missing-source roster and no correct
gain. The new false edge must not be hidden by the otherwise successful
synthetic-roster transfer. No production threshold or reader default is
changed.

A stricter policy was frozen from the original development grid after the
failure, before further text selection/scoring: at least two distinct
lexical matches, competition and rank gaps at least .015. From eligible
development-only points choose greatest exact-safe gain; 109 → 111 correct,
24 wrong unchanged. This is a new research policy, so evaluations on the
two already examined rosters are **replays**, not independent qualification.

| Stricter guard (replay / fresh test) | Reference edges | Correct baseline → guard | Wrong baseline → guard |
| --- | ---: | ---: | ---: |
| Previously examined synthetic holdout (replay) | 464 | 174 → 174 | 73 → 73 |
| Previously examined natural 1:2 test (replay) | 98 | 39 → 39 | 6 → 6 |
| Fresh natural 1:3 confirmation | 42 | 11 → 11 | 4 → 4 |

For the fresh confirmation, exact 1:3 or 1:4 shared Arabic intervals were
selected only if their token coordinates do not overlap **any** of the
earlier holdout or natural-test excerpts. There were 54 exact disjoint
candidates before the common length/tokenizer restriction; only three
natural 1:3 groups passed it. The 24 vectors are untruncated, normalized
text overlap with the earlier panels and training/development is zero.
The sample is small and the translators have already been examined, so it
is a fresh *text* confirmation, not a new unseen-translator qualification.
The stricter guard abstains on every extra edge in these three tests. It
removes the original added mistake on replay but provides no recall gain
in confirmation, and is likewise **not qualified** for reader promotion.

## Reproduce locally

The stage exporter uses the verified `ID.xml` source files and the
committed [reader receipt](benchmarks/ari06-cited-reader-ranges.json).
It checks the TEI translator statement, immutable download URI/revision,
source bytes, actual pack bytes, and exact token bounds. All exports and
vectors must stay in a private local directory. Sequential execution with
the existing encoder is supported; the large qualification rosters were
encoded in independent local shards and reassembled in their exact original
vector identity order, with sha256 and unit-norm/nontruncation checks.

```sh
dart compile exe tool/prepare_cited_semantic.dart -o /tmp/cited-prepare
dart compile exe tool/encode_tatoeba_retrieval.dart -o /tmp/cited-encode
R=docs/benchmarks/ari06-cited-reader-ranges.json
P=/tmp/cited-semantic
# SOURCES and E5 are verified local paths; use a new P directory.
for stage in train development; do
  /tmp/cited-prepare "$SOURCES" "$R" "$E5" "$stage" "$P/$stage"
done
/tmp/cited-encode "$P/development/encoding.json" "$E5" "$P/development/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_cited_semantic.py development "$P/train" "$P/development" > "$P/development.json"
# Freeze before preparing or scoring either held-out translator.
for stage in holdout natural; do
  /tmp/cited-prepare "$SOURCES" "$R" "$E5" "$stage" "$P/$stage"
  /tmp/cited-encode "$P/$stage/encoding.json" "$E5" "$P/$stage/vectors.jsonl"
  OPENBLAS_NUM_THREADS=1 python tool/benchmark_cited_semantic.py "$stage" "$P/train" "$P/development" \
    "--$stage" "$P/$stage" --frozen "$P/development.json" > "$P/$stage.json"
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_cited_semantic.py guard "$P/train" "$P/development" \
  --frozen "$P/development.json" > "$P/guard.json"
# The guard is frozen before new disjoint natural groups are prepared.
 /tmp/cited-prepare "$SOURCES" "$R" "$E5" confirmation "$P/confirmation" \
  "$P/holdout/encoding.json" "$P/natural/encoding.json"
 /tmp/cited-encode "$P/confirmation/encoding.json" "$E5" "$P/confirmation/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_cited_semantic.py confirmation "$P/train" "$P/development" \
  --confirmation "$P/confirmation" --frozen "$P/development.json" --guard "$P/guard.json" \
  --prior-holdout "$P/holdout" --prior-natural "$P/natural" > "$P/confirmation.json"
```

Receipts: [development](benchmarks/ari06-cited-semantic-development.json),
[unseen translators](benchmarks/ari06-cited-semantic-holdout.json),
[natural 1:2](benchmarks/ari06-cited-semantic-natural.json),
[stricter guard](benchmarks/ari06-cited-semantic-guard.json),
[fresh natural 1:3](benchmarks/ari06-cited-semantic-confirmation.json).
No hosted inference, workflows, or reader code changes. Next seek naturally
annotated omissions and disjoint translator/work families; test complementary
lexical *coverage of distinct parent terms* for split constituents rather
than raising scalar thresholds on already examined cases.
