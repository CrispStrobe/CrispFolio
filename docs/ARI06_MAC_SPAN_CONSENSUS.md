# ARI-06 — translator-disjoint MAC exact-group recovery

Research-only. This is the first evaluation of these policies on a different human literary alignment corpus and on translator teams disjoint from new-policy development. It is not word alignment, a release qualification, or a claim that pretrained encoders have never seen these books.

## Independent annotation and split

[MAC](https://github.com/bfsujason/mac/tree/64858bb9b679e0954326a959931b30860599c6a0) supplies Chinese–English literary alignments independently created by two annotators and reconciled in InterText. Use the final reconciled XML, not automatic sentence alignment or a translation model as truth. The repository has GPL-3.0 licensing; the underlying books and translations are separately copyrighted, and their redistribution rights have not been independently established. Use the source only in local research; publish only source hashes, citation metadata, aggregate counts and evaluation code. No text, gold rows, lexical vocabulary, vectors or corpus files in this repository or store assets.

The split is by complete work and translator team (the six original MAC development samples, not the corpus's own chapter-based development/test division):

| Role | MAC ID | Work | Translator(s) |
|---|---|---|---|
| Development | 001 | The Golden Age | Hongling Zhang; Jason Sommer |
| Development | 002 | The Deer and The Cauldron | John Minford |
| Development | 003 | The Story of the Stone | David Hawkes |
| Reserved qualification | 004 | Red Sorghum | Howard Goldblatt |
| Reserved qualification | 005 | The Song of Everlasting Sorrow | Michael Berry; Susan Chan Egan |
| Reserved qualification | 006 | The Three-Body Problem | Ken Liu |

Six source/target/annotation triples are individually pinned by their Git blob IDs and actual read SHA-256. Use XML sentence IDs exactly (including paragraph prefixes), validate annotation document names and manual status, and preserve explicit nulls, inversion and non-contiguous links. Require complete, disjoint reference coverage. Do not silently flatten non-contiguous reference groups. Qualification contains 578 reference groups, including 203 multi-sentence and six null groups; development contains 751 groups, including 296 multi-sentence and seven null groups. The exact reference groups, not model predictions, determine completeness. Only the entire matching reference group counts as a successful proposed span. A compatible but incomplete group fails this stricter gate.

## Protocol and methods

- Replay the existing E5 guard, rescue, outside-only refinement and conservative path consensus rule, reserving **every** accepted endpoint irrespective of its label. No veto, exchange or rematching. The earlier whitespace-token conservative rule abstains on these MAC samples, showing a cross-script coverage limitation.
- Keep the established complete-cut displacement scenarios: projected, one-window shift, two-window mix with another work, withheld target unit, far control, different-work absent control. A withheld member is masked from every containing span before inference; no same-work alias or partially overlapping decoy. All additions must stay outside the original candidate window and in the eligible expanded pool. Synthetic displacement is not natural full-text recall; genuine natural omissions and split/merge labels come from MAC.
- Extend the independent LaBSE/E5 monotone shared path (1:1, 1:2, 2:1, gaps) with per-member normalized character lengths, same-shape full-document reciprocal competition in both models, and exact counterfactual path margins. MiniLM separately corroborates. For multi-sentence proposals, both members must have independently adequate 1:1 component scores in all three encoders and the joined score must improve on the best constituent in both LaBSE and E5. This avoids accepting an unrelated adjacent sentence just because the other sentence matches well.
- Use separate predeclared grids for split/merge and script-neutral exact 1:1. Select on MAC 001–003 only: positive distinct exact groups, no new wrong/unknown, no incomplete group, then maximize distinct groups and repeated correct decisions with deterministic tie breaking. Preserve separate fixed stricter fallbacks, defined before qualification. The full grid is reproducible with a deterministic hash and selected row (not an oversized raw score dump).
- Joint verification replays both frozen developments against the same candidate decisions and baseline, checks actual source and target endpoint sets for disjointness for every scenario, and combines counts only if both lanes have no collision. The two lanes use disjoint shapes; their counts are not added blindly. No post-qualification threshold changes.

## Measured results

All scores are from actual local, pinned quantized E5, projected LaBSE and MiniLM ONNX inference. See the prior [LaBSE model pins](ARI06_LABSE_HISTORICAL_RECOVERY.md#reproduction).

| Frozen lane | MAC development added correct | MAC reserved qualification added correct | New wrong / unknown / incomplete / lost on qualification | Distinct exact groups (qualification) |
|---|---:|---:|---:|---:|
| Split/merge | 30 | 52 | 0 / 0 / 0 / 0 | 7 |
| Character-aware 1:1 | 82 | 90 | 0 / 0 / 0 / 0 | 26 |
| Joint (verified actual endpoint sets) | — | **142** | **0 / 0 / 0 / 0** | **33** |
| Predeclared strict fallback union | — | 10 | 0 / 0 / 0 / 0 | 2 |

Development split grid 13,824 policies, 4,608 safe positive; 1:1 grid 1,152, 768 safe positive. All selected development gains came from MAC 001 (limited diversity). The reserved split rule recovers eight links in 005 and 44 in 006, not 004; the 1:1 rule recovers 21, 20, and 49 in the three reserved works respectively. The joint result improves all three (21 / 28 / 93). No far or foreign-only additions. There are 116 repeated exact group decisions including 26 split/merge decisions, 33 distinct groups (7 multi-sentence); 40 distinct compatible sentence pairs. Baseline 287 correct / 135 wrong across 3,732 repeated gold decisions, with repeated recall 7.69% → 11.50% (+49.5% relative). Existing errors are unchanged, not counted as new success. This is a conservative addition-only test, not a claim of overall high recall.

Frozen transfer back to the earlier, already exposed English–French CES works **fails** the exact group gate: combined +244 compatible, two new wrong, 14 incomplete groups. Preserve both lane receipts; do not generalize the MAC-selected rule across languages. The separately predeclared strict fallbacks have zero wrong/unknown/incomplete/lost and recover +15 on the known CES development replay (+6 split, +9 singles) and +17 joint on previously reserved CES works (+8 split, +9 singles). These are not new translators globally; the fixed fallback's MAC development split lane had zero gains and is not represented as a development-selected policy. The original CES conservative baseline replay remains exactly +131/0.

## Further frozen chapters

After the first qualification, test the same untouched freezes on the first corpus-test chapter (metadata order) of each reserved translator team: 013 (Red Sorghum, chapter 001), 017 (The Song of Everlasting Sorrow, chapter 001), 021 (The Three-Body Problem, chapter 001). This is a new passage confirmation, not three additional unseen translators. It contains 497 reference groups, including 196 multi-sentence and three null groups. All candidate and reference bytes were pinned before inference.

| Frozen lane | Added compatible | New wrong / unknown / incomplete / lost | Exact distinct groups | Disposition |
|---|---:|---:|---:|---|
| Split/merge | 28 | 0 / 0 / 2 / 0 | 5 | Fail exact-group gate |
| Character-aware 1:1 | 60 | 0 / 0 / 0 / 0 | 20 | Pass on these further passages |
| Joint | 88 | 0 / 0 / 2 / 0 | 25 | Fail exact-group gate |
| Strict fallback joint | 0 | 0 / 0 / 0 / 0 | 0 | Abstain |

The split policy is **not** qualified over both tests: two compatible but incomplete reference group decisions on test-021 fail the stronger gate, even though no incompatible pair was added. Do not ignore these partial recoveries. The character-aware 1:1 lane alone passes both MAC reserved evaluations (+90 and +60, **150 correct / zero new wrong, unknown, incomplete or lost**, 46 distinct exact groups across six chapters, all three translator teams improve in both samples). Across 6,978 repeated gold decisions, baseline correct 544 → 694 (7.80% → 9.95%, +27.6% relative), with baseline wrong 248 unchanged. The wider split/merge problem remains open; no production or cross-language promotion. The stricter CES fallback's improvement is additional diagnostic evidence, not a new held-out translator test.

## Reproduction

Use the prior pinned models and local cache; retrieve the MAC revision into a private local checkout and the existing pinned CES and ALIBI corpora. The CLI has no network operations and outputs metadata only. For the six MAC dev paths, use final reconciled `dev/intertext` files. For the fixed test chapters, use the three pinned `test/intertext` triples. Run the exact development and qualification commands in this order; the further stage never modifies the frozen decisions.

```sh
export OPENBLAS_NUM_THREADS=1
B=docs/benchmarks
args=("$MAC" "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" \
      "$B/alibi-leaf-guard-development.json" "$B/alibi-leaf-rescue-development.json" \
      "$B/window-expansion-refined-development.json" "$B/ces-path-consensus-conservative-freeze.json")
python tool/benchmark_mac_span_consensus.py development "${args[@]}" > /local/mac-span-dev.json
python tool/benchmark_mac_span_consensus.py development "${args[@]}" --single > /local/mac-single-dev.json
SD=$B/mac-span-development.json
OD=$B/mac-single-development.json
python tool/benchmark_mac_span_consensus.py qualification "${args[@]}" --frozen "$SD" > /local/mac-span-qual.json
python tool/benchmark_mac_span_consensus.py qualification "${args[@]}" --single --frozen "$OD" > /local/mac-single-qual.json
python tool/benchmark_mac_span_consensus.py qualification "${args[@]}" --frozen "$SD" --joint-single-frozen "$OD" > /local/mac-joint-qual.json
python tool/benchmark_mac_span_consensus.py ces-dev-replay "${args[@]}" --frozen "$SD" > /local/mac-span-ces-dev.json
python tool/benchmark_mac_span_consensus.py ces-dev-replay "${args[@]}" --single --frozen "$OD" > /local/mac-single-ces-dev.json
python tool/benchmark_mac_span_consensus.py ces-qualification "${args[@]}" --frozen "$SD" > /local/mac-span-ces-qual.json
python tool/benchmark_mac_span_consensus.py ces-qualification "${args[@]}" --single --frozen "$OD" > /local/mac-single-ces-qual.json
python tool/benchmark_mac_span_consensus.py ces-qualification "${args[@]}" --frozen "$SD" --joint-single-frozen "$OD" > /local/mac-joint-ces-qual.json
python tool/benchmark_mac_span_consensus.py further-qualification "${args[@]}" --frozen "$SD" --joint-single-frozen "$OD" > /local/mac-joint-further.json
python tool/benchmark_mac_span_consensus.py further-qualification "${args[@]}" --single --frozen "$OD" > /local/mac-single-further.json
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_mac_span_consensus.py
```

Receipts: [split development](benchmarks/mac-span-development.json), [1:1 development](benchmarks/mac-single-development.json), [split qualification](benchmarks/mac-span-qualification.json), [1:1 qualification](benchmarks/mac-single-qualification.json), [joint qualification](benchmarks/mac-joint-qualification.json), [CES split development replay](benchmarks/mac-span-ces-development-replay.json), [CES 1:1 development replay](benchmarks/mac-single-ces-development-replay.json), [CES split qualification replay](benchmarks/mac-span-ces-qualification-replay.json), [CES 1:1 qualification replay](benchmarks/mac-single-ces-qualification-replay.json), [CES joint qualification replay](benchmarks/mac-joint-ces-qualification-replay.json), [further frozen joint chapters](benchmarks/mac-joint-further-qualification.json), [further frozen 1:1 chapters](benchmarks/mac-single-further-qualification.json).

No reader defaults, model downloads, inference, workflow, corpus publication or app behavior changes.
