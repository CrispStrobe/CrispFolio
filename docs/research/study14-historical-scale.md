# STUDY-14: real historical corpus scalability

**Status: executable protocol; measured results pending the reference workflow.**

This protocol replaces repeated synthetic token patterns with real
historical annotated word streams at approximately 100,000 and
1,000,000 basic CoNLL-U tokens. It uses Universal Dependencies 2.17
Latin ITTB, Latin LLCT, Latin PROIEL, Ancient Greek PROIEL and Ancient
Greek Perseus. Every source file is pinned by its released Git blob SHA-1
(Object ID, including Git's blob header); additionally record downloaded
raw SHA-256 and derived sample SHA-256. Original licenses, source URLs and
split names are in [study14-historical-inputs.json](study14-historical-inputs.json)
and in every receipt. This is a research-only benchmark, not redistribution
of licensed corpus text. The workflow does not upload source data or indexes.

## Selection

Round-robin across treebanks; preserve the released train/dev/test file and
sentence order within each. Include complete basic CoNLL-U sentences until
the target is reached, so actual token counts may slightly exceed the
requested tier. The small tier is a strict nested prefix of the large
tier; no synthetic padding or repeating texts. Multiword range and empty
node records are excluded because they are not basic UD tokens. Preserve
FORM, UPOS, FEATS and other basic annotations.

A pack is a distinct source file (one treebank/split), not necessarily
one distinct bibliographic work. The core receipt's distinct-work flag
checks distinct pack IDs and content digests; it must not be interpreted
as a proof of work independence. The purpose is a realistic indexing
workload, not a held-out NLP accuracy evaluation.

## Measurement

Reuse the production `measureStudyScaleTier` function with the same
synthetic benchmark query (`pos=VERB & feat.Tense=Past`) and nine query
samples. Independently count matching tokens from raw UPOS/FEATS before
Dart imports the corpus, including multivalued Tense. Fail if token,
passage or query counts disagree, or cancellation/restart parity fails.
Run each tier in a fresh Dart VM so process peak RSS is independent across
tiers; report cold/warm indexing, first-hit and full-query p50/p95,
serialized index size and peak process RSS. Hardware and source pins are
recorded. Timing comparisons across runners are descriptive, not absolute
regression gates.

Run the [reference workflow](../../.github/workflows/study14-historical-scale.yml)
or execute:

```sh
dart pub get
python3 tool/study14_historical_scale.py study14-historical-output
dart run tool/study14_historical_scale.dart study14-historical-output/100000
dart run tool/study14_historical_scale.dart study14-historical-output/1000000
```

Receipts use the existing study-scale JSON format plus pinned source provenance
and independent count agreement, so subsequent versions can be compared with
`study-diff` on like-for-like inputs and environments.
