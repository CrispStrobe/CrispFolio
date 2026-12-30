# ARI-06 · Scope-aware additive consensus

Integrate the frozen [consensus recovery](ARI06_CONSENSUS.md) with the
[scope-aware E5 parent veto](ARI06_PARENT_GLOBAL.md). This is an offline
qualification candidate, not a reader default change. No fitting, grids or
new thresholds on the fresh panels. Both E5 models share training lineage:
agreement is corroboration, not independent statistical evidence.

## Methods

The [runner](../tool/benchmark_scope_consensus.py) evaluates every method
against the same skip, hybrid, consensus and scope-hybrid comparators.
The new [composition](../tool/semantic_scope_consensus.py) starts with
the existing dual-encoder hybrid; union the upstream global-consensus
claims **without the overlap deletion step**, then reject edges only in
caller-verified complete, in-order parent comparisons unsupported by
both ordered E5 parent checks (either model suffices to retain). Missing
scope supplies no evidence for a veto. For clipped, dropped or reordered
panels, use the ordinary hybrid plus global consensus with no parent veto.
The parent identifiers themselves are opaque and do not indicate matches.

Two frozen local-recovery ablations start with the scope-hybrid:
require both parent checks to pass, run consensus on each parent pair,
require at least two fixed *old* common local MAP edges with marginals
at least .8 in both models, no crossing those anchors, and no competing
new claims sharing an endpoint. The strict variant additionally requires
a global consensus proposal. New links never become anchors. These
are explored alongside, rather than stacked on, the primary composition.
The earlier overlap-first consensus is also tested, because safety
relative to its own input does not establish safety relative to skip/hybrid.

## Fresh structural roster (frozen before encoding)

Pinned Al-Corpus TEI, revision
`367369bf22532f512d5437ff9c759f08babc27b6`, CC-BY-SA-4.0, exact bytes,
SHA-256 and credits checked against the reviewed registry. The
[preparer](../tool/prepare_consensus_scope_transfer.py) enforces marker
sequence and natural punctuation, preserves text order and closes spans
at actual editorial boundaries. It stores no source text in the published
receipt. Paragraph indices are zero-based, inclusive, except for explicit
editorial paragraph numbers. The five passages were not in the prior
scope rosters; not all works/translator credits are new to earlier corpus
or alignment studies, so do not equate passage disjointness with
witness-disjoint or translator-disjoint evidence.

| Work / translator | Arabic selection | Latin selection | Units / reference edges |
|---|---|---|---:|
| Averroes, De interpretatione (anonymous, surely William of Luna) | numbered 13–17, punctuation clauses | numbered 13–17 | 22:5 / 22 |
| Mesue, aphorisms (Giles of Santarem) | numbered 50–59, punctuation clauses | numbered 50–59 | 16:10 / 16 |
| Abū Maʿšar, Introduction VI (Hermann of Carinthia) | 603–612 | 346–350 | 10:5 / 11 |
| Abū Maʿšar, Introduction VII (Hermann of Carinthia) | 863–866 | 475–479 | 4:5 / 6 |
| Averroes, Prior Analytics I (anonymous, surely William of Luna) | 32–36 including closing marker 86, spans 77–85 | 11–14, same marker sequence | 9:4 / 9 |

The Arabic numbered paragraphs are split at existing punctuation, merging
short clauses (at least five words when feasible); the Latin paragraphs
remain intact. Prior Analytics uses true cross-paragraph editorial spans.
Reference edges are **structural membership proxies**, not independently
adjudicated bilingual links. There are 64 reference edges across five
intact panels. Score both directions, mixed and withheld parent pools,
unmatched parents, and perturbations; these repeated views are not
independent observations. The separate clipped-prefix/suffix tests
exercise the abstention policy. The 130 unique fresh scenarios comprise
110 regular and 20 partial cases. The native repeat reuses the same
scenarios, not additional data. All 271 unique windows actually encoded
with both pinned E5-small Q8_0 and E5-base Q8_0, zero truncation. Native
base repeat also has zero truncation (maximum 60 tokens).

## Results

[Complete auditable receipt](benchmarks/scope-consensus.json.gz)
includes source credits and hashes, model/vector/input audit, parent
diagnostics and exact per-case edge deltas. The four old all-Dart
rosters reproduce the prior scope-hybrid edge-level audit exactly.
They are **replay**, not new Greek qualification.

Primary composition versus skip:

| Stage | Cases | Added correct | Removed wrong | New wrong / unknown / lost correct |
|---|---:|---:|---:|---:|
| Greek–English replay (all Dart) | 200 | 220 | 668 | 0 / 0 / 0 |
| Arabic–Latin replay (all Dart) | 200 | 219 | 288 | 0 / 0 / 0 |
| Fresh Arabic–Latin (all Dart) | 110 | 36 | 143 | 0 / 0 / 0 |
| Fresh partial (all Dart) | 20 | 2 | 0 | 0 / 0 / 0 |
| **Total (unique scenarios, all Dart)** | **530** | **477** | **1,099** | **0 / 0 / 0** |
| Fresh Arabic–Latin (Dart small, native base repeat) | 110 | 35 | 143 | 0 / 0 / 0 |
| Fresh partial (native base repeat) | 20 | 0 | 0 | 0 / 0 / 0 |

Relative to the previous scope-hybrid, the primary method recovers
241 additional correct edges on replay (88 Arabic–Latin, 153 Greek–English)
and 36 on the fresh Dart roster (34 full + 2 partial), without changing
wrong/unknown counts or losing a correct edge. On the 400 replay cases,
correct rises from 2,651 to 2,892 of 5,536; 441 wrong and 32 unknown
remain. On the 130 fresh Dart cases, correct rises from 284 to 320 of
838; 125 wrong remain. In the 110 full fresh cases, each runtime's
either-model parent rule retains all 20 positive parent comparisons and
18 of 120 negatives (102 rejected); 20 partial cases supply no parent
veto permission. The native repeat yields 317 of 838 correct across the
same fresh cases and the same 125 wrong; aggregate similarity is not
exact runtime parity.

Local strict ablation adds 48 correct in replay and 6 on the fresh
Dart roster relative to scope-hybrid; local-only adds 172 replay and
14 fresh. Both had zero newly wrong/unknown or lost correct on these
rosters, but recovered fewer links overall. Keep them as diagnostics.
The overlap-first scoped consensus reduces more wrong edges but loses
48 correct on replay and eight on fresh, hence fails the exact
retention gate. The primary composition has zero regressions against
each of skip, hybrid and scope-hybrid on every measured case, not
merely at aggregate level.

This is evidence of improved conservative alignment, **not** a claim
of error-free alignment, true precision on unannotated text, or
general deployment safety. Especially note the fresh recall 320/838
(38.2%) and existing wrong predictions. All eligible Ugarit
Greek–English rows have already been used; the replay is not a new
independent Greek source. Further qualification needs a new, rights-reviewed
Greek–English bilingual adjudication roster and independent Arabic–Latin
human alignment judgment. Retire these five fresh passages from
future blind selection. Do not select additional thresholds from
these results and then call the same rosters independent.

## Reproduction

Use the pinned [Dart and native encoders](ARI06_PARENT_GLOBAL.md#reproduction).
Create the new roster from the fixed source hashes:

~~~sh
python tool/prepare_consensus_scope_transfer.py "$SOURCES" "$NEW" --fetch
"$ENCODE" "$NEW/encoding.json" "$E5_SMALL" "$NEW/vectors.jsonl"
mkdir -p "$NEW/base"
"$ENCODE" "$NEW/encoding.json" "$E5_BASE" "$NEW/base/vectors.jsonl" --base
export OPENBLAS_NUM_THREADS=1
python tool/benchmark_scope_consensus.py "$NEW" > fresh-dart.json
python tool/benchmark_scope_consensus.py "$NEW" --partial > partial-dart.json
for d in "$FRESH" "$CONFIRM" "$RESIDUAL"; do
  python tool/benchmark_scope_consensus.py "$d" > "$(basename "$d")-replay.json"
done
python tool/benchmark_scope_consensus.py "$RESIDUAL" --partial > residual-partial.json
# Optional distinct runtime repeat; a verified base.bin supersedes Dart.
python tool/encode_parent_global_base.py "$NATIVE_ENCODER" "$E5_BASE" "$CE" "$NEW"
python tool/benchmark_scope_consensus.py "$NEW" > fresh-native.json
python tool/benchmark_scope_consensus.py "$NEW" --partial > partial-native.json
PYTHONPATH=tool python -m unittest tool/test_semantic_scope_consensus.py tool/test_scope_consensus_receipt.py
~~~

The receipt test uses only compressed archived metadata and deltas, with
no model downloads or heavy CI. The reader runtime and CI workflows are
unchanged.
