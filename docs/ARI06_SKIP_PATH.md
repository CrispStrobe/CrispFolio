# ARI-06 · Explicit skip paths

The [revised interval rule](ARI06_INTERVAL_TRANSFER.md) is the comparator throughout. The skip rule gained **411 correct links, removed 12 wrong links, introduced zero new wrong links and lost zero correct links** across 571 scenarios. The two unmodified astronomy excerpts improved from 28 to 32 correct out of 46. All four gains were in Thābit. The error linking Arabic 14 to Latin 1 remains.

| Panel | Cases | Reference links | Correct before → after | Wrong before → after |
|---|---:|---:|---:|---:|
| Previous mixed-language suite | 405 | 3,730 | 2,430 → 2,551 | 393 → 393 |
| Completed astronomy stress suite | 72 | 1,630 | 937 → 1,048 | 55 → 49 |
| Two consecutive omissions | 52 | 1,150 | 643 → 709 | 58 → 52 |
| Adjacent Arabic swaps | 42 | 1,078 | 611 → 724 | 32 → 32 |
| Total | 571 | 7,588 | 4,621 → 5,032 | 538 → 526 |

Overall recall rose from 60.90% to 66.32%. For gold links sharing either endpoint with another gold link, recall rose from 57.47% to 64.10% (2,784 → 3,105 of 4,844). Repeated scenarios reuse the same material. Only four of the 411 gains are new decisions on the two unmodified astronomy excerpts. The [receipt](benchmarks/skip-path.json) counts changed edge identities within each case, so an eliminated error cannot cancel a new one.

**The baseline matters.** The previous interval rule introduced 31 errors relative to the older relative-length rule across these scenarios. The skip guard eliminates 12 of them. The 19 remaining differences occur in paired omissions (16) and Arabic swaps (3). The new guard preserves every relative-length edge. Negative controls still produce 149 wrong links. Keep the experiment offline pending independent bilingual annotation and a stronger unrelated-text filter.

## How skipping works

The [scorer](../tool/semantic_skip_path.py) treats the longer sequence as children. A path can skip a child for zero or assign it to one parent. Parent indices cannot decrease. They may repeat for a merge or jump over missing material. Reversing the orientation handles splits. This model scores proposed extensions and can veto earlier extensions. It does not force the entire output onto a single path.

For each child and parent the local score is twice the fraction of the child's normalized window interval covered by the parent, plus the number of views uniquely preferring that parent, plus the number with reciprocal window evidence, plus three for an earlier relative-length anchor, minus 3.5. The three views use centered, whitened and raw embeddings from the same model.

Forward and backward maximum scores yield the best path forced through each edge. Subtract the best path that skips that child or assigns it elsewhere. A tie gives no positive support. The margin computation takes O(children × parents) time and space. The additional neighborhood checks scan the anchors.

- At ratios of at least two children per parent, additions need a margin of 1.5, unanimous winners, nearby support and reciprocal evidence. The guard can reject detached or weakly supported interval additions. Short contexts below five parents require a ratio of at least three.
- At ratios up to 1.4, require at least five parents, three overlapping anchors, a margin of 0.5, two winning views, one reciprocal view and 60% containment. A reused parent must be at least twice the median size. Contradictions with overlapping anchors veto additions.
- Intermediate ratios retain the comparator output.

## Evaluation and limits

The 72 astronomy cases cover originals, reversals, each individual Arabic and Latin deletion, adjacent Latin swaps and directed cross-work controls. The completed run exposed the five known solar-year regressions and another after removing Arabic unit 8 in the second work. All six were removed. The previous mixed-language suite and these 72 cases were used for development, including a threshold sweep and corrections after six historical errors. Paired omissions tested the initial dense guard before the final short-context change. Their aggregate results were unchanged on replay. The 42 Arabic swaps were evaluated after the final thresholds were fixed. These are new perturbations of familiar works, with provisional topic references. No independent translator generalization claim follows.

## Reproduce

Use the [astronomy preparation](ARI06_INTERVAL_TRANSFER.md#sources-and-reproduction) and [earlier caches](ARI06_MASS_TRANSFER.md#reproduce). The seven manifest hashes and pinned E5-small Q8_0 identity are checked before scoring. The first run cached per-case semantic features locally. The command below recomputes them from the vectors.

```sh
OPENBLAS_NUM_THREADS=1 python tool/benchmark_skip_path.py "$FRESH" "$RELATIVE" "$WIDE" "$PREVIOUS" > skip-path.json
cmp skip-path.json docs/benchmarks/skip-path.json
python -m unittest discover -s tool -p test_skip_path.py
```
