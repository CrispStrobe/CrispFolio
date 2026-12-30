# ARI-06 · Three passages to one in Arabic–Latin

Keep the bracketed extension as an offline research candidate. Relative to the two-vote comparator, it added **14 correct decisions with no new wrong or lost correct links** on 1,813 Arabic–Latin reference links across 139 scenarios. This moves recall from 50.41% to 51.19%. All 14 gains came from simulated astrolabe merges, six in 3:1 and eight in 1:3. Several are repetitions after swapping the parent. There were 228 pre-existing errors across both rosters. Reader defaults stay unchanged.

| Panel | Baseline correct | Bracketed correct | Wrong before and after |
|---|---:|---:|---:|
| Development, including known natural boundary | 263/458 | 293/458 | 19 |
| Robert of Chester | 43/251 | 43/251 | 59 |
| Giles of Santarém | 307/451 | 307/451 | 5 |
| Other astrolabe translation | 150/376 | 152/376 | 53 |
| Other astrolabe natural boundary | 1/8 | 1/8 | 1 |
| First directed cross-work controls | 0 | 0 | 25 |
| Giles confirmation | 170/426 | 170/426 | 67 |
| Astrolabe confirmation | 243/301 | 255/301 | 6 |
| Confirmation cross-work controls | 0 | 0 | 12 |

On the known Plato of Tivoli panel the rule recovered the two missing links, reaching all three constituents and moving the whole panel from 4/10 to 6/10. One earlier wrong link remained. The same Arabic passage with a different Latin translation gained nothing under the frozen rule. Neither completely new work benefited. The original two-window threshold cannot be satisfied by a one-window aphorism. The one-vote alternative also requires both neighboring anchors.

The length-only relaxation of the anchor requirement with centered evidence gained 19 and 14 on the two new rosters but introduced two wrong edges on the earlier *On Breath* missing-parent control. Both length variants failed the development criterion, leaving the bracketed policy in place for confirmation.

**Exploratory replay after both rosters were inspected.** Keep bracketed blocks and require each extra centered length proposal to have a parent at least 1.5 times the median size of the other units in its own witness, measured in windows. This eliminated the two development errors and gained 42 correct on development, 19 on first transfer and 14 on confirmation, with zero new wrong or lost correct on all examined cases. The 33 Arabic–Latin gains include all three links at the second natural boundary and six Giles decisions. This is a retrospective result. Freeze it on a new translator and genuinely independent boundary and omission references before considering deployment.

## How the evidence works

Start with the exact [two-vote comparator](ARI06_CHAIN_TRANSFER.md). Enumerate consecutive triples in each direction. Each of the three members must independently prefer the same parent over all other candidates under centered balanced CSLS, without ties. It must also have its own reciprocal window winner with original cosine at least .70. Mutual strict winners prevent reuse of the same parent window across members in a view. Require another supporting view for each member (whitened or raw, with its own preference and vote checks). These views share E5-small weights. Independent constituent evidence here means distinct text windows, without implying statistically independent models.

The strict rule needs two votes per member in each supporting view and at least one existing link inside the block. The bracketed rule also permits one vote per member if reciprocal centered links immediately precede and follow the entire block. Reject overlapping proposed blocks and preserve existing links, including existing errors. No reference labels enter the scorer.

Select the largest gain with zero newly wrong and zero lost correct links in every development case. Compare against the previous two-vote rule at the individual-edge level. The known Plato of Tivoli panel and the previous IA, Spir and Saffar panels are development only. On the first transfer, lock the bracketed rule. After inspecting those results, compare two additional rules allowing unanchored triples when the larger total window count is at most twice the smaller. One keeps the second-view requirement and one relies on centering alone for these extra blocks. Select again on all examined cases before processing confirmation. Results for unselected rules are diagnostics.

## Source and evaluation limits

The [Arabic and Latin Corpus v0.4.0](https://doi.org/10.5281/zenodo.21065898) from Würzburg is CC BY-SA 4.0. Use the pinned registry and edition hashes. Paragraph indices are zero-based within TEI body text. The references were selected from the texts before scoring and are structural proxies without external expert adjudication.

- Robert of Chester, al-Khwārizmī’s *Algebra*. Eleven Arabic topic spans within the opening paragraph correspond to Latin paragraphs 2–12, using the equation types and worked examples to place cuts.
- Giles of Santarém, medical aphorisms attributed to Ibn Māsawayh. Nineteen pairs in the first transfer, then eighteen more. The second sample uses a changed paragraph offset after an intervening discrepancy.
- Ibn al-Ṣaffār, Latin version attributed to John of Seville in two manuscripts, catalogued as anonymous. Sixteen procedure pairs and a separate natural boundary in the first transfer. Thirteen further procedures in confirmation. The Arabic text overlaps earlier work with Plato’s translation. The new Latin witness differs. Do not treat this attribution as a certain third translator.
- The natural case compares Arabic paragraphs 19–26 to Latin 20–25. Arabic 20–22 cover azimuth and daytime and nighttime orientation toward the qibla. All correspond to Latin 21. It is the same Arabic boundary used with Plato, so this tests another translation of a known passage.

Chester and Giles are unseen in the development rule’s training and selection panels. No encoder pretraining exclusion is claimed. Confirmation reuses translators with disjoint passages. No exact encoded window repeats between the two new rosters. Both use the pinned E5-small Q8_0 and all 24-word windows (456 and 324 distinct inputs respectively). No model, source text or vectors are committed.

For each matched panel, test intact, disjoint, and three triple positions with each side merged in turn. Keep all original windows in a simulated merge. Drop a member, omit the parent, or move the parent by one place. The stress cases repeat original material and should never be counted as independent historical discoveries. Include all directed cross-work controls separately. The [receipt](benchmarks/wide-transfer.json) records per-panel totals and changed cases as added correct and newly wrong counts.

## Reproduce

Prepare the previous transfer and natural cache using [the prior instructions](ARI06_CHAIN_TRANSFER.md#reproduction). Save each new receipt input under its key in the input directory, using the exact URL recorded. Use the same Dart encoder and pinned model as before.

```sh
python tool/prepare_wide_transfer.py "$INPUT" "$WIDE"
for dir in "$WIDE" "$WIDE/confirmation"; do
  "$ENCODE" "$dir/encoding.json" "$E5_SMALL" "$dir/vectors.jsonl"
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_wide_transfer.py "$PREVIOUS" "$WIDE" --confirm
python -m unittest discover -s tool -p test_wide_transfer.py
```
