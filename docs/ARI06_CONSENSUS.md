# ARI-06 recovering links from two alignment paths

This benchmark-only extension starts from the [overlap filter](ARI06_OVERLAP.md). It can add links and never deletes one. Existing errors therefore persist. Reader defaults stay unchanged.

## Selection and evidence

We searched short conjunctions of confidence, anchor, displacement and window criteria on the six overlap suites. The search used reference labels to reject rules with errors. All six suites are development data. The inference function receives vectors, predicted links, paths and marginal matrices only.

Both best paths must contain the proposed link. Each model must assign at least 0.60 path marginal probability. Count common links with both marginals at least 0.80 and divide by the larger passage count to obtain anchor density. Require at least 0.30 density and unique reciprocal window evidence in each encoder.

Double-center each window similarity matrix by subtracting row and column means and adding the grand mean. For each window, compare its best match in the proposed passage with its best match anywhere. Average the differences in each direction and take the better mean. This lets a short child match a subset of a longer parent. Accept any of three patterns.

* At anchor density ≥0.50 and mean reciprocal displacement ≤0.14, require both marginals ≥0.70 and mean centered base similarity ≥0.004.
* At density ≥0.50 and displacement ≤0.20, require mean deficits no worse than 0.002 for base and 0.001 for small.
* Between strict anchors on both sides, require nonnegative small mean and base deficit ≤0.001.

The [first transfer run](benchmarks/transfer-first.json) used the first and third patterns without the global 0.60 floor. It gained 504 correct links in development. On the first three Arabic–Latin works it added 13 correct links and one wrong link. Removing Arabic paragraph 5 of De plantis produced a spurious link to Latin paragraph 5 with path marginals 0.556 and 0.504. This motivated the floor. The revised rule also includes the second pattern from development search.

## Arabic–Latin protocol

The following provisional correspondences were selected by reading the pinned TEI before scoring. They have no independent bilingual adjudication. Indices are zero-based body paragraphs, inclusive. Translator names come from the corpus roster and are absent from named Arabic–Latin development credits. Anonymous translators may overlap.

| Work ID | Translator | Arabic | Latin | Correspondence |
|---|---|---|---|---|
| nico-plan | Alfred of Shareshill | 0–9 | 0–9 | Plant life, sensation and philosophical opinions in order |
| albu-abbr | Adelard of Bath | 1–5 | 3–7 | Chapters II–VI in order |
| jazzar-obl | Constantine the African | 9–16 | 4–6 | Remedies 9–13 → 4, Galen and regimen 14–15 → 5, hoopoe and crane 16 → 6 |
| abeng-simplmed | Simon of Genoa | 1–7 | 6–12 | Seven tastes from unctuous to sour in order |
| ibntum-unione | Mark of Toledo | 5–8 | 23, 25–27 | Four theological passages in order, standalone Latin rubric 24 excluded |

Only the last two works were unseen when the revised rule was frozen. Retire all five from future blind evaluation. Each work contributes an intact pair, its reverse, all single omissions on each side and mismatches against the other Latin excerpts. Cross-work negatives assume no corresponding passages. Rows repeat passages, so counts are descriptive. Neither a large number of perturbations nor nominal translator separation establishes generalization.

## Revised results

[Development receipt](benchmarks/consensus.json) against the overlap baseline. No new wrong links or lost correct links in any of these suites. The main suite crosses 75% recall, from 69.53% to 75.70%. Split/merge recall rises from 3,199 to 3,458 of 4,844 (71.39%).

| Suite | Cases | Correct before → after | Wrong remaining |
|---|---:|---:|---:|
| Main | 571 | 5,276 → 5,744 of 7,588 | 308 |
| Shift | 84 | 151 → 152 of 226 | 88 |
| Boundary | 56 | 179 → 191 of 236 | 72 |
| Middle | 28 | 109 → 112 of 168 | 12 |
| Separated omissions | 20 | 166 → 181 of 300 | 15 |
| Topical negatives | 6 | No reference links | 13 |

[Arabic–Latin transfer receipt](benchmarks/transfer-recall.json). No new errors or lost correct links in the revised run. Each row includes the intact excerpt, its reverse, omissions and four mismatches with the named work on the Arabic side.

| Translator | Cases | Correct before → after | Wrong remaining |
|---|---:|---:|---:|
| Simon of Genoa | 20 | 66 → 76 of 98 | 12 |
| Mark of Toledo | 14 | 9 → 25 of 32 | 8 |
| Alfred of Shareshill | 26 | 193 → 199 of 200 | 7 |
| Adelard of Bath | 16 | 41 → 41 of 50 | 13 |
| Constantine the African | 17 | 46 → 58 of 88 | 17 |

On the two fresh works, recall rose from 75/130 (57.69%) to 101/130 (77.69%). The original excerpts rose from 7 to 11 of 11 with one existing wrong link. Reverse direction gained three and omissions gained 19. Omissions alone remain below target at 79/108. Five of the 20 remaining wrong links came from mismatches. Both fresh excerpts are one-to-one. The only natural split/merge panel here is Constantine, already used in the first round. Its repeated multi-link references gained three correct links.

## Reproduction

Follow the [encoder setup](ARI06_GLOBAL_ENCODERS.md#reproduction). SOURCE contains the ten pinned files named by the roster, including the alcorpus- prefix. Use the CrispEmbed executable built from tool/global_crispembed.cpp. The transfer runner checks source and model digests and keeps source text local.

```sh
export OPENBLAS_NUM_THREADS=1
python -m unittest discover -s tool -p 'test_*.py'
python tool/benchmark_overlap.py "$FRESH" "$RELATIVE" "$WIDE" "$PREVIOUS" --workers 5 --consensus > consensus.json
python tool/benchmark_transfer_recall.py "$SOURCE" "$ENCODER" "$SMALL_GGUF" "$BASE_GGUF" > transfer-recall.json
```
