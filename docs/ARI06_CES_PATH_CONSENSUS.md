# ARI-06 — Corrected human CES full-cut alignment and path consensus

Research only. The previous [LaBSE historical recovery](ARI06_LABSE_HISTORICAL_RECOVERY.md) qualified on five new numbered verse editions but reported a failed human CES transfer. The literal receipt and frozen rule are retained; the human benchmark's negative labels require correction. No reader default, model shipment, or production link changes.

## Provenance audit: the old human controls were not absent

The previous runner selected 128-unit windows at `floor((N-128)*k/5)` for `k=1,3`, independently for each language. The original source cuts are short. Window A and B therefore overlap, although the old scorer treated every foreign **record ID** as wrong. The same original target sentence could occur in both records. The development diagnostic found identical independent semantic and lexical scores on the same underlying source/target pair in a positive scenario and in a supposedly foreign-only scenario. This is a label/benchmark-design problem, not a basis for waiving a real wrong-link gate.

| Original development cut | English/French lengths | Overlap, English/French |
|---|---:|---:|
| Jane Eyre | 205 / 229 | 97 / 88 |
| La Faute de l'abbé Mouret | 226 / 258 | 89 / 76 |
| The Last of the Mohicans | 205 / 232 | 97 / 86 |

`audit_overlap` maps each previously wrong addition through the exact original cut offsets into the original human CES group IDs. All **177 of 177 reported wrong additions** are compatible in the original CES groups: 156 in foreign-only and 21 in mixed-shift scenarios. Zero are incompatible on this audit. Four originally clipped unknowns remain unknown; they are not recast as successes. The previous reported baseline errors have not all been re-adjudicated. All the previous overlapping-slice benchmark decisions are preserved, not silently rewritten. The disposition of the old combined policy remains research-only. The independent verse-edition data had disjoint chapter ranges and are unaffected by this specific error.

Two path-consensus searches on the old defective protocol were conducted before the overlap was discovered: 768 path-only policies (minimum-error row 48 correct / 6 labeled wrong / 0 unknown) and 864 lexical/context policies (minimum-error row 4 correct / 1 labeled wrong / 0 unknown). Neither selected a safe positive policy under the old labels. The last error was the same original target sentence under a second overlapping record. These grids are preserved for provenance, not treated as valid independent false-positive evidence.

## Corrected protocol

Use the **complete original annotated cuts**, never partly overlapping slices. All human CES groups, including genuine natural nulls and one-to-many/many-to-one segmentation, are retained. The candidate offset and synthetic shifted windows follow the earlier geometric plan. Source/target candidates in the foreign-only control are drawn from a *different literary work*, not a second alias of the source work. In mixed shifts the expanded roster contains the true candidate work and an independent different work; the explicit far control is not expanded. The withheld target unit is excluded from *every span containing it*, before path inference. The source query panels still include all natural nulls; sampling uses reference null annotations only for coverage, not model scoring.

Development: Jane Eyre, La Faute de l'abbé Mouret, The Last of the Mohicans (the previously exposed three human works). Reserved qualification: Emma, Les Travailleurs de la mer, Les Confessions (not used to select this path policy; already known to earlier, separate project research). Their source files were accessed structurally to inspect lengths, not to choose thresholds from their alignment scores. No model-pretraining independence or completely unseen whole-project translator identity is claimed. Exact source pins identify every tokenized cut and annotation file from [TransRead CES](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels) (annotations/database rights CC BY-SA 4.0, Xu & Yvon, LREC 2016). No underlying text, gold payload, lexical table or vectors redistributed.

All original E5 reciprocal, guard, rescue and previously safe outside-only addition endpoints remain reserved. Score the exact frozen baseline first; no veto, rematching or removal. Each complete new span must use only unoccupied source/target units, all target units outside the original candidate window and inside the eligible expanded roster. Reject all competing endpoint collisions. Count Cartesian compatibility of an added human CES group, not a word-level alignment. Every wrong or unknown addition fails regardless of net benefit; report distinct compatible pairs separately from repeated scenario decisions.

## Independent path method

- Reuse the pinned local quantized E5 and fully projected LaBSE sentence-transformation models, plus independent MiniLM corroboration. Encode actual one- and two-sentence concatenations; no truncation, skip overlength. Raw inputs retain the original batching protocol; joined inputs have separate hashes and vector caches.
- Independently optimize a monotone local dynamic-programming path for LaBSE and E5, with transitions 1:1, 1:2, 2:1, insertion and deletion. Match rewards are cosine minus .56 (LaBSE) or .80 (E5), less .035 for a split; gap cost .035. The prefix-max recurrence is tested against a scalar reference. No match on exact traceback ties if a gap is equally good. Full source and target cuts are available as context; this is not a streaming query-only retrieval claim.
- Only exact common transitions may propose links. Require independently agreed flanking steps, and measure in **both models** the decrease in best global bridge score when the candidate transition is forbidden. Competing paths may still use its endpoints. This counterfactual margin checks segmentation ambiguity, rather than only absolute cosine. Absolute shared path coverage qualifies a document, with a .05 coverage lead over a rival in a mixed roster; no document-name comparison. Reject repeated normalized strings and earlier ALIBI development strings. Candidate span membership, boundary clearance, absolute model floors and lexical support are gated before collision abstention.
- Optional independently learned lexical evidence: train binary word co-occurrences on four other previously examined pinned works (Voyage au centre de la Terre, Alice, Du côté de chez Swann, Vingt mille lieues sous les mers), not the human development or reserved qualification works. Require cross-work support, Dice ≥.25, lift ≥2, reciprocal strict top three. Use one-to-one assignment of independently weighted content words and exact normalized overlaps. The candidate must beat every other same-shape source or available target span; require minimum lexical count/score/margin, length ratio, optionally exact adjacent 1:1 steps with both joined 2:2 contexts corroborated by the independent models. No learned table leaves the process.
- Search the predeclared path grid and lexical grid on the corrected development cuts only, and freeze a primary policy by zero added wrong/unknown or lost correct, positive distinct gain, then maximize distinct pairs and repeated gains with deterministic stricter tie-breaks. Before observing any qualification scores, separately freeze one fixed stronger policy (higher raw LaBSE/E5/MiniLM floors, larger counterfactual margin, tighter flank distance, larger token/boundary minimum). Report both without qualification tuning or post-observation selection. If no eligible policy, stop without scoring reserved works. The previous defective protocol receipts and absolute audit are tied to the new freeze.

## Results

The complete-cut development suite has 3,444 repeated compatible decisions (577 original-pool, 2,266 expanded-pool); baseline 954 correct and 282 wrong. Qualification has 5,292 (900 original-pool, 3,481 expanded-pool); baseline 1,067 correct and 386 wrong. These repeated scenarios include deliberately absent controls; they are not ordinary full-text recall. Existing wrong links remain. The 1,632 corrected-development path/lexical grid includes 1,368 safe positive configurations. The primary selected policy `[.30,.60,.80,.30,.02,8,4,4,true]` uses no learned lexical filter. The stricter separately frozen policy is `[.30,.75,.85,.50,.05,4,8,8,true]`. No qualification result was observed when the conservative receipt was frozen; it achieved 105 correct decisions (38 distinct, five multi-sentence spans) on development.

| Frozen rule | Development added correct (distinct) | Development new wrong | Qualification added correct (distinct) | Qualification new wrong / unknown / lost correct | Outcome |
|---|---:|---:|---:|---:|---|
| Earlier LaBSE historical policy, unchanged comparison | 426 (143) | 5 | 618 (193) | 7 / 0 / 0 | Fail |
| New primary path consensus | 319 (109) | 0 | 428 (136) | 2 / 0 / 0 | Fail |
| Separately pre-frozen conservative path consensus | 105 (38) | 0 | **131 (41)** | **0 / 0 / 0** | Pass for this research suite |

The primary gained 38 multi-sentence spans on development and 46 on qualification but introduced one incorrect Emma pair repeated in two scenarios; it is not safe. The conservative rule improves all three reserved works: Emma +21, Les Travailleurs de la mer +51, Les Confessions +59. Its 131 new decisions consist of 24 projected, 36 one-shift, 39 two-shift mixed, 32 withheld, zero far/foreign-only. Compatible repeated-decision recall rises from 20.16% (1,067/5,292) to 22.64% (1,198/5,292); no baseline decision is altered. **All conservative qualification additions are one-to-one spans**. Thus safe multi-sentence qualification remains unresolved despite the five development multi-sentence gains. Three reserved works is still a small sample, and they are already known to earlier project experiments; this is evidence for a specifically frozen new research policy, not production qualification or word-level precision.

The earlier projected LaBSE comparator is evaluated unchanged on exactly the corrected baseline and complete cuts, not used to select the new policy. Its actual five development and seven qualification errors show why the benchmark correction alone is insufficient to promote it. The conservative replay reproduces the primary qualification report exactly, preserving its failure as well as the independently safe lane. No general reader/default change.

Receipts: [first overlapping grid](benchmarks/ces-path-consensus-first.json), [overlapping lexical grid](benchmarks/ces-path-consensus-overlap-lexical.json), [whole development freeze with absolute audit](benchmarks/ces-path-consensus-whole-development.json), [primary qualification](benchmarks/ces-path-consensus-whole-qualification.json), [separate conservative freeze](benchmarks/ces-path-consensus-conservative-freeze.json), [conservative qualification and primary replay](benchmarks/ces-path-consensus-conservative-qualification.json), [unchanged historical development comparison](benchmarks/ces-path-consensus-historical-development.json), [unchanged historical qualification comparison](benchmarks/ces-path-consensus-historical-qualification.json).

## Reproduction

Use the same pinned models and optional dependencies as [LaBSE historical recovery](ARI06_LABSE_HISTORICAL_RECOVERY.md#reproduction), pinned CES source and four extra training works, and local cache; no model downloads or inference in GitHub CI.

```sh
export OPENBLAS_NUM_THREADS=1
B=docs/benchmarks
G=$B/alibi-leaf-guard-development.json
R=$B/alibi-leaf-rescue-development.json
D=$B/window-expansion-development.json
F=$B/window-expansion-refined-development.json
L=$B/labse-historical-development.json
H=$B/labse-historical-human-transfer.json
P=$B/ces-path-consensus-first.json
X=$B/ces-path-consensus-overlap-lexical.json
W=$B/ces-path-consensus-whole-development.json
python tool/benchmark_ces_path_consensus.py development "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$L" "$H" > /local/overlap-first.json
python tool/benchmark_ces_path_consensus.py refinement "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$L" "$H" --first "$P" > /local/overlap-lexical.json
python tool/benchmark_ces_path_consensus.py whole-development "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$L" "$H" --first "$P" --overlap-lexical "$X" > /local/whole-dev.json
python tool/benchmark_ces_path_consensus.py whole-qualification "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$L" "$H" --first "$P" --overlap-lexical "$X" --frozen "$W" > /local/whole-qualification.json
C=$B/ces-path-consensus-conservative-freeze.json
python tool/benchmark_ces_path_consensus.py whole-qualification "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$L" "$H" --first "$P" --overlap-lexical "$X" --frozen "$W" --conservative "$C" > /local/whole-conservative.json
python tool/benchmark_ces_path_consensus.py whole-development "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$L" "$H" --first "$P" --overlap-lexical "$X" --compare-historical > /local/historical-dev.json
python tool/benchmark_ces_path_consensus.py whole-qualification "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$L" "$H" --first "$P" --overlap-lexical "$X" --frozen "$W" --compare-historical > /local/historical-qual.json
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_ces_path_consensus.py
```

The repository's earlier large grid receipt is compact again (299,488 bytes) with unchanged parsed JSON/key order and unchanged canonical historical digest. A new compile-free unit check prevents a >512 KB formatting regression. CI configuration remains unchanged.
