# Guarded chaining across translators

## Findings

Keep the two-vote split extension as a research candidate. It recovered five additional split links across the two new rosters without introducing an error or losing a correct link. All five came from *Economics*. Reader defaults remain unchanged.

| Method | First transfer correct | Wrong | Confirmation correct | Wrong | Newly wrong across both |
|---|---:|---:|---:|---:|---:|
| #291 directional | 135/184 | 9 | 111/138 | 11 | — |
| Guarded whitening and chaining | 137/184 | 9 | 112/138 | 11 | 0 |
| Same guard without whitening | 144/184 | 9 | 115/138 | 11 | 0 |
| Raw length support | 144/306 | 22 | 121/225 | 30 | — |
| Frozen two-vote split extension | 144/306 | 22 | 126/225 | 30 | 0 |
| Second-round local extension | 148/306 (development) | 22 | 132/225 | 31 | 1 |

The first three rows compare one-to-one policies across 32 cases per roster. All three gains with whitening came from corruption tests. Dropping whitening gained 13 including six on Arabic–Latin, but that variant had introduced two wrong edges on #291. Keep testing the tradeoff. The final three rows compare split policies across 44 cases per roster. Counting only links with a split or merged endpoint, two-vote recall was unchanged at 40/138 on first transfer and rose from 38/102 to 43/102 on confirmation. The second-round rule linked a missing counterpart in the *Economics* source-split plus target-omission case, so reject it despite higher recall.

On Arabic–Latin alone, the frozen guards preserved 63/92 and 26/46 one-to-one decisions and 73/156 and 40/75 split decisions. The natural panel stayed at 4/10 correct with one wrong, including only one of the three expected links to Latin paragraph 23. The block search is limited to 1:1, 1:2 and 2:1. Test wider blocks with distinct evidence for every member, reviewed natural omissions and another translator before promotion.

[Machine-readable results](benchmarks/chain-transfer.json) include input identities, totals by panel and case-level changes in the order added correct, newly wrong, lost correct. All totals count repeated scenario decisions. Absolute errors include pre-existing baseline mistakes. A rule passes only if it gains correct links and introduces no new wrong or lost correct edge in any case.

## Scope and separation

The original [#291 replay](ARI06_WINDOW_CHAIN.md) is development. The first transfer uses six consecutive Bekker columns each from *Progression of Animals* (IA, A. S. L. Farquharson, 704a–706b) and *On Breath* (Spir, J. F. Dobson, 481a–483b). Twelve procedure pairs from Ibn al-Ṣaffār’s astrolabe treatise in Plato of Tivoli’s translation add Arabic–Latin. The works and translators are unseen by the #291 policy experiments. No claim is made about encoder pretraining. The source files come from the Aristotle Reader registry and the Arabic and Latin Corpus v0.4.0 (Würzburg, [CC BY-SA 4.0 edition](https://doi.org/10.5281/zenodo.21065898)). Source text, weights and vectors stay local.

The second round treats the first transfer as development. Confirmation uses *Generation and Corruption* (GC, H. H. Joachim, 314a–316b) and *Economics* (Oec, E. S. Forster, 1343a–1345b). Its Arabic–Latin test uses six additional procedures from the same translation (Arabic 27–32, Latin 28–33, zero-based TEI body paragraphs). This is passage-disjoint only for Arabic–Latin. No exact confirmation window occurs in development, first transfer or the natural panel.

Each roster includes both Greek cross-work directions, omissions, corruptions and permutations for one-to-one decisions, plus the original split/merge stress protocol. Reference labels are structural proxies. Split halves inherit membership. Consecutive paragraph numbers alone would misalign the astrolabe procedures. The explicit pairing in the preparer follows the operations, including locating the Sun, measuring altitude, day and night arcs, converting hours and finding culmination. It excludes unmatched introductory matter.

A separate contiguous boundary check uses Arabic 17–26 and Latin 20–27. Arabic 20–22 cover azimuth, daytime orientation and nighttime orientation toward the qibla. All three are represented in Latin 23, including the Córdoba direction. Neighboring procedures provide competing candidates. Two paragraph pairs also occur in the first transfer, so this is a diagnostic only. This mapping was checked against the text during preparation and has no independent expert adjudication.

## Rules and baselines

One-to-one comparisons reuse the exact #291 directional policy and the guarded chain from the prior replay, with an ablation that drops whitening. The split baseline is frozen raw length support. The previous split extension requires complete blocks supported by centered and whitened routing and their inclusion in a non-crossing chain. Count reciprocal CSLS window pairs with absolute cosine at least .70 for each member link. Compare minimum counts of zero through three on #291, maximizing correct gains subject to exact safety, preferring stronger support on ties. The winner (two votes) gained three correct decisions on #291 including two split edges, and made no changes on first transfer.

A local alternative lets an unmatched member join an adjacent member’s partner when centered and whitened pooled CSLS both rank it strictly first and at least a quarter of its windows, minimum two, have reciprocal support. This added one correct Saffar edge but introduced an error on the #291 disjoint control. Round two therefore requires at least two baseline anchors reciprocal in both views with two raw reciprocal votes each before adding local links. Both variants retain the two-vote complete-block extension. Compare a minimum of two or one local votes, retaining the quarter requirement. Select by total correct gain with zero regressions across #291, first transfer and the natural check. The one-vote variant won before scoring confirmation. It gained eight on #291 and four on first transfer, all four in Saffar split scenarios. Repeated variants can recover the same underlying passage.

## Reproduction

Use the original #291 historical cache as development. Download each transfer and confirmation input from the receipt’s `inputs` URLs to its exact `name` in one input directory. Both astrolabe files are reused. The preparer checks edition byte counts and hashes against the repository registries. With the existing pinned Dart encoder compiled as in the [original benchmark](ALIGNMENT_BENCHMARKS.md#ari-06--full-window-directional-coverage-and-complete-split-block-corroboration-dec-30), run

```sh
python tool/prepare_chain_transfer.py "$INPUT" "$OUT"
for dir in "$OUT" "$OUT/natural" "$OUT/confirmation"; do
  "$ENCODE" "$dir/encoding.json" "$E5_SMALL" "$dir/vectors.jsonl"
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_chain_transfer.py "$DEV" "$DEV/vectors.jsonl" "$OUT" "$OUT/vectors.jsonl"
python -m unittest discover -s tool -p 'test_*chain*.py'
```

The recorded run used eight interleaved encoder batches, checking sequence identities before restoring the original index order. All 663 first-transfer, 130 natural and 637 confirmation vectors were encoded without truncation. Six windows recur across the first and natural panels.
