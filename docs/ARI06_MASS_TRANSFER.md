# ARI-06 · Recovering links with semantic evidence and passage position

On the two [natural Arabic–Latin excerpts](ARI06_RELATIVE_TRANSFER.md), the relative-parent rule recovered one of six target links. The new rule recovered all six. Across the complete excerpts, correct links rose from 5 to 16 of 31 without errors. Fifteen reference links remain unresolved.

| Original excerpt | Target before → after | All correct before → after | Wrong |
|---|---:|---:|---:|
| Armengaud Blaise, actions 1:3 | 1 → 3 | 3 → 8 of 19 | 0 |
| Gerard of Cremona, visibility 3:1 | 0 → 3 | 2 → 8 of 12 | 0 |

These are development results on topic-based references awaiting bilingual review. The translator names identify the editions. Neither work is a fresh holdout for this rule. Keep the reader unchanged.

## Why the earlier rule missed them

Visibility has seven parent windows between two eleven-window neighbors. All three children prefer the middle parent in centered and whitened scores, yet it fails the relative-length test. Actions has only two parent windows for three children. A distinct reciprocal parent window for each is impossible.

The [offline extension](../tool/semantic_mass_support.py) starts from relative predictions and never removes an edge. It converts each side into cumulative intervals proportional to window counts. At least two thirds of parents must have overlapping anchors. A proposed child needs 95% containment and a parent interval at least 1.4 times its size. Centered scores nominate a parent. At least two views must uniquely prefer it and two must supply reciprocal votes, with a nearby same-parent anchor or anchors on both sides. Sparse excerpts also need a nearby same-parent anchor and a long parent.

When there are at least three children per parent on average, unanimous centered, whitened and raw winners can replace reciprocal votes near an anchor. A single hole between two links to the same parent can use a two-view majority. Each child contributes its own similarity evidence. These views share an encoder and can reuse a parent window. A separate pass fills isolated 1:1 gaps between diagonal anchors with two-view support in either direction.

## Error accounting

| Cases | Count | Correct before → after | Multi-link correct before → after | Existing wrong |
|---|---:|---:|---:|---:|
| Matched Arabic–Latin panels from relative and wide rounds | 208 | 1,411 → 1,519 of 2,408 | 179 → 194 of 384 | 227 |
| Earlier matched transfer panels, mixed languages | 116 | 463 → 470 of 706 | 128 → 129 of 208 | 48 |
| Additional surrounding-context omissions | 29 | 69 → 186 of 424 | 69 → 186 of 424 | 4 |
| All scenarios including reversals and controls | 405 | 1,982 → 2,260 of 3,730 | 411 → 589 of 1,196 | 393 |

The last row includes the other rows. A multi-link reference shares at least one endpoint with another reference in that case. Of 108 gains on matched Arabic–Latin panels, 15 were multi-link and 93 were single links. The three panels from the relative round alone rose from 468 to 497 of 603. Cross-work and disjoint controls still account for 143 errors.

The first version used a density threshold of two and allowed short unequal contexts. It gained 306 links but introduced **17 wrong links** on the earlier transfer panels during omissions. After observing these failures we raised density to three and required at least five units on the shorter side for sparse extensions and unequal 1:1 gap recovery. This makes those panels development data. The final replay gained **278 correct with zero new wrong and zero lost correct** by comparing edge identities per scenario.

After fixing the guard we removed each non-target paragraph in turn on both sides of the two natural excerpts. Those 29 cases test context sensitivity only. They account for 117 gains, often the same link under different deletions. The next gate is a frozen evaluation on independently annotated new works, including incorrect neighbors, partial translations and unrelated texts.

## Reproduce

Use the [relative](ARI06_RELATIVE_TRANSFER.md), [wide](ARI06_WIDE_TRANSFER.md) and [earlier transfer](ARI06_CHAIN_TRANSFER.md) preparation instructions, including confirmation and natural subdirectories. The benchmark checks six manifests and vector identities. The measured run cached intermediate scores locally and evaluated the two guard settings on identical inputs. The [receipt](benchmarks/mass-transfer.json) records per-panel counts and zero-based edge changes. No text or embeddings are included.

```sh
OPENBLAS_NUM_THREADS=1 python tool/benchmark_mass_transfer.py "$RELATIVE" "$WIDE" "$PREVIOUS"
python -m unittest discover -s tool -p test_mass_support.py
```
