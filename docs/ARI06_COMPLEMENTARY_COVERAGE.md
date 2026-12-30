# ARI-06 · Complementary content coverage and unseen-translator controls

**Research only; do not promote to the reader.** The new evidence rule is additive over reciprocal CSLS: it gained three correct decisions on the cited translator holdout without adding wrong edges, but those are repetitions of one John of Seville interval and all three were already recovered by the earlier [cited semantic rule](ARI06_CITED_SEMANTIC_TRANSFER.md). It did not improve recall on any natural boundary or omission panel. The separate semantic-only diagnostic added false links and is rejected.

This is complementary to the latest [wide-block transfer](ARI06_WIDE_TRANSFER.md), not a direct improvement over its balanced-window comparator. That work uses sequence brackets and reciprocal window votes. Here region matching is independent of passage order, and a cross-work lexical association provides a different kind of evidence.

| Fold | Reference edges | Baseline correct | Lexical + region correct | Wrong before / after | Same-model diagnostic new wrong |
|---|---:|---:|---:|---:|---:|
| Development (synthetic) | 210 | 109 | 110 | 24 / 24 | 0 |
| Hermann / John (synthetic replay) | 464 | 174 | 177 | 73 / 73 | 2 |
| Natural 1:2 citation replay | 98 | 39 | 39 | 6 / 6 | 3 |
| Natural 1:3 / 1:4 citation replay | 42 | 11 | 11 | 4 / 4 | 1 |
| Plato of Tivoli paragraph panels | 32 | 15 | 15 | 1 / 1 | 0 |
| Later Mesue (anonymous / Giles of Santarém) | 184 | 39 | 39 | 20 / 20 | 0 |

All baseline errors remain, and the exact edge gate found **zero newly wrong or lost correct** for the selected lexical rule. The same-model-only diagnostic gained seven on development, but its qualification errors disqualify it. Do not combine counts from differently segmented comparators as a single deployment recall rate; these scenarios also repeat reference passages.

## Evidence and selection

1. Partition each candidate into balanced, non-overlapping chunks of at most 16 whitespace-separated words. Every constituent must select its own reciprocal, uniquely best region in the complete opposite pool. The original anchor must have its own region too; no region can be reused. Pool the proposed constituent vectors and require the parent to beat every competing parent.
2. Require distinct lexical support in each newly added constituent's assigned region. The cross-work Arabic–Latin stem associations exclude exact normalized development repeats and are fitted only on the original cited training fold. A coarse stem matched by a sibling anywhere in the parent is not exclusive; a bipartite match prevents repeated credit for a fine or coarse stem. The anchor can be required to have its own lexical term as well.
3. Consider blocks of two through four members, with no passage positions, citation coordinates, gold, translation identity, or length ranks supplied to inference. Leave every previous CSLS edge unchanged. Reject whole blocks that conflict in either direction. A fine unit already linked elsewhere cannot be reassigned.
4. An initial strict anchor-lexical development grid had no lexical gains. Before evaluating qualification, the development-only grid was expanded to allow the already accepted anchor to rely on distinct semantic-region evidence. Select the greatest safe development gain with independent lexical support. The frozen selection has region floor .65, strictly positive region and pooled margins, and one exclusive lexical match per additional member. The separate same-model diagnostic uses pooled margin .01 and no lexical constraint. Never choose between these on the qualification scores.

The [development receipt](benchmarks/complementary-coverage-development.json) preserves the complete final grid and frozen scorer and lexicon digests. The [transfer receipt](benchmarks/complementary-coverage-transfer.json) records the qualification evaluations, pins, individual changed links, and exact overlap with the original selected cited rule. Reader promotion is false.

## Natural and additional translator evidence

The previous reader-pack citation folds retain their exact editorial Arabic reference cuts, independently shuffled candidate pools, and verified full-unit E5 vectors. They are replays, not new blind witnesses.

For Plato of Tivoli, keep the earlier 10:8 paragraph map (Arabic paragraphs 17–26, Latin 20–27, zero-based), including the genuine 3:1 group at Arabic 20–22 / Latin 23, and explicit synthetic omissions/disjoint controls. Add the later contiguous Arabic 33–42 / Latin 34–41 roster. The procedures for azimuth, the square, distance, zodiacal ascent and lunar position are matched by content; Arabic 39–40 (houses) and 42 (non-original rising-amplitude appendix) have no partner in that Latin tail; Latin 41 (January/calendar procedure) has no partner in the Arabic tail. Arabic 41 maps to Latin 40. Later Plato target passages are new to this comparison, **not all new source passages to the project**: Arabic 33–39 are in the recent other-translator wide-transfer roster.

The separate Mesue work uses Arabic 46–62, beyond the recent wide-transfer rosters (which end at 45), with two actual Latin editorial witnesses: anonymous A and Giles of Santarém B. Paragraph topic/procedure comparisons were fixed before this frozen transfer. A has an empty paragraph 58; B's paragraph 45 is empty and the corresponding Arabic equal-medicines aphorism 47 has no candidate partner. Include the natural intact candidates, additional synthetic omission, disjoint, and explicit contiguous three-way merge controls in both directions. The unnamed translator is a distinct edition witness; anonymity does not establish the identity of a new named translator. Giles and Plato are absent from this method's training/development.

These new paragraph maps are manually content-checked structural proxies, not independent human gold or a uniformly sampled translation test. Original XML is checked against the pinned registry byte lengths and SHA-256. For new source panels, use word-weighted region pooling for the baseline, **not** the prior full-E5 or balanced window-chain baseline. This also makes short aphorisms particularly challenging. No edition text or model/vector cache belongs in Git.

## Reproduction (local, no additional CI jobs)

Reproduce the original local cited benchmark inputs and vector caches using the instructions in the cited semantic benchmark. Use verified local Alcorpus XML files named by registry ID plus .xml. The existing pinned MIT multilingual E5-small Q8_0 and Dart encoder provide region vectors, with the same query prompt, no truncation and verified cache identity.

```sh
# PREVIOUS contains train, development, holdout, natural, confirmation.
# SRC contains pinned edition XML; OUT is a new local directory.
# ENCODE is the existing compiled semantic encoder; E5 is the pinned model.
python tool/benchmark_complementary_coverage.py prepare development "$PREVIOUS" "$SRC" "$OUT/development"
"$ENCODE" "$OUT/development/encoding.json" "$E5" "$OUT/development/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_complementary_coverage.py score development "$PREVIOUS" "$SRC" "$OUT/development"
FROZEN="$OUT/development/receipt.json"
for stage in holdout natural confirmation saffar; do
  python tool/benchmark_complementary_coverage.py prepare "$stage" "$PREVIOUS" "$SRC" "$OUT/$stage" --frozen "$FROZEN"
  "$ENCODE" "$OUT/$stage/encoding.json" "$E5" "$OUT/$stage/vectors.jsonl"
  OPENBLAS_NUM_THREADS=1 python tool/benchmark_complementary_coverage.py score "$stage" "$PREVIOUS" "$SRC" "$OUT/$stage" --frozen "$FROZEN"
done
python tool/benchmark_complementary_aphorisms.py prepare "$PREVIOUS" "$SRC" "$OUT/aphorisms" "$FROZEN"
"$ENCODE" "$OUT/aphorisms/encoding.json" "$E5" "$OUT/aphorisms/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_complementary_aphorisms.py score "$PREVIOUS" "$SRC" "$OUT/aphorisms" "$FROZEN"
PYTHONPATH=tool python -B -m unittest discover -s tool -p 'test_benchmark_complementary_coverage.py'
```

Future qualification should use independently annotated 3:1 and natural omission references in entirely new works and named translations. A gain among synthetic variants or a zero-addition rule is not enough.
