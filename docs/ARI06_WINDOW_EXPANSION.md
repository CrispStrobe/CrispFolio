# ARI-06 — Full-excerpt candidate expansion with independent flanking anchors

Research only. The previous [fixed-window transfer](ARI06_LEAF_CORROBORATION.md#independent-position-windows-no-annotation-supplied-parents) retained 1,365 of 2,775 full-reference scenario decisions, with 116 inherited wrong decisions and 935 compatible decisions outside the candidate pools. This experiment separates retrieval coverage from semantic acceptance and removes only explicitly weak raw baseline links. It never uses a rejected endpoint as a new candidate or anchor. No change to reader defaults.

## Exact replay and protocol

Use the existing pinned quantized E5 and separately trained multilingual MiniLM ONNX encoders, CPU, stable length buckets, no truncation. The exact earlier CES report (all changed edge IDs, scenario/work totals and baseline counts) and both vector SHA-256 values reproduced. Old text inputs, quantized batching order, raw reciprocal baseline, prior guard and rescue are unchanged. Score only the additional text/context strings in a separate pinned supplementary batch, preserving the original vectors. Overlength E5 units and MiniLM units abstain without changing their positions or reference denominators.

Re-use independent 16-sentence windows. Development comprises the three previously evaluated Alice, Swann and Vingt Mille witnesses. Before qualification, freeze on them only, including the first/last/every sixteenth source-window sample and all source windows containing genuine one-sided nulls (label-based sampling, not candidate features). Baseline includes the old raw, two-encoder guard and rescue decisions. For each query, expand the projected, neighboring, mixed and withheld scenario's available candidate documents to **all** their 16-unit parents. In mixed, the full competing work is included; add a separate whole-foreign-work-only cross-absent control with its projected baseline. Keep the explicit far-window-only scenario unchanged; if it overlaps a reference, adjudicate normally. Withheld means the single candidate target is excluded from all expanded pools, not erased from surrounding context strings; this is candidate withholding, not physical text omission. All natural nulls in CES remain true omissions. Full-reference denominators remain in every scenario, including absent controls; do not treat summed scenarios as unique reference pairs.

Candidate computation is bounded by the fixed source window: raw and context E5 and raw MiniLM score matrices are 16 × candidate-unit count, not a document-by-document quadratic matrix. All reciprocal proposals and deficits use full-pool row and column competitors, and duplicate normalized text or text seen in Perrault development is vetoed. Parent evidence uses only within-parent matrices, independent of labels. A parent has ordered support when LIS coverage is ≥.10 and the conditional order tail ≤.05, as before. Two E5 views share one model; MiniLM is independent training, not statistically independent votes. Full excerpt scan is a research baseline, not a production-scale retrieval guarantee.

### Reject-only lane

Only original raw reciprocal edges can be rejected; older guarded/rescue edges stay immutable. Require valid MiniLM for the edge and weak parent evidence under the selected mode. Reject when the edge's MiniLM cosine is below a frozen floor **or** its full original pool row/column deficit exceeds the frozen threshold. Search 48 combinations on development, choose most distinct wrong removals, then scenario removals, then stricter policy tie breaks, **only** if no correct or unknown baseline edge is removed. No re-ranking after rejection.

### Expansion lane: initial failure, then independently corroborated flanks

Generate proposals from strict raw E5, combined .65 raw/.35 context E5, or raw MiniLM reciprocal winners against the complete available pool. In the first grid, require ordered parent support, shared exact local reciprocal anchor count, score floors and both E5 and MiniLM full-pool deficits. Of 432 policies, none adds a correct edge with zero new wrong edges; the best nonzero policy has 228 correct additions and eight wrong. Retain the failed receipt. Do not select or apply this lane.

Before either external qualification, add a more restrictive geometric requirement: at least one joint raw E5/MiniLM full-roster strict reciprocal anchor strictly before and after the candidate, within the **same target parent**. No candidate can anchor itself. Bound maximum source/target axis distance and difference of discrete offsets, optionally require the candidate itself to be a joint full-roster reciprocal winner. These anchors are model predictions, not gold or previously rescued links. The original baseline occupancy (including any subsequently vetoed wrong edge) is reserved; reject collisions among admitted proposals, with no second-choice rematching.

Search 1,024 predeclared flanking-policy combinations on the three development witnesses only. Gate each policy on zero new wrong, zero new unknown and zero lost correct. Select by distinct gains then scenario gains then outside-pool distinct gains, with stricter tie breaks. Separately freeze a stricter lane from the same grid: both parent views, ≥3 shared local anchors, score floors ≥.80/.80/.45, both deficits ≤.025, joint full-pool candidate, span 4, offset discrepancy 0; stricter reject-only subset requires neither parent supported, MiniLM floor ≤.30 and deficit threshold ≥.20. Both lanes are reported on fresh witnesses without qualification retuning; the conservative variant is a separately predeclared ablation, not a second blind selection after seeing test scores.

| Frozen lane | Reject-only policy (mode, floor, deficit) | Expansion policy (parent, shared, raw, combined, MiniLM, E5 deficit, MiniLM deficit, joint, flank span, offset difference) |
|---|---|---|
| Primary | neither, .30, .10 | either, 3, .80, .80, .45, .075, .075, any, 6, 1 |
| Conservative | neither, .30, .20 | both, 3, .80, .80, .45, .025, .025, joint, 4, 0 |

## Development results (not blind)

| Lane | Baseline correct → after | Added correct (distinct) | Outside old pool (distinct) | Wrong removed | New wrong / unknown / lost correct |
|---|---:|---:|---:|---:|---:|
| Primary | 1,365 → 1,502 | 137 (94) | 117 (89) | 44 | 0 / 0 / 0 |
| Conservative | 1,365 → 1,436 | 71 (55) | 71 (55) | 31 | 0 / 0 / 0 |

Development denominator 3,330 repeated decisions, including the added cross-absent scenario; 1,840 in original pools and 2,203 in expanded pools. Baseline 163 wrong (including 47 new cross-absent-control baseline errors); primary retains 119 wrong, conservative retains 132. Primary projected-only scenario: 216 → 308 (92 gains, 90 outside old pool). Neighbor/mixed/withheld gains 15/14/16 respectively. Far and cross-absent controls add no links; remove 11/17 wrong respectively. Over all six scenarios, the primary removes 35 distinct directional wrong pairs; scenario counts include repetitions. The more realistic neighbors/mixed/withheld pools still limit gains; no claim that scanning solved all omitted retrieval.

The initial failed and final development receipts are preserved separately; the final frozen development file's SHA-256 is `9c09d419d11adbd1aa518bafe6e46ca7421f949ce359d911d5085bc596702758`. This hash was fixed before either qualification ran. No paid inference and no vectors or text committed.

## First frozen transfer: seven further human CES witnesses

Jane Eyre, Voyage au centre de la Terre, Emma, Les Travailleurs de la mer,
La Faute de l'abbé Mouret, Les Confessions, and The Last of the Mohicans
were not used to select the window expansion policies; they did appear in
separate earlier lexical work, so neither whole-project nor model-training
independence is asserted. Pinned [TransRead CES corpus](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels), Xu & Yvon (LREC 2016), annotations/database rights CC BY-SA 4.0.
All 68 natural one-sided null groups (100 null units) are represented in
80 sampled source windows, 1,158 source units. Complete CES groups define
Cartesian compatibility, not sure word alignment. Across six scenarios:
7,368 full reference decisions, 4,495 in the original candidate pools,
4,849 after expansion. Baseline 2,896 correct and 409 wrong.

| Frozen component | Correct added | New wrong | Wrong removed | Correct lost | Outcome |
|---|---:|---:|---:|---:|---|
| Primary expansion | 103 | 7 | — | — | Fail |
| Primary reject-only | — | — | 95 | 6 | Fail |
| Conservative expansion | 24 | 0 | — | — | Pass for component |
| Conservative reject-only | — | — | 55 | 3 | Fail |

**Do not use either combined policy.** Net improvements cannot hide new
wrong or lost correct. Primary wrong additions occurred in Jane Eyre (3)
and Emma (4); all seven were inside original pools. Primary addition-only
outside-pool subset 55 correct / 0 wrong (52 distinct), and all 24 of the
conservative additions outside-pool (21 distinct). The projected case
accounted for all 55 outside-pool gains. This is diagnostic evidence for a
new restriction; it is not a blind test of that restriction. Veto losses
occurred on Les Travailleurs and The Last of the Mohicans. All exact failures
are preserved in the first frozen qualification receipt.

## Cross-tradition transfer: numbered historical-language verse references

Independent source: [scrollmapper/bible_databases, commit 59b18c5](https://github.com/scrollmapper/bible_databases/tree/59b18c5af5845728c275d5b7178ad0d024172b1f), CSV exports, edition-level README grants. Greek source **StatResGNT: Statistical Restoration Greek New Testament**, CC BY 4.0 as credited in [source metadata](https://github.com/scrollmapper/bible_databases/blob/59b18c5af5845728c275d5b7178ad0d024172b1f/sources/grc/StatResGNT/README.md); targets Clementine Vulgate, Henry Tompkins Anderson (1864), Thomas Haweis (1795), Oltramare (1874) French, Neophytos Vamvas (1850) modern Greek, all labeled public domain by repository edition metadata. Edition labels are not a claim that the translators used the same reconstructed Greek text. No raw text, label payload or vectors included. Book/chapter/verse IDs supply coarse explicit reference compatibility, not independently bilingual-adjudicated phrasing. Different verses can share narrative content; variant IDs missing on one side are unknown, not true nulls. This is separate evidence from human CES annotation.

Two disjoint excerpt ranges per target; use same-edition decoy ranges and first/last/every fourth fixed 16-unit source window. 56 query windows, 764 sampled source units, two missing-version units across full excerpts explicitly unknown. Of 4,572 repeated full-reference decisions, almost all eligible positive-roster references already fit the old candidate pools: 2,990 old, 2,992 expanded. Baseline 1,065 correct, 53 wrong. Neither frozen expansion policy adds a link. Primary reject-only removes 40 wrong but loses 12 correct; conservative removes 30 wrong but loses nine correct. **Both fail transfer**; poor MiniLM evidence on ancient Greek is not sufficient to delete a correct E5 link.

## Development refinement after first CES qualification

Before viewing any original verse-score result, use all ten CES works as
**development/replay** (the seven are no longer blind for this refinement).
Without relaxing any score thresholds, retain only the primary policy's
already accepted outside-pool additions **after** collision abstention.
No rejected or inside-pool candidate can reopen a collision. Search 36
veto floor/deficit combinations with the stronger requirement that neither
parent is ordered, the valid independent MiniLM score is low **AND** the
deficit is high (rather than OR). Reproduce both original combined reports
exactly before selecting. Frozen veto cosine <.40 AND deficit >.10. On all
ten CES works: 4,261→4,433 correct, +172 (141 distinct, all outside old
pools), remove 80 wrong (68 distinct directional pairs), zero new wrong,
unknown or lost correct. Baseline 572 wrong, 492 remain. New freeze SHA-256
`c7e5dffb34dbc8c2a4bc37035be117e184c2914f6e9de01f8be20ff99fea09a9`,
recorded before reading the completed first verse transfer output. The
first verse inference had already begun, but its results were not consulted
in selection. No claim that these ten CES witnesses are independently fresh
for the refinement.

On the original separate verse set, the refined veto removes 35 wrong but
loses ten correct: still fails. Outside-only addition abstains with zero
new errors, unknown or lost correct, but also zero gain. **Disable the
raw-veto lane; retain as failed research.** The new edition/displacement
check below uses only the unchanged outside-pool addition component.

## Final untouched-edition displacement stress: addition-only

After the raw-veto transfer failures, disable the veto (no new deletion or
rematch rule). Keep the previously frozen post-collision outside-pool
primary expansion component unchanged. Pin **five further target editions**
from the same source repository, not used in earlier semantic-policy
selection or the first verse transfer: William Tyndale (1525/1530), Darby
(1889), Stapfer French (1889), Elberfelder German (1871), Reina–Valera
Spanish (1865 with orthographic revisions). All five are labeled public
domain in the source edition metadata. Select two disjoint ranges per
edition, also disjoint from the previous Greek reference ranges: Mark 8–9,
11–12; John 10–11, 13–14; Luke 10–11, 14–15; Matthew 13–14, 18–19;
Acts 9–10, 13–14 respectively. No thresholds selected from this result.

The first/last/every fourth fixed-window source sample is unchanged. For
each query, create projected, deterministic one-window displaced, two-window
(or one if necessary) displaced mixed with cross-work decoy, displaced
withheld candidate, far, and cross-absent scenarios. All displacement uses
only independent panel indices, not verse IDs. Same within-edition decoy
protocol and variant-unknown handling; synthetic retrieval displacement,
not natural historical omissions. Do not equate repeated cross-scenario
verse decisions with independent references.

4,008 full-reference scenario decisions; only 670 in old candidate pools,
2,623 in expanded pools. The frozen addition-only rule adds **2 correct**
scenario decisions (one distinct Elberfelder Matthew 18–19 verse pair) from
outside the old pools, 222→224; **zero new wrong, unknown or lost correct**.
The 88 inherited wrong decisions remain. All other target editions abstain.
The very small positive transfer is not a robust historical recall result;
large candidate coverage does not automatically translate into accurate
retrieval. It is an independently frozen successful safety check on further
named/edition-distinct witnesses, not a production calibration or sure
semantic gold benchmark. More independently annotated historical spans,
weak-model cross-lingual representations and candidate geometry are needed.

### Disposition

- Retain the conservative addition component's seven-witness human CES
  qualification (+24, zero new wrong or lost correct), and the post-CES
  outside-pool refinement as evidence for safe retrieval expansion in
  literary replay (+172). The latter is not blind on CES.
- Final displaced-edition addition-only check +2, 0 new wrong/unknown/lost;
  earlier verse check abstains. Do not raise historical support or reader
  defaults from this evidence. Do not use any of the raw-veto policies.
- Exact failures, both original policy variants, their final refinement and
  all independent transfer receipts remain committed. Local CPU-only unit
  tests verify threshold logic, collisions, nonrecycling, exact receipt
  bindings and the failed/successful gates. No model or corpus download in CI.

## Receipts and reproduction

- [Initial failed grid](benchmarks/window-expansion-first.json), [final development freeze](benchmarks/window-expansion-development.json), [human CES transfer](benchmarks/window-expansion-ces-qualification.json), [original verse transfer](benchmarks/window-expansion-verse-qualification.json).
- [Refined CES replay freeze](benchmarks/window-expansion-refined-development.json), [refined verse transfer](benchmarks/window-expansion-refined-verse.json), [final displaced edition check](benchmarks/window-expansion-displaced-verse.json).

Use the existing pinned ALIBI, TransRead, E5 and MiniLM files and optional
local ONNX environment from [earlier reproduction](ARI06_LEAF_CORROBORATION.md#receipts-and-reproduction). Set `$BIBLE` to an exact local checkout of the pinned scrollmapper source; no local model/vector or text payload is distributed. The initial failed receipt predates the final `developmentGrid` receipt field; re-running `--first-grid` reproduces the grid and decisions, not runtime metadata or byte-for-byte JSON. Re-run the final freeze before tests, or use committed exact receipt files for verification.

```sh
export OPENBLAS_NUM_THREADS=1
G=docs/benchmarks/alibi-leaf-guard-development.json
R=docs/benchmarks/alibi-leaf-rescue-development.json
D=docs/benchmarks/window-expansion-development.json
Q=docs/benchmarks/window-expansion-ces-qualification.json
F=docs/benchmarks/window-expansion-refined-development.json
python tool/benchmark_semantic_window_expansion.py development "$CES" "$ALIBI" "$E5" "$MINILM" "$CACHE" "$G" "$R" --original docs/benchmarks/ces-blind-windows-corroboration.json --first-grid > /local/first.json
python tool/benchmark_semantic_window_expansion.py development "$CES" "$ALIBI" "$E5" "$MINILM" "$CACHE" "$G" "$R" --original docs/benchmarks/ces-blind-windows-corroboration.json > /local/dev.json
python tool/benchmark_semantic_window_expansion.py qualification "$CES" "$ALIBI" "$E5" "$MINILM" "$CACHE" "$G" "$R" --frozen "$D" > /local/ces.json
python tool/benchmark_verse_window_expansion.py "$BIBLE" "$ALIBI" "$E5" "$MINILM" "$CACHE" "$G" "$R" "$D" > /local/verse.json
python tool/benchmark_window_expansion_refinement.py development "$CES" "$ALIBI" "$E5" "$MINILM" "$CACHE" "$G" "$R" "$D" "$Q" > /local/refine.json
python tool/benchmark_window_expansion_refinement.py qualification "$BIBLE" "$ALIBI" "$E5" "$MINILM" "$CACHE" "$G" "$R" "$D" "$Q" --frozen "$F" > /local/refined-verse.json
python tool/benchmark_displaced_verse_windows.py "$BIBLE" "$ALIBI" "$E5" "$MINILM" "$CACHE" "$G" "$R" "$D" "$F" > /local/displaced.json
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_semantic_window_expansion.py
```

## Receipt storage and exact freeze identity

The full development grid originally occupied 632,841 bytes, above the
repository's 512 KB data-file policy. `main` compacted it to 299,488 bytes
without changing any JSON value or key order. Preserve the original frozen
identity by hashing `json.dumps(parsed, indent=2, allow_nan=False) + "\n"`
(UTF-8; original serializer, order preserved). This reconstructs the exact
original SHA-256 `9c09d419d11adbd1aa518bafe6e46ca7421f949ce359d911d5085bc596702758`;
raw compact-file SHA-256 `bd36f00a192e46f99df0e95c22ebcb3aa498fd385448b03d301c70f3ce186316`.
Only this development receipt uses whitespace-independent identity; all
other source/model/receipt digests remain raw-byte SHA-256. No qualification
counts or decisions changed, and no license-check exception is necessary.
