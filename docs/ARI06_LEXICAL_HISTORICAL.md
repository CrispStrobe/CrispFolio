# ARI-06: cross-author lexical corroboration and genuine historical boundaries (2026-12-30)

**Qualified as an opt-in research candidate generator.** A frozen policy adds
six correct historical edges, zero newly wrong edges and zero lost correct
edges against the raw reciprocal baseline. It does not repair the 62 wrong
baseline edges in the new aggregate and does not justify default reader
promotion or a universal accuracy guarantee. Existing reader defaults are
unchanged. Use the independent candidate export for review, not automatic
publication.

## Independent evidence, training, and frozen cohorts

Arabic and Latin Corpus v0.4.0, pinned registry revision
`367369bf22532f512d5437ff9c759f08babc27b6`, DOI `10.5281/zenodo.21065898`.
Every witness's source digest and edition-level explicit CC BY-SA 4.0
licence are verified by the existing preparers. Full text and embedding
caches remain local; no new edition text, lexicon data or weights are
published. The three source audits record exact selectors, editions, hashes,
reference edges and credits. The source reference is independently verified
structural/paragraph-overlap evidence, not expert-annotated word-span gold.

Use the seven previously examined historical panels (60 paired units) as
lexical/development data. The first lexical induction attempt searches a
128-policy grid, finds **zero** policies safe on all development cases, and
selects a no-op. Do not score that failed development model on fresh data.
The expanded experiment adds 166 aligned lexical-only training units from
seven already examined works: Alcabitius (48), Nicolaus *Plants* (48),
Albumasar *Abbreviation* (7), Aristotle *Meteorology* (12), Zahel (11),
al-Battani (9), *Liber de causis* (31, verified Latin IV/IVb joined for
training only). The extra training sources are not new independent
qualification works. Training has 226 structural pairs before exclusions.

For **each** scenario, exclude both source and target author families from
lexical training, including the other Avicenna and Aristotle works. Use
binary term presence, conservative light stemming and ranked bilingual
term cooccurrence (expanded model at least four cooccurrences across three
works, affinity and lift floors, reciprocal top-two association; reject
cutoff ambiguity). Do not use any editorial IDs, gold edges or lexical
training labels in inference; they enter only the local audited training
pairs and evaluation. The lexical evidence is independent of the existing
E5 vector features, though induced from structural proxy labels. Discount
terms appearing throughout the candidate pools, disallow reusing one term
as several pieces of lexical evidence, and require strict competition
against every outside member, not only nearby gaps. Complete 1:1/1:2/2:1
semantic proposals, isolated residual singles, and separately evaluated
partial off-diagonal 2x2 proposals are options. The selected policy disables
partial cross proposals, requires touching an accepted edge for a split,
and at least two distinct locally exclusive lexical matches on each new
edge. No Cartesian 2:2 cliques. Full-pool semantic and lexical evidence,
not order alone, must corroborate. Preserve existing links and abstain on
conflicts; the exact safety gate detects newly wrong edges and lost correct
edges independently, not merely a net error count.

Before encoding or scoring, freeze three new work-level source audits:

| Work | Arabic units | Latin units | Independently checked reference edges |
|---|---:|---:|---:|
| Al-Kindī, *On Sleep and Dreams* | 26 | 30 | 38 |
| Avicenna, *De anima*, first nine chapters | 9 | 9 | 9 |
| Aristotle, *Posterior Analytics* I, first 14 chapters | 14 | 14 | 14 |
| Total | 49 | 53 | 61 |

Al-Kindī's actual editorial paragraphs are kept separate and overlap
mappings checked against corresponding clauses, including Arabic paragraph
7 → Latin 6 and 7, Arabic 8 → Latin 7 but **not** Latin 6 (zero-based
TEI paragraph indices). Other cases include real 1:4 and 3:1 alignments;
excluded introductory/terminal matter and section labels are not scored
as absent translation. The other two panels use independently checked
opening propositions and numbering (not counting equal sections as gold).
Long-text semantic features use up to four distributed non-overlapping
32-word windows; full-unit lexical features use the complete reading text.
Arabic normalized windows preserve an isolated mark if stripping it would
remove a token; original text is never edited. E5-small GGUF SHA-256
`0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8`;
453 new real encoded windows, no truncation. Prior 573 vectors are reused
from exact verified caches. Freeze development receipt before accessing
fresh scores. All directed cross-work negatives and synthetic omissions,
permutations and merges remain in both development and confirmation.

## Results

| Stage | Scenarios | Gold | Baseline correct | Candidate correct | Baseline wrong | Candidate wrong | New correct | New wrong | Lost correct |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Small lexical development (no-op selected) | 154 | 694 | 530 | 530 | 165 | 165 | 0 | 0 | 0 |
| Expanded lexical development | 154 | 694 | 530 | 541 | 165 | 165 | 11 | 0 | 0 |
| Independent historical confirmation | 54 | 702 | 395 | 401 | 62 | 62 | 6 | 0 | 0 |
| Al-Kindī actual intact paragraph layout (contained in confirmation) | 1 | 38 | 18 | 19 | 0 | 0 | 1 | 0 | 0 |

Expanded grid 448 policies, 368 exactly safe on development, 28 distinct
predicted edge sets. Freeze the maximum-gain safe policy; no threshold
retuning after the confirmation. Split/merge constituent recall improved
53→61/118 on development and 138→143/375 on independent confirmation.
The genuine Al-Kindī gain connects Arabic paragraph 27 with Latin 32,
corroborating part of the rest/digestion/wakefulness passage. Arabic 27
maps to Latin 32 and 33; only the former was newly recovered in the intact
case. The three Al-Kindī scenario gains are repetitions of that same natural
edge under omissions; do not describe all six confirmation additions as
six unique new historical translations. The other three are synthetic
boundary cases on Avicenna and Aristotle. Remaining baseline errors and
unrecovered natural links remain unresolved.

## Opt-in review candidate export

`tool/lexical_historical_candidates.py` accepts one local Arabic/Latin
passage pool, opaque IDs and explicit source/target author-family keys. It
refuses alignment-reference fields, duplicate IDs, anonymous author keys,
incorrect input/vector hashes and changed qualification receipts. Set author
families accurately (`avic`, `aristotle`, etc. as in the training roster);
new authors can use their own explicit key. Bounded pools (2–64 passages
per side) and local texts only. The output separates original reciprocal
candidates from lexical additions, includes distinct lexical support counts,
lexicon/encoder digests and excluded authors, and sets `readerPromotion:
false`. It does not persist or publish reader links. This is a conservative
candidate tool, not a guarantee of correct links in other genres/languages.
A label-free smoke replay of the intact al-Kindī text used an exact checked
subset of 205 cached real vectors; it yields 18 baseline candidates plus
exactly the one additional reference edge. The smoke receipt is
`docs/benchmarks/lexical-kindi-candidate-smoke.json`.

Example local `pair.json` input (opaque IDs need not be corresponding):

```json
{"sourceAuthor":"avic","targetAuthor":"avic","source":[{"id":"ar1","text":"..."},{"id":"ar2","text":"..."}],"target":[{"id":"la7","text":"..."},{"id":"la8","text":"..."}]}
```

```sh
python tool/lexical_historical_candidates.py prepare pair.json pair-encoding.json
"$ENCODER" pair-encoding.json "$MODEL" pair-vectors.jsonl
python tool/lexical_historical_candidates.py apply pair.json pair-encoding.json \
  --vectors pair-vectors.jsonl --dev lexical-dev --prior-training lexical-prior-units.json
```

## Reproduction

Use existing pinned local encoder, model, prior two historical caches and
registry-verified source XML directory. NumPy/SciPy are optional standalone
diagnostic dependencies. No HF jobs or hosted runner needed.

```sh
export OPENBLAS_NUM_THREADS=1
python tool/prepare_lexical_historical.py dev "$SOURCE_XML" lexical-dev > dev-audit.json
python tool/prepare_lexical_historical.py fresh "$SOURCE_XML" lexical-fresh > fresh-audit.json
python tool/prepare_lexical_training.py "$SOURCE_XML" lexical-prior-units.json > prior-audit.json
cmp dev-audit.json docs/benchmarks/lexical-historical-dev-audit.json
cmp fresh-audit.json docs/benchmarks/lexical-historical-fresh-audit.json
cmp prior-audit.json docs/benchmarks/lexical-historical-prior-training-audit.json
"$ENCODER" lexical-fresh/encoding.json "$MODEL" lexical-fresh/vectors.jsonl
python tool/benchmark_lexical_historical.py dev lexical-dev \
  --dev-vector-roots historical-fresh historical-confirmation > small-dev.json
python tool/benchmark_lexical_historical.py dev lexical-dev \
  --dev-vector-roots historical-fresh historical-confirmation \
  --prior-training lexical-prior-units.json --small-development-receipt small-dev.json > expanded-dev.json
python tool/benchmark_lexical_historical.py fresh lexical-dev \
  --dev-vector-roots historical-fresh historical-confirmation \
  --prior-training lexical-prior-units.json --small-development-receipt small-dev.json \
  --fresh lexical-fresh --development-receipt expanded-dev.json \
  --development-sha256 47afbaa096b1d8bdc90fa5a3e4b63077d9253cbbc21d57729c928529c80dc02d > confirmation.json
python -m unittest discover -s tool -p 'test_semantic*.py'
python -m unittest discover -s tool -p 'test_normalization_consensus.py'
```

Three source preparations/audits reproduced byte-for-byte; 61 local
model-free tests passed. Keep the candidate generator opt-in until another
independent natural boundary/omission corpus and reader review establish
transfer safety. No hosted CI or paid compute requested.
All three development/confirmation receipts reproduced byte-for-byte, and
the final label-free CLI smoke matched the qualified intact case exactly.
