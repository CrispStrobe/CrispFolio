# ARI-06 · Global alignment and guarded recovery

Use the hybrid for offline review. Leave reader defaults unchanged. Compared with [explicit skip paths](ARI06_SKIP_PATH.md), the hybrid recovered **212 additional reference links and removed 113 wrong links** on 571 scenarios. It introduced no wrong links and lost no correct links on that replay. These are development results. The provisional 75% recall and fewer than 350 wrong links targets remain open.

| Method | Correct / 7,588 | Recall | Wrong | Newly wrong | Lost correct |
|---|---:|---:|---:|---:|---:|
| Skip baseline | 5,032 | 66.32% | 526 | 0 | 0 |
| Global E5-small | 6,031 | 79.48% | 727 | 652 | 367 |
| Global E5-base | 6,936 | 91.41% | 497 | 454 | 233 |
| Guarded E5-small additions | 5,112 | 67.37% | 526 | 0 | 0 |
| Guarded hybrid | 5,244 | 69.11% | 413 | 0 | 0 |

For references sharing an endpoint, the hybrid rose from 3,105 to 3,188 of 4,844 (64.10% to 65.81%). Both baseline and hybrid produced 149 false links on wholly negative cases. A lower total error count can conceal replacement errors. E5-base alone demonstrates that risk.

The two original Arabic–Latin astronomy excerpts remained at **32/46 with one error** under the hybrid. The larger global model alone reached 44/46 with no errors there. Repeated changes to the same excerpt account for many decisions in the table. The guards remain too conservative to realize those gains reliably.

## Method

The [semi-Markov lattice](../tool/semantic_global.py) consumes both sequences. A move can match one passage against up to ten consecutive passages on the other side, omit one unit, or transpose adjacent 1:1 pairs. Three states distinguish a match from left or right gaps. The score combines symmetric passage ranks in centered, whitened and raw CSLS views, reciprocal window hits, normalized position, a span-length ratio and a penalty for each extra constituent. Window MaxSim is already part of the previous features. Pooling, neighboring context, rotations and historical hints were separate ablations.

Viterbi recovers the highest scoring path. Log-space forward and backward passes sum all path weights. An edge's posterior sums probability over transitions containing it. Its margin is the best path score minus the best path excluding it, computed from transitions consuming the same source row. These are model probabilities under hand-set scores. They have no empirical calibration. The offline implementation stores the full transition graph and targets excerpts.

The [small guard](../tool/semantic_global.py) requires four shared anchors above 0.8 posterior, a candidate posterior of at least 0.95, an exclusion margin of at least two and stable anchors on both sides. The [hybrid](../tool/benchmark_global_base.py) also uses four shared E5-base anchors. It permits a base addition bracketed by both paths with small posterior at least 0.1 and base posterior at least 0.95 for dense splits or 0.98 otherwise. For passage-count ratios below two it can veto a prior link only when both paths exclude it, both probabilities are below 0.02 and both favor a conflicting assignment above 0.90.

Thresholds were selected on the replay. A wider dense gate introduced three wrong links on the paired and swapped panels before tightening. The [additional check](benchmarks/global-holdback.json) used every pair of nonadjacent Latin omissions on the same two excerpts after freezing. Across 20 cases the hybrid rose from 161 to 163 of 300, with 17 wrong before and after, zero new wrong and zero lost. This only tests perturbation transfer.

The [affine-gap grid](benchmarks/global-gaps.json) selected opening 1.5 and extension zero on the relative panels by maximizing correct minus three times wrong. Against the default unguarded path on 72 astronomy scenarios it lost ten correct and introduced one wrong link. Retain the original opening 1.5 and extension 0.25.

## Evidence and next decision

- [Small path and guarded replay](benchmarks/global.json) and [base and hybrid replay](benchmarks/global-base.json). The latter records added, removed, newly wrong and lost edges in that order, with zero-based indices.
- [Encoder, runtime and reproduction details](ARI06_GLOBAL_ENCODERS.md).
- [26 candidate works](../tool/global_review_roster.json) are reserved for bilingual review. Their metadata includes repeated, uncertain and previously seen translators. Separate author and translator overlaps before making any independence claim. No new expert labels were available.
- Generate [blind packets](../tool/prepare_global_review.py) from verified local TEI files named by full registry ID. Have two bilingual readers mark original paragraph IDs in blocks with ar, la and kind fields. Use translation, omission, commentary or uncertain. Adjudicate disagreements separately, retain empty sides for omissions and keep uncertain units outside precision estimates. Use subject-matched unrelated works as controls. Never commit edition text or reviewer identities.
- Freeze a new evaluation before fitting specialist weights. The unguarded base model's negative-control failures make detecting unrelated excerpts a higher priority than training on repeated synthetic variants.

Follow-up: [parent-conditioned global alignment and scope-aware abstention](ARI06_PARENT_GLOBAL.md) tests these paths against passage-disjoint short/partial references and the later per-link overlap guard.
