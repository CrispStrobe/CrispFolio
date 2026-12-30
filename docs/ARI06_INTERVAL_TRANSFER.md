# ARI-06 · Interval chains on Arabic–Latin astronomy

**Keep this experiment offline.** The revised rule recovered 12 more correct links on the original excerpts while removing one error. It failed the zero-new-error gate when passages were deleted or swapped.

| Original excerpts | Reference links | Previous mass rule | Frozen interval rule | Revised interval rule |
|---|---:|---:|---:|---:|
| Thābit, solar year | 30 | 9 correct, 2 wrong | 18 correct, 3 wrong | 16 correct, 1 wrong |
| Ibn al-Haytham, configuration of the world | 16 | 7 correct, 0 wrong | 7 correct, 0 wrong | 12 correct, 0 wrong |
| Combined recall | 46 | 34.8% | 54.3% | 60.9% |

Only the frozen comparison is a first test on these works. The revision was developed after inspecting the errors. Neither translator can be certified as unseen. The solar-year translation is anonymous and the other is tentatively attributed to Michael Scot. The references are provisional topic correspondences selected from the editions before scoring. Bilingual review is outstanding.

## Method and failure analysis

The [interval rule](../tool/semantic_interval_chain.py) starts from [mass recovery](ARI06_MASS_TRANSFER.md). It projects child midpoints onto normalized parent intervals, requires 75% overlap and at least three parents anchored by overlapping passages, and checks the neighboring anchors for order. It uses centered, whitened and raw semantic scores to fill gaps or extend a parent. Scores share an encoder. The views do not provide statistically independent confirmation.

On Thābit, the mass rule extended Latin paragraph 4 into Arabic paragraph 25. The first interval rule then added paragraph 24 to the same parent. The reference puts both in paragraph 5. The revision removes detached mass extensions near a competing anchor before filling gaps, and permits adjacent runs with unanimous semantic winners, overlapping intervals and reciprocal window evidence. It leaves the pre-existing erroneous link from Arabic 14 to Latin 1.

| Completed replay | Cases | References | Mass correct | Revised correct | Mass wrong | Revised wrong | New wrong | Lost correct |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Prior development suite | 405 | 3,730 | 2,260 | 2,430 | 393 | 393 | 0 | 0 |
| Astronomy originals, reversals, Latin omissions and mismatches | 18 | 322 | 108 | 193 | 16 | 14 | 0 | 0 |

Reversals and omissions reuse passages. The 85 additional decisions in the second row include the 12 original gains. On the earlier actions and visibility excerpts, correct links rose from 16 to 22 of 31. Both retained all six target links.

**Additional stress cases failed.** In the solar-year replay, dropping Arabic paragraph 2, 13, 14 or 18 and swapping the first two Latin paragraphs each produced a new wrong link. These five errors are outside the table. The overlapping-boundary panel also showed a mass error after removing Arabic index 8. The extended run stopped during that panel when the workspace filled. Do not infer a full stress error rate. The next experiment should test whether an alternative path with a skipped passage explains the evidence nearly as well before extending a parent.

## Sources and reproduction

[Arabic and Latin Corpus v0.4.0](https://doi.org/10.5281/zenodo.21065898), University of Würzburg, CC BY-SA 4.0. Use the four registry entries for thab-ann and alhaz-conf in Arabic and Latin. Save each file under its ID without the alcorpus- prefix. The preparer checks source hashes. The measured run used 231 windows with the previous E5-small encoder.

Indices start at zero. Thābit uses Arabic paragraphs 0–29 against Latin 0–5, in groups of 7, 1, 2, 4, 10 and 6. The second excerpt uses Arabic 5–18 against Latin 0–5. Arabic 8 and 10 overlap adjacent Latin units. Only the opening two sentences of Arabic 18 belong to this excerpt. All labels remain outside prediction.

Follow the [earlier setup](ARI06_MASS_TRANSFER.md#reproduce) for the encoder and prior caches. Omit the optional prior flag to score only the astronomy works. The CLI includes the additional stress tests. The published reporting wrapper and synthetic tests need a clean run after workspace recovery.

```sh
python tool/prepare_interval_transfer.py "$INPUT" "$FRESH"
"$ENCODE" "$FRESH/encoding.json" "$E5_SMALL" "$FRESH/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_interval_transfer.py "$FRESH" --prior "$RELATIVE" "$WIDE" "$PREVIOUS"
python -m unittest discover -s tool -p test_interval_chain.py
```
