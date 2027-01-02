# ARI-06 partial overlap and unrelated excerpts

This offline experiment compares a per-link filter with the [guarded dual-encoder hybrid](ARI06_GLOBAL.md). Reader defaults stay unchanged. On the 571 development scenarios, recall moves from 69.11% to 69.53%. Wrong links fall by 25.4%. This clears the development target of fewer than 350 wrong links. The 75% recall target remains open.

## Decision rule

Start with the hybrid links. Abstain on empty predictions or when either encoder has no unique reciprocal pairs. For each encoder, subtract row and column means from the full window similarity matrix. Keep only pairs that are each other's unique best match. Measure absolute displacement between normalized window midpoints, average within each encoder, then average the two means.

* Above 0.15 displacement, remove a link with at most one reciprocal pair across both runs if both path marginals are below 0.01.
* Above 0.20 displacement, also remove links with no support if both marginals are below 0.50.
* Recover a link with at least three identical reciprocal window pairs shared by both encoders. With exactly two shared pairs, require an interior passage on each side, both marginals above 0.70 and at least four baseline links common to both best paths.

The encoders share a model family and window boundaries. Agreement is correlated evidence. The filter uses no labels at inference and requires a dense window matrix per encoder. Test memory use on longer excerpts before deployment.

## Results

Each row counts passage links against its own references. Scenarios repeat material and some controls overlap. Do not sum rows. See [all changes by scenario](benchmarks/overlap.json) for zero-based link indices.

| Suite | Cases | Reference links | Correct before → after | Wrong before → after |
|---|---:|---:|---:|---:|
| Prior mixed Arabic–Latin and Greek–English | 571 | 7,588 | 5,244 → 5,276 | 413 → 308 |
| Shift | 84 | 226 | 147 → 151 | 135 → 88 |
| Boundary | 56 | 236 | 177 → 179 | 90 → 72 |
| Same subject, different works | 6 | 0 | 0 → 0 | 25 → 13 |
| Middle | 28 | 168 | 106 → 109 | 24 → 12 |
| Separated | 20 | 300 | 163 → 166 | 17 → 15 |

No suite introduced a wrong link or lost a correct link under the final rule. On the main suite, split/merge links rise from 3,188 to 3,199 of 4,844. Of 105 errors removed, 57 came from entirely negative cases and 48 from cases with genuine matches. The original natural astronomy panels remain at 32 of 46. Most improvement is in rejecting errors.

Shift pairs prefixes with suffixes in both directions with one, two or half the passages shared. Boundary tests zero or all but two shared. Middle trims a quarter from each end on one side at a time. Separated removes two nonadjacent Latin parents. Topical controls pair Giles with Cantica, and Astrolabe with each of Thabit and Ibn al-Haytham, in both directions. These assume no corresponding passages across works.

## What failed

A blanket excerpt veto removed 124 errors on the main suite but lost 104 of 147 correct links on shifted excerpts. Filtering individual links preserved those matches.

Allowing two shared windows at the boundary gained 39 correct links on the main suite but introduced a wrong link in Thabit with Latin parents 0 and 5 omitted. Both paths assigned over 98% marginal probability to link (2, 0). Requiring interior support for two-window recovery sacrifices seven main-suite gains. Treat separated omissions as development data after this revision.

The scenarios use familiar works and thresholds were selected with access to development results. They cannot establish safety for unseen translators. Keep the [review roster](../tool/global_review_roster.json) blind until bilingual labels and evaluation criteria are frozen.

## Reproduction

Use the [encoder setup](ARI06_GLOBAL_ENCODERS.md#reproduction) and matching E5 caches. From the repository root run

```sh
python -m unittest discover -s tool -p 'test_overlap.py'
OPENBLAS_NUM_THREADS=1 python tool/benchmark_overlap.py "$FRESH" "$RELATIVE" "$WIDE" "$PREVIOUS" --workers 5 > overlap.json
```
