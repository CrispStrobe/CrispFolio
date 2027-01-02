# ARI-06 · Ordered reciprocal parent challenge

Offline research only. This study builds on the latest [skip-path method](ARI06_SKIP_PATH.md), the [E5 parent-local experiment](ARI06_E5_PARENT_NATURAL.md) and the existing [CES rejection method](ARI06_CES_E5_RELEASE_HOLDOUT.md). The reader is unchanged.

## Why a new parent gate

The original three-anchor document gate accepted all 12 unrelated Greek single-decoy parents, so it could not reliably distinguish corresponding passages from unrelated text. Raw pooled similarity is not enough either: on the earlier Greek development panels, intact parent similarities were 0.839–0.844, while unrelated parents reached 0.839. Arabic–Latin decoys sometimes scored higher than the true parent.

The new [order-aware evidence](../tool/semantic_parent_evidence.py) tests the ordering of strict reciprocal matches, computed independently within each candidate parent pair at the passage and 24-word window scales. Use raw balanced unit scores, raw CSLS windows, and centered CSLS windows. The length of the strictly increasing chain (LIS) is compared with the conditional null distribution of the LIS of permuted target order: exact enumeration up to six anchors, otherwise 512 reproducibly sampled permutations with a plus-one tail estimate. Coverage is the chain length divided by the shorter sequence length. This is a diagnostic conditional order statistic, **not** a calibrated probability that a text is parallel; all three views share E5, and the min-tail statistic is not a multiple-testing-corrected p-value. Candidate parent names are opaque keys, not labels.

The [evaluation driver](../tool/benchmark_e5_parent_challenge.py) uses the union of the previous parent-local and the latest skip-path predictions and the immutable raw baseline as a deliberately strong comparator. It evaluates three distinct changes:

1. Reject edges whose document pair fails the order gate, including old raw false positives. Do not rematch rejected links. Unlike the prior additive-only gate, this can remove existing correct links, so the exact no-loss test is mandatory.
2. Recompute the skip/interval/chain methods in supported parent pools. Admit a local candidate only with global semantic evidence, reciprocal window evidence and no conflict with fixed same-parent links. A new local raw match must have been unoccupied in the original parent and receive reciprocal global unit support. Never reuse new matches as evidence, resolve competing claims by abstaining, and do not infer the Cartesian product of a group.
3. Evaluate an additional reject-only weak-edge ablation. It may delete an existing edge only when raw similarity, directional winner count, and reciprocal evidence all fall below selected thresholds. Keep its effects separate.

The parent grid (480 policies), local recovery grid (120) and weak-edge grid (54) select only on the previously measured #338 development panels, adding combined all-absent pools. Parent selection maximizes removed wrong decisions subject to zero new wrong, unknown or lost correct edges vs. the union. Recovery maximizes correct gains with the same constraints. Ties prefer less restrictive parent gates and more restrictive recovery/veto thresholds. The frozen parent policy is `(raw_floor=0, coverage=.10, order_tail=.05, contrast_disabled=1)`; the local policy is `(raw_floor=.80, unique_winning_views=2, reciprocal_vote_views=1, allow_local_raw=true, bracket_required=false)`. Crossings still veto additions. The weak-edge policy selected on development is `(.76, 1, 1)`. The qualification driver checks the parent/local development selection before opening the qualification vectors.

## Independent reference material

- Greek–English: 74 newly selected Ugarit human-word-alignment rows across later Iliad, two disjoint Crito excerpts, and Cyropaedia. Exclude all 132 row IDs previously used by the earlier Ugarit retrieval and #338 natural experiments, and exact normalized row repeats. As before, only existing punctuation yields boundaries, a sure word edge establishes a projected positive edge, and any unmarked or possible-only same-row edge is unknown. The source corpus and works have been used in prior research; the new rosters are passage-disjoint, not unseen witnesses or proof of independence from pretraining.
- Arabic–Latin: al-Biṭrūjī, *On Astronomy*, chapters 3, 5 and 8. This Arabic/Latin edition pair is new to the natural split research. Keep the Arabic's actual editorial section milestones (`section` and `unnumbered`) as units and the corresponding original Latin paragraphs as units: 21:6, 30:7, and 18:4. Exactly matching unique ordered marker lists are required. No fixed-size synthetic splits define gold. Cross-chapter negatives are intentionally hard; they are out-of-scope reference mismatches, not claims that no semantic relation exists.
- Arabic–Latin: Abū Maʿšar, *Great Introduction*, John of Seville's translation, Arabic paragraphs 905–914 and Latin 1069–1076 (Book VIII). This is a new natural paragraph comparison in a work already used by the cited-range studies, not a new translator. The 10:8 paragraph units share an exact sequence of unique section milestones. Cross-work negatives also test the astronomy/astrology pairing. The underlying [Arabic and Latin Corpus v0.4.0](https://doi.org/10.5281/zenodo.21065898) edition is CC BY-SA 4.0, with its precise source hashes and credit retained in the receipt. Section membership is a scholarly structural proxy, not exhaustive bilingual word/sentence adjudication.

Both directions, intact, mixed, directed single-decoy and combined absent pools, single deletions, and first-target adjacent swaps. Perturbations reuse the natural material; the scenario totals are not independent samples. The full qualification uses the same fixed rule for both language pairs. Strict qualification additionally requires no new wrong/unknown or lost correct edge versus the individual raw, skip, and previous parent-local comparators, not only their union.

## First challenge results (160 fresh scenarios)

All 434 development and 628 qualification vectors were produced with the pinned actual E5-small Q8_0 encoder, not synthetic similarities. There were no truncated windows. The development-selected parent gate removed 175 wrong decisions across 68 development scenarios, with no correct loss or new wrong/unknown edge versus the union; local recovery added nine correct decisions there.

| Pair and method | Correct | Wrong | Unknown | New wrong vs. union | Lost correct vs. union |
|---|---:|---:|---:|---:|---:|
| Greek–English, union | 660 | 365 | 0 | 0 | 0 |
| Greek–English, parent reject | 660 | 118 | 0 | 0 | 0 |
| Greek–English, parent recover | 671 | 119 | 0 | 1 | 0 |
| Arabic–Latin, union | 561 | 147 | 0 | 0 | 0 |
| Arabic–Latin, parent reject | 561 | 23 | 0 | 0 | 0 |
| Arabic–Latin, parent recover | 566 | 23 | 0 | 0 | 0 |

The parent veto alone removes **371 wrong decisions** (72.5% of the union's 512 wrong decisions), preserves all 1,221 correct decisions and introduces no unknown predictions. Directly applying the same veto to the skip-path comparator removes 247 Greek and 124 Arabic wrong decisions and preserves 657 and 530 correct decisions respectively. This is a true reject-only result, not a comparison of the larger union against a smaller baseline. The first challenge accepted 48/48 positive parent instances in each language, but also 12/72 Greek negative parent instances (0/72 Arabic). All counts include repeated scenarios and are not counts of independent unique links.

**Do not promote the recovery policy from this result.** It adds 16 correct decisions vs. the union but also a wrong Greek edge in the mixed forward Crito-later-b scenario (source unit 9, target unit 9 in the unrelated Iliad parent). Even the Arabic union result inherits some wrong predictions not present in the individual skip or raw comparators. The weak-edge veto has no additional effect.

The complete [first-stage receipt](benchmarks/e5-ordered-parent-challenge.json.gz) includes every case, parent feature, comparator, exact added/removed edge identity, roster, and source/vector digest; decompress with `gzip -dc` or Python's `gzip.open`.

## Dual-window ablation and independent confirmation (108 scenarios)

The one Greek false addition on the first challenge was accepted by only one of the raw/centered ordered window views. Freeze a more conservative veto **after** observing the first challenge: keep a parent only if *both* window order tails are at most .05 and both coverages at least .10, in addition to the original parent gate. This is correlated E5 evidence, not two independent encoders. Apply the veto to each baseline separately; the recovery ablation filters the already generated local additions without rematching. The [dual driver](../tool/benchmark_e5_parent_dual.py) re-evaluates 12 affected first-challenge cases and uses exact intersection deltas for unchanged cases. Replay, not independent validation: Greek negative parent passes fall from 12 to 0; all 48 positive parents still pass. Greek wrong union predictions fall to 63 (302 removed), and recovery retains 11 new correct edges without the first challenge's wrong addition. Arabic results are unchanged. Strict additive recovery still fails against individual comparators.

Before scoring this stricter rule on additional material, fix a third roster: 45 Ugarit rows in Iliad early/further and Crito tail, excluding all 206 earlier Greek row IDs and normalized duplicates. Permit real comma clause boundaries additionally, retaining the same sure/unknown projection. The original source word alignments are unchanged. Arabic passages comprise al-Biṭrūjī chapters 6 and 10 (26:7 and 24:6 units), and Abū Maʿšar Book IV (9:7 paragraphs); the exact marker-sequence reference method is unchanged. The new confirmation comprises 463 independently encoded, untruncated windows and 108 scenarios (54 per pair), with overlap in works but disjoint passages from both earlier rosters.

| Confirmation method (own skip-path baseline) | Correct | Wrong | Wrong removed | Correct lost | New wrong / unknown |
|---|---:|---:|---:|---:|---:|
| Greek skip-path | 304 | 409 | — | — | — |
| Greek original parent veto | 304 | 166 | 243 | 0 | 0 / 0 |
| Greek dual-window veto | 296 | 162 | 247 | 8 | 0 / 0 |
| Arabic skip-path | 409 | 109 | — | — | — |
| Arabic original parent veto | 409 | 11 | 98 | 0 | 0 / 0 |
| Arabic dual-window veto | 409 | 11 | 98 | 0 | 0 / 0 |

Only two confirmation cases change parent acceptance between the frozen original and dual gates: Crito-tail forward drop-target-middle and reverse drop-source-8. Both have true parent evidence from centered windows (tail .02534, coverage .375), but weaker raw-window order (tail .2875). Dual consensus loses eight correct decisions; it is **not qualified across both languages**, despite its improvement on replay. The already development-frozen original policy accepts 36/36 positive and 0/36 negative parent instances in each confirmation pair, retaining the eight Greek correct decisions.

**Recommendation:** retain the original OR-style order parent gate as an offline, reject-only wrapper of each existing raw, skip-path or parent-local method, rather than unioning their claims or enabling local additions by default. Across both fresh rosters (268 scenarios), the actual current skip-path method retains all 1,900 correct decisions and removes 712/1,028 wrong decisions (69.3%) with no new wrong/unknown or lost correct edge; ten inherited unknown Greek decisions remain. The union retains all 1,962 correct decisions and removes 713 wrong decisions. The original gate qualifies against each individual comparator on the two fresh rosters, not merely the union. Neither the additive recovery nor the dual-window veto meets all strict criteria. Remaining wrong within-parent alignments require separate evaluation. These results do not qualify the recently added independent global semi-Markov or dual-encoder method, which was not evaluated here, and do not establish production safety across languages or domains.

The complete [dual/replay/confirmation receipt](benchmarks/e5-ordered-parent-dual.json.gz) also contains the original frozen gate evaluated on the third roster. Repeat the two affected confirmation cases using exact vector hashes, or produce the whole receipt directly.

## Reproduction

Use the existing pinned reader E5-small Q8_0 and 24-word windows. Neither benchmark text, model nor embeddings are committed. The source preparation verifies byte counts, SHA-256, license and previous rosters. All vector manifests are bound to their exact encoding strings, model digest, query prompt, normalized 384-dimensional vectors and zero truncation.

```sh
python tool/prepare_e5_parent_natural.py "$SOURCES" "$DEV" --fetch
python tool/prepare_e5_parent_challenge.py "$SOURCES" "$FRESH" --fetch
python tool/prepare_e5_parent_challenge.py "$SOURCES" "$CONFIRM" --fetch --confirmation
"$ENCODE" "$DEV/encoding.json" "$E5_SMALL" "$DEV/vectors.jsonl"
"$ENCODE" "$FRESH/encoding.json" "$E5_SMALL" "$FRESH/vectors.jsonl"
"$ENCODE" "$CONFIRM/encoding.json" "$E5_SMALL" "$CONFIRM/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_e5_parent_challenge.py "$DEV" "$FRESH" > challenge-receipt.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_e5_parent_dual.py "$FRESH" challenge-receipt.json "$CONFIRM" > dual-receipt.json
PYTHONPATH=tool python -m unittest tool/test_semantic_parent_evidence.py tool/test_prepare_e5_parent_natural.py tool/test_semantic_parent_gate.py tool/test_skip_path.py tool/test_global.py
```

Measured locally with Dart 3.14.5 and Python 3.12.16, NumPy 2.3.5 and SciPy 1.17.0 (the benchmark requirements currently pin SciPy 1.16.3). No workflow changes or CI model downloads were needed. The reader and its runtime defaults remain unchanged.
