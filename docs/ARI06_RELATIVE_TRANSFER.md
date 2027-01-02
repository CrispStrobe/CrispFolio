# ARI-06 · Frozen relative parent length on fresh Arabic–Latin passages

The relative rule added **11 correct links over bracketed**, all when the merged parent was moved one position. It added nothing over bracketed on ordinary simulated triples or either natural triple. Keep it offline. Reader behavior is unchanged.

| Matched panel | Reference links | Two votes | Bracketed | Relative | Wrong for each |
|---|---:|---:|---:|---:|---:|
| Cantica | 176 | 129 | 136 | 143 | 8 |
| Active intellect (Introduction in receipt) | 176 | 136 | 140 | 140 | 6 |
| Medical anecdotes A | 251 | 177 | 181 | 185 | 23 |
| Total | 603 | 442 | 457 | 468 | 37 |
| Recall | | 73.30% | 75.79% | 77.61% | |

Across 78 matched cases, the relative rule gained 26 over two votes. Ordinary merges gained five 3:1 and eight 1:3 links. Swaps gained another five and eight, including all four and seven incremental gains over bracketed. No new wrong or lost correct link appeared in any of the 96 cases against either comparator. The 12 cross-work controls still produced 27 false links for each method. Missing-parent and missing-member cases showed no gain.

**Natural boundaries remain the main gap.** All methods recovered one of three actions links (3/19 overall) and zero of three visibility links (2/12 overall). Reversing the inputs gave the same counts. Removing the target parent gave 2/16 and 2/9 respectively with zero wrong links. These short excerpts also contain larger blocks outside the tested width. Test longer surrounding context and inspect which constituents lack distinct reciprocal windows before changing thresholds.

## Scope and reproduction

Freeze the [previous relative rule](ARI06_WIDE_TRANSFER.md) before scoring. It retains bracketed candidates and admits additional length-compatible candidates with constituent evidence when the parent has at least 1.5 times the median window count of its peers. Compare edge identities within each case against both bracketed and two-vote predictions. Any new wrong or lost correct edge fails the gate.

Arabic and Latin Corpus v0.4.0, University of Würzburg, [CC BY-SA 4.0](https://doi.org/10.5281/zenodo.21065898). The [receipt](benchmarks/relative-transfer.json) pins inputs, model and changed edges. Paragraph indices are zero-based. Topic correspondences were selected before scoring and remain provisional pending bilingual review. No exact window overlaps the local qualification, transfer, natural, confirmation or two wide caches. This checks passage reuse only. Anonymous versions cannot establish translator independence.

- Ibn Māsawayh, anonymous translation A, paragraphs 124–134. Earlier panels used another translation and different passages.
- On the Active Intellect, anonymous, Arabic 0–9 with 3–4 and 8–9 joined against Latin 0–7.
- Avicenna, Armengaud Blaise, Arabic 5–12 against eight Latin topic groups. The separate original-boundary test reuses the final three topics, with 5, 11 and 3 Latin paragraphs. Actions is the target triple.
- Thābit, Gerard of Cremona, Arabic 36–47 against Latin 10–12. Visibility is the middle triple between groups of five and four.

For each matched panel, run intact and disjoint controls plus three positions in each direction with a merge, missing member, missing parent or swap. Repeated links are correlated. Score the two natural excerpts separately, reverse them as diagnostics and remove each singleton parent in the original direction. Test all 12 directed cross-work mismatches. Reverse and omission runs do not add independent evidence.

Save each receipt input under its key using its URL. Follow the [encoder setup](ARI06_CHAIN_TRANSFER.md#reproduction). The measured run encoded eight round-robin shards and restored original order after checking identities. A single pass uses the same window order.

```sh
python tool/prepare_relative_transfer.py "$INPUT" "$DIR"
"$ENCODE" "$DIR/encoding.json" "$E5_SMALL" "$DIR/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_relative_transfer.py "$DIR"
python -m unittest discover -s tool -p test_relative_transfer.py
```
