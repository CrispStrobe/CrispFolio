# ARI-06: short boundary consensus and normalized reciprocal repair

Offline research continuation, 2026-12-30. Neither result qualifies for a
reader or encoder default. The verse reference mappings are the previously
audited STEPBible/eBible PD edition proxies, not independent word/span gold.
The five partial 2:2 panels have already been examined in earlier ARI-06
work; all transfer below is **replay**, not an untouched holdout.

## Short prefix, suffix and clause windows

Extract exact two-, four- and eight-word edge windows and a punctuation-bounded
edge clause of two to twelve words. Preserve raw spans; normalize only the
encoder input. A short clause coinciding with a fixed-width window cannot
vote twice. Score local diagonal choices, opposite direction, and full-pool
outside competition at the same scale in each raw/normalized view. Require
two distinct spans on both sides and agreement at matched scales. Preserve
the prior frozen bridge and its closed-gap interior/anchor geometry; reject
overlapping proposals atomically. Raw/normalized agreement is correlated
model evidence, not independent annotation or calibrated confidence.

The existing pinned E5-small model encoded **624** distinct windows, all
untruncated. We reused the exact prior raw/normalized embeddings and frozen
bridge development digest. Five panels, seven scenarios each (intact,
omissions, staggered, disjoint slices, reversal) and all 20 directed
different-panel negatives yield 55 scenarios. These include difficult
cross-work controls; comparable aggregate counts use the same scenarios.

| Method | Correct / 164 | Wrong | Split correct / 75 |
|---|---:|---:|---:|
| Raw reciprocal / prior stack | 73 | 98 | 15 |
| Normalized reciprocal | 107 | 68 | 31 |
| Raw-only short extension | 73 | 98 | 15 |
| Normalized-only short extension | 73 | 98 | 15 |
| Matched short-view consensus | 73 | 98 | 15 |

The short experiment adds no links: zero new wrong, but zero new correct.
All five known off-diagonal cross edges remain missed. Only Matthew 20 and
Acts 24 generate the required bridge geometry; the other three lack it.
The receipt exposes the actual short-scale comparative margins for known
cross hypotheses (evaluator only). In Matthew 20 even the most promising
four-word candidate has a negative local margin in both views; simply
lowering a cosine floor would not establish its direction. No test
threshold adjustment.

[Complete replay receipt](benchmarks/ari06-short-boundary-consensus-replay.json)
(SHA-256 `6a882a5821065f722a362b64811658174d1186f10d1730b7ca739d9e5588b354`).

## Normalization-only rescue and controlled weak-link replacement

Using the previously pinned 3 development verse panels, test 432
baseline-preserving policies. The 27 scenarios include all six directed
different-panel negatives. 360 policies pass exact per-case no-added-wrong
safety, but none adds a correct edge; the selected policy is null.
26/36 normalized-only correct development links are blocked by occupied raw
endpoints. In the 55-case replay, 17/41 normalized-only correct links are
blocked, and unconditional normalized retrieval also proposes 48 new wrong
links. Thus conditional repair cannot be replaced by an unconditional
normalization switch.

A separate replacement-only 288-policy grid tests normalized reciprocal
components that conflict with weak original links. Require common anchors,
raw bilateral rank/loss support and normalized contradiction of the old
edge. A connected component is accepted only if all of its proposals pass.
The development gate forbids **any new wrong edge or removal of any correct
raw link**, not merely an increase in total false count.

| Panels | Raw correct / gold | Repaired correct | Raw wrong | Repaired wrong | New wrong | Lost correct |
|---|---:|---:|---:|---:|---:|---:|
| Development, 27 cases | 53 / 133 | 56 | 71 | 68 | 0 | 0 |
| Replay, 55 cases | 73 / 164 | 75 | 98 | 96 | **1** | 0 |

108 development policies pass. The frozen policy removes three wrong
links in replay and adds two correct, but **introduces one new wrong
link**: strict replay safety fails even though net false matches decrease.
Retain the negative evidence. Freeze again on new development only and
qualify on genuinely unseen Arabic–Latin/Arabic–English editions,
including natural omissions and terminal/weak anchors, before promotion.

- [Rescue development](benchmarks/ari06-normalization-consensus-development.json)
- [Rescue replay](benchmarks/ari06-normalization-consensus-replay.json)
- [Weak replacement development](benchmarks/ari06-normalization-replacement-development.json)
- [Weak replacement replay](benchmarks/ari06-normalization-replacement-replay.json)

## Reproduction

Use the existing pinned local `bridge-dev`, `bridge-fresh`, original three
Bible panels, and their vector caches; see the prior boundary-bridge
reproduction instructions in [ALIGNMENT_BENCHMARKS.md](ALIGNMENT_BENCHMARKS.md).
No source text, embeddings, model assets, HF uploads or new dependencies
are committed. The example uses the previously compiled E5 encoder.

```sh
python tool/benchmark_short_boundary_consensus.py prepare /tmp/ari06 /tmp/short-encoding.json
/tmp/tatoeba-encode /tmp/short-encoding.json /path/to/e5-small.gguf /tmp/short-vectors.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_short_boundary_consensus.py replay /tmp/ari06 /tmp/short-vectors.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_normalization_consensus.py development /tmp/ari06 > /tmp/normalize-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_normalization_consensus.py replay /tmp/ari06 --development-receipt /tmp/normalize-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_normalization_consensus.py development /tmp/ari06 --replace-weak > /tmp/replace-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_normalization_consensus.py replay /tmp/ari06 --replace-weak --development-receipt /tmp/replace-dev.json
PYTHONPATH=tool OPENBLAS_NUM_THREADS=1 python -m unittest -q tool/test_normalization_consensus.py tool/test_semantic_boundary_consensus.py tool/test_semantic_boundary_bridge.py tool/test_semantic_bracket_support.py tool/test_semantic_split_support.py
```

Local: 40 tests passed, including 21 new tests; complete short-window and
weak-replacement replay receipts reproduced byte-for-byte. This is a
research-tool-only change, not hosted CI-green or a full app build.
