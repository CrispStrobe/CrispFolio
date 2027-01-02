# ARI-06 · Residual completion on independently annotated natural sentence groups

Research only, no reader changes. This extends [natural boundary and omission benchmarks](ARI06_NATURAL_BOUNDARY_OMISSIONS.md) and addresses the zero natural gains of [complementary region coverage](ARI06_COMPLEMENTARY_COVERAGE.md). Unlike structural Arabic–Latin paragraph proxies, the group truth is Xu & Yvon's [TransRead/LIMSI human CES annotation](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels) ([LREC 2016](https://aclanthology.org/L16-1099/)); annotations and database rights are CC BY-SA 4.0. No annotation was written by the model.

This tests literary English–French alignment, not an ancient-language word or span promotion. The earlier parent-rejection benchmark used single top-one candidates and passage-prompt embeddings; the comparator here is *reciprocal CSLS* on query-prompt sentence vectors. Do not equate their different baselines or metrics.

## Design

- Partition each edition independently at its first 128 sentences, without looking for a complete gold group at the cut. For each of two development novels, fit cross-work lexical associations only from complete 1:1 pairs in both tails beyond that boundary; exclude exact normalized prefix repeats. The lexicon has 47 reciprocal associations supported across 490 training pairs. No qualification label or text is used to fit it.
- E5-small Q8_0 (the existing pinned MIT GGUF, 131,624,960 bytes, SHA-256 0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8) encodes independent sentence strings. Long sentences are split into balanced consecutive chunks of at most 80 whitespace-separated words and pooled by word count. Every encoder cache is checked for its prompt, input and sequence SHA-256, dimension, model, order, and non-truncation. There is no paid inference.
- From the exact reciprocal CSLS baseline, enumerate contiguous groups of two through four on either side of an already matched anchor. No other group member can already be linked elsewhere. A preceding or following reciprocal link must immediately bracket the proposed split on both ordered editions. The full proposed pool must prefer the parent over all other candidates. Measure marginal contribution by removing each newly proposed member; also project the parent and member off the vector representing the rest of the block. Reject unstable residual norms and compare residual similarity against the full competing parent roster. Residual evidence is a different geometric view of the **same encoder**, not independent model weights.
- Separate lexical evidence is either a trained cross-work association or an identical long normalized token (such as a cognate or name). Each new member must contribute a parent term not supported by any sibling for the lexical rule. No term credit is shared among siblings.
- Nested passing candidates may become a larger block; incompatible competing maximal blocks abstain. Keep every baseline edge. Candidate scores see text-derived vectors/terms, lengths and witness order, never annotation IDs, work identity, boundary labels or translator identity.

On development, select the maximum complete-group gain, then compatible-edge gain, with **zero new wrong, zero new unknown and zero lost correct**. Select the independent lexical alternative independently on development. In this experiment it is the same policy. Before evaluating the qualification scores, separately freeze two higher-floor robustness alternatives from the same development grid: stricter residual+lexical, and two-bracket lexical. No policy is refitted to qualification.

## Sources and scope

The published [source pins](../tool/natural_residual_sources.json) cover every complete CES text and alignment file at the immutable TransRead revision. All bytes, SHA-256 and Git blob identities are checked before parsing. Each full CES group inventory covers each sentence ID exactly once before independent prefix clipping.

| Role | Works | Translation scope |
|---|---|---|
| Development | Jane Eyre; Voyage au centre de la Terre | Noëmi Lesbazeilles-Souvestre; Frederick A. Malleson |
| Replay / extended prefix | Emma; Les Travailleurs de la mer; Alice's Adventures in Wonderland | Pierre de Puliga; W. Moy Thomas; Henri Bué |
| New works and translators | La Faute de l'abbé Mouret; The Last of the Mohicans | Ernest Alfred Vizetelly; Auguste-Jean-Baptiste Defauconpret |

For the two new works, independently check the edition family by matching each eligible normalized CES sentence in the first 128 (at least 20 alphanumeric characters) against the full historical Gutenberg witness. Zola: translated English [PG14200](https://www.gutenberg.org/ebooks/14200), 114/114; French [PG6558](https://www.gutenberg.org/ebooks/6558), 113/113. Cooper: French translation [PG16236](https://www.gutenberg.org/ebooks/16236), 117/121; original English [PG940](https://www.gutenberg.org/ebooks/940), 98/123. These checks identify translation families, not exact transcription or edition revisions; the supplied original CES files remain the truth. The two named fresh translators are outside training and development. No encoder-pretraining exclusion is claimed. Some short normalized phrases repeat in unrelated works; qualification receipts count new edges containing a development text repeat separately. No payload, annotations, model or vectors go into Git.

A closed positive group supplies compatible sentence edges, not sure Cartesian links for many-to-many groups. A complete group counts only if every unit on both sides is covered by at least one internal predicted link and neither has an external incident link. A group clipped by the prefix is unknown/partial; adding any edge involving such uncertainty fails the gate, even though it is not established wrong. A one-sided CES group establishes actual natural absence. Cross-work offers are wrong. Neither synthetic omission nor a prefix cut is a genuine untranslated sentence.

For each panel, retain the intact natural candidates, omit every seventh unit on each side in turn, use directed cross-work rosters, and add complete distractor prefixes as mixed target rosters. Baseline links are immutable. Scenario counts repeat reference groups and are not counts of unique historical translation discoveries.


## Frozen results

The selected residual+lexical policy (one ordered bracket, raw extra floor .68, marginal gain at least -.005, strictly positive pooled margin, residual cosine at least .10 and strictly positive residual margin) and the independently selected lexical policy are identical. The prequalification stricter version raises the raw floor to .80, marginal gain to .005 and pooled margin to .015; it yields the same qualification gains.

| Stage | Compatible reference edges | Correct before → after | Complete groups before → after | Existing wrong before / after | New unknown / lost correct |
|---|---:|---:|---:|---:|---:|
| Development, all scenarios | 997 | 703 → 719 | 548 → 564 | 159 / 159 | 0 / 0 |
| Replay, all scenarios | 1,978 | 1,191 → 1,202 | 834 → 841 | 413 / 413 | 0 / 0 |
| Fresh, all scenarios | 1,000 | 798 → 806 | 662 → 666 | 111 / 111 | 0 / 0 |
| Development, intact natural | 271 | 191 → 196 | 149 → 154 of 212 | 8 / 8 | 0 / 0 |
| Replay, intact natural | 420 | 252 → 255 | 178 → 180 of 276 | 16 / 16 | 0 / 0 |
| Fresh, intact natural | 269 | 214 → 216 | 179 → 180 of 222 | 1 / 1 | 0 / 0 |

**Zero new wrong in every selected or stricter qualification case.** The fresh gain is two unique compatible edges in Defauconpret's translation, with one additional complete human-annotated group in the intact roster, repeated across four stress scenarios. Vizetelly gains nothing. The replay gains three unique compatible edges and two complete groups in intact natural rosters; no gain across qualification contains a normalized text repeat from development. The lexical-only two-bracket guard gains more but adds one wrong in fresh and seven in replay, so it fails the exact gate.

The [frozen development grid](benchmarks/natural-residual-development.json), [prequalification guard freeze](benchmarks/natural-residual-guards.json) and [transfer receipt](benchmarks/natural-residual-transfer.json) retain exact case counts, changed compatible/wrong/unknown refs, source pins and cache hashes. The local replay encodes resumed after disk-full interruption; the existing encoder validates the complete prefix and drops only a final unterminated record. All 519 development, 519 fresh and 772 replay vectors were validated, with no truncation.

### Cross-language historical replay

As a separate check, restore the original edition token order from the already verified Arabic–Latin reader-pack slices, and paragraph order from the earlier Plato structural panel. Use the same frozen English–French geometric policies, with the original independently learned Arabic–Latin lexical associations; no historical policy tuning and no extra model encodes. The [historical replay receipt](benchmarks/natural-residual-historical.json) preserves the same original full-vector or Plato pooled-vector baselines and compares changed edges to the prior cited rule. All variants abstain on development (109/210 correct), holdout (174/464), natural (39/98), confirmation (11/42) and Plato (15/32), without adding wrong edges. These are replayed structural or citation reference proxies, not independent human gold. Complete groups there are present-reference connected components only.

This human-gold improvement does not remedy the Arabic–Latin natural triple failure of the latest [relative-parent guard](ARI06_RELATIVE_TRANSFER.md). No reader promotion. Next, independently annotated historical excerpts need wider surrounding context and short constituent evidence rather than relaxing the current gates on examined data.

## Reproduction

Fetch the files listed by the source pins from the exact pinned revision into a local source directory preserving the work-directory names. Use the existing compiled query-prompt semantic encoder and pinned E5-small model. Development must be frozen before scoring replay or fresh sources.

```sh
PINS=tool/natural_residual_sources.json
python tool/benchmark_natural_residual.py prepare development "$SRC" "$PINS" "$OUT/development"
"$ENCODE" "$OUT/development/encoding.json" "$E5" "$OUT/development/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_natural_residual.py score development "$SRC" "$PINS" "$OUT/development"
FROZEN="$OUT/development/receipt.json"
python tool/benchmark_natural_residual_guards.py freeze "$FROZEN" "$OUT/guards.json"
for stage in replay fresh; do
  python tool/benchmark_natural_residual.py prepare "$stage" "$SRC" "$PINS" "$OUT/$stage" --frozen "$FROZEN"
  "$ENCODE" "$OUT/$stage/encoding.json" "$E5" "$OUT/$stage/vectors.jsonl"
  OPENBLAS_NUM_THREADS=1 python tool/benchmark_natural_residual.py score "$stage" "$SRC" "$PINS" "$OUT/$stage" --frozen "$FROZEN"
  OPENBLAS_NUM_THREADS=1 python tool/benchmark_natural_residual_guards.py score "$FROZEN" "$OUT/guards.json" --stage "$stage" --source "$SRC" --pins "$PINS" --output "$OUT/$stage"
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_natural_residual_historical.py "$PREVIOUS" "$ALCORPUS_XML" "$SAFFAR_CACHE" "$FROZEN" "$OUT/guards.json" "$OUT/historical.json"
PYTHONPATH=tool python -B -m unittest discover -s tool -p 'test_benchmark_natural_residual.py'
```

All heavyweight encodes are local. Existing lightweight Python regression tests run in the current suite; no new GitHub Actions job.
