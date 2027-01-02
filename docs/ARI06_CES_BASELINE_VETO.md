# ARI-06 — Predeclared raw-baseline veto replay

Research only, follow-up to #344 and #347. Both PRs are merged. Their
head PR workflows were cancelled or skipped, not verified green here.
The prior independent-window receipt has 1,322 correct and 116 wrong
raw decisions, including 11 source-natural-null errors and 56 wrong far
window decisions. The residual guard adds 43 compatible decisions but
does not remove those baseline errors. This experiment targets rejection
rather than more additions.

## Frozen diagnostic (before new inference)

For each raw baseline edge, examine its candidate parent's raw E5,
context E5 and MiniLM reciprocal order evidence, excluding anchors
touching either tested endpoint. Parent IDs only group candidates; no
work identity, gold alignment, scenario name or null label enters the
veto. The existing conditional LIS thresholds (.10 coverage and .05
order-tail) and MiniLM corroboration thresholds (.25 cosine and .10
full-pool deficit) are carried over from prior work. Require at least
four other valid units on each side and valid tested endpoint vectors
in all three views; missing evidence means keep, not a negative vote.
Reject only if all three leave-endpoint-out order views fail and MiniLM
fails at least one of its two corroboration thresholds. These thresholds
are predeclared, not calibrated for removal or proven safe. The two
E5 views share a model; the order-tail is not a probability of parallelism.

Retain the original raw links for proposing guard and rescue additions.
The audit removes a subset of raw baseline decisions after all proposals
are frozen; no rematching, new additions or changed anchors. Retain the
full and pool gold denominators from the bound original receipt. Report
removed wrong, lost correct, source- and target-natural-null removals,
retained correct/wrong, exact stable removed edge IDs, per-work and
per-scenario counts. A useful result requires positive wrong removal and
zero lost correct. Any correct removal fails exact safety. The CES gold
is complete at the group level; compatibility is not individual word gold.

## Run locally

Requires the same pinned CES, ALIBI, E5 and MiniLM files and optional
ONNX environment as [the original experiment](ARI06_LEAF_CORROBORATION.md).
The audit first checks the entire old report (including changed-edge
IDs), source and model input/vector hashes, coverage and frozen policies.
A mismatch stops before the audit; do not silently substitute models
or relax the check. The default CLI is unchanged.

```sh
export OPENBLAS_NUM_THREADS=1
python tool/benchmark_ces_blind_windows.py "$CES" "$ALIBI" "$E5" "$MINILM" "$CACHE" \
  docs/benchmarks/alibi-leaf-guard-development.json \
  docs/benchmarks/alibi-leaf-rescue-development.json \
  --baseline-veto-audit docs/benchmarks/ces-blind-windows-corroboration.json \
  > /local/ces-baseline-veto.json
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_benchmark_ces_baseline_veto.py
```

Actual inference has **not** been run for this diagnostic: the current
workspace does not contain the pinned corpora, encoders or optional
ONNX/tokenizers dependencies. Local synthetic tests verify rejection,
abstention, endpoint exclusion, accounting and exact-replay validation.
No new model or corpus receipts, no paid compute, no workflow or reader
changes. A future result on these previously examined windows is a replay,
never blind qualification. After replay, run the unchanged diagnostic on
fresh human-annotated Arabic/Greek historical witnesses including genuine
omissions; no promotion until independent evidence and GGUF parity exist.
