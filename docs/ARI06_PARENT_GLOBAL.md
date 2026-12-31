# ARI-06 · Parent-conditioned global alignment

This offline study combines the [ordered reciprocal parent veto](ARI06_ORDERED_PARENT_CHALLENGE.md) with the [semi-Markov global and guarded E5-base decoder](ARI06_GLOBAL.md). No reader defaults change. The two encoders are the pinned E5-small Q8_0 (384 dimensions) and E5-base Q8_0 (768 dimensions); both are related models, not independent statistical evidence.

## Methods and comparators

The [benchmark](../tool/benchmark_parent_global.py) generates the same skip-path predictions as the earlier ordered parent experiment. It computes the unmodified small and base global paths, the existing small guarded additions and the existing larger-model hybrid. It also examines four parent gates: the frozen small gate alone, the same order statistic on base alone, either encoder, or both encoders. Apply each as an exact subset of its original predictions, without reranking. All parent keys are opaque and scores never receive reference IDs.

The [new local guard](../tool/semantic_parent_global.py) computes the same global lattice independently in each candidate parent pair and projects its edges back to original coordinates. Cache repeated parent pairs within a roster, never reuse a new claim as an anchor. Candidate parents must pass the selected parent gate.

- **Within-parent veto:** reject an old edge only if both local MAP paths omit it, both edge marginals are low, a common local MAP edge sharing an endpoint has strong posterior under both encoders, and reciprocal evidence and directional unique-winner counts fall below fixed limits. Missing evidence retains the old decision.
- **Local recovery:** propose only an edge present in both local MAP paths, with minimum small/base posterior, exclusion margin, balanced raw similarity, directional unique-winner count, and reciprocal votes. Require at least four stable original common path anchors (posterior at least .8 in both models), a strict bracket around the candidate, no crossing any old same-parent link, and no competing new claims sharing either endpoint. Never rematch rejected edges or fill an entire group by Cartesian expansion.

The 68 development scenarios are the previously scored #338 natural reference roster, not a held-out test. Select the parent gate by most wrong decisions removed subject to no newly wrong/unknown or lost correct edge against each own skip and hybrid comparator. Select the extra veto from 108 combinations plus no veto, requiring exact retention against the original hybrid. Select recovery from 144 combinations, requiring no new wrong/unknown additions and no loss against the original hybrid. Freeze all before scoring qualification. The development result is:

- Parent gate: small only, original OR-style order policy unchanged.
- Within-parent veto: maximum small/base marginal .05, shared alternative minimum marginal .8, maximum reciprocal-vote views 1, maximum direction-specific winner views 3.
- Recovery: both marginals >= .8, both exclusion margins >= 0, minimum balanced similarity .72, minimum unique winning views 1, minimum vote views 0, plus the fixed structural guards above.

The development hybrid adds 17 correct and removes 6 wrong vs skip-path. The parent veto removes another 175 wrong, the new local veto removes ten additional wrong, and local recovery adds 22 correct. Against skip-path, the combined development result adds 39 correct and removes 191 wrong, with no new wrong or unknown edge and no correct losses. This does not constitute qualification.

## Reference material

The first two rosters are the 160-case ordered challenge and 108-case independent confirmation from the prior E5-small study. Their parameters and texts were already examined in that study, but not evaluated with these larger-model global guards. They are transfer/replay tests, not fully untouched data for parent validation.

The third **residual qualification roster**, fixed before scoring the development policies, uses every remaining nonduplicate eligible Ugarit row (21 rows, excluding 251 previously used row IDs and two exact normalized duplicates). Three passage-disjoint parents: Iliad residual (10:14 natural units), Crito residual A (15:16), and Crito residual B (20:28). Existing punctuation plus commas defines clauses; human sure word-alignment projection supplies positives, possible-only and unmarked same-row edges remain unknown. The short passages intentionally test statistical power, and the long Crito row contains many uncertain pairs.

Arabic–Latin uses three new passage groups: al-Biṭrūjī *On Astronomy* chapters 4 and 12 (12:3 and 25:8 units), Abū Maʿšar *Great Introduction* Book VI (Arabic paragraphs 543–554, Latin John of Seville 667–679, 12:13 units). Exact unique shared editorial-section sequence defines the structural reference. The source editions and works overlap earlier research, but the passage rosters do not. This is scholarly structural reference, not independent bilingual sentence annotation. There are 108 scenarios, both directions, mixed pools, individual and all-absent decoys, omissions and swaps. Counts are scenario decisions, not independent samples. Source text and vectors stay local.

## Same-runtime residual qualification and scope failure

The reader Dart encoder produced 342 unique vectors for **each** model, all untruncated. The original hybrid transfers well to this new roster: 501 → 602 correct links, 319 → 291 wrong, no newly wrong/unknown or lost correct decisions against skip-path. But the development-selected small-only parent veto is **not qualified**: on this short-parent roster it loses 22 correct hybrid links (21 Greek and 1 Arabic). The local recovery adds 16 correct decisions beyond the gated hybrid and the extra veto removes 10 wrong, but neither cancels that exact loss. The predeclared either-encoder parent veto retains all hybrid correct links here, unlike the small-only veto. It removes 207 wrong decisions.

| 108 residual scenarios | Greek correct / wrong | Arabic correct / wrong | New wrong / unknown vs skip | Lost correct vs skip |
|---|---:|---:|---:|---:|
| Skip-path | 213 / 224 | 288 / 95 | 0 / 0 | 0 |
| Existing hybrid | 245 / 206 | 357 / 85 | 0 / 0 | 0 |
| Latest overlap guard | 241 / 106 | 360 / 35 | 0 / 0 | 4 |
| Small parent gate on hybrid | 224 / 40 | 356 / 28 | 0 / 0 | 22 |
| Frozen combined veto/recovery | 228 / 31 | 368 / 27 | 0 / 0 | 22 |
| Either encoder gate on hybrid | 245 / 55 | 357 / 29 | 0 / 0 | 0 |

All new guard policies were fitted before this residual score; failure is not repaired by swapping in another threshold and calling the same data independent. The already-existing [overlap guard](ARI06_OVERLAP.md), fetched during this study, preserves no new false-positive decisions in these residual cases but deletes four correct Greek links. It is not a universally safe replacement for hybrid.

### Displaced partial-excerpt stress

A separate 24-scenario crop suite uses opposing two-thirds prefixes/suffixes of the residual parents in both directions. Gold/unknown edges are projected to retained natural units. These are perturbations of the same reference material, not another independent corpus. The unmodified hybrid leaves all 52 correct, 50 wrong and two unknown skip-path decisions unchanged. The small-only parent veto loses 28 correct; the either-encoder veto loses 12 Greek correct. The latest overlap guard loses eight correct (six Arabic, two Greek). The problem is insufficient coverage/order evidence in a partial excerpt, not necessarily an unrelated document.

**Post-observation scope-aware safeguard:** the caller must explicitly verify that each candidate passage group is complete and ordered. Only then is parent rejection allowed; otherwise preserve the incoming predictions, including for partial, shifted, deleted or reordered passages. The default `scope_reject` is a no-op, not an automatic scope classifier. This scope metadata comes from scenario construction, not gold identities; the benchmark does not infer real-world completeness from labels or embeddings. A complete passage group need not be an entire work. Within that gate, use either small or base evidence to *retain* a parent, not to add edges. The [scope audit](../tool/benchmark_parent_scope.py) composes exact existing case deltas: complete and ordered scenarios use each original reject-only output, all other scenarios use the original comparator itself. No rescoring, threshold fit or rematching.

On the same residual roster this post-observation ablation keeps all 602 hybrid correct links and removes 207 wrong. Compared with skip-path it adds 101 correct and removes 235 wrong (319 → 84, 73.7% reduction); it introduces no wrong/unknown and loses no correct link. Directly wrapping skip removes 207 wrong while retaining all 501 correct. All 24 displaced partial cases are exact abstentions. These are useful retrospective safety results and motivate a conservative offline option, not independent evidence that this scope-aware policy is safe everywhere.

## Cross-runtime transfer

For the older rosters the pinned native CrispEmbed checkout 49f6ad9b020ece0f0707a998a0eb12a7a0c3dd2e and ggml 1954f130d2ba20a40cd026b321edb61603b67906 encode the same base GGUF and window strings. The portable CPU build uses two threads. The [checked native adapter wrapper](../tool/encode_parent_global_base.py) validates model revision/digest, source revisions, exact window order, dimensions and finite unit norms, and checks both token counts emitted for each input (strictly below 256); it retains only a token-count digest and maximum, not the token IDs. Native base: 628 windows, maximum 89 tokens, and 463 windows, maximum 76. On 64 development windows, native vs Dart E5-base cosine averaged .99871 (minimum .98808). The two runtimes are therefore not identical; the small vectors remain the original Dart vectors. The new residual and partial qualification above use Dart for both models.

| Previously seen reference roster | Skip correct / wrong | Hybrid correct / wrong | Frozen combined correct / wrong | New wrong / unknown / lost vs skip |
|---|---:|---:|---:|---:|
| 160-case ordered challenge | 1,187 / 510 | 1,245 / 501 | 1,315 / 120 | 0 / 0 / 0 |
| 108-case confirmation | 713 / 518 | 757 / 518 | 790 / 150 | 0 / 0 / 0 |

The development-frozen combined guard gains 205 correct and removes 758 wrong vs skip on those two transfer rosters, but fails retention on the independently fixed residual roster. The latest overlap filter also shows correct losses (24 on the first, eleven on the second, four on the residual and eight on partial crops). Do not use global or overlap paths as unrestricted replacements.

The post-observation scope-aware either-encoder reject-only wrapper of the **hybrid** is retrospectively safe on all these runs. With both previously seen rosters scored once using native base, plus fresh residual/partial Dart, the 400 scenarios contain 2,453 skip-path correct decisions and 1,397 wrong decisions. The scope-aware hybrid retains those correct decisions, adds 203 correct (2,656 total) and removes 956 wrong (441 residual wrong, 68.4% reduction), with zero new wrong or unknown and zero correct losses. Directly wrapping skip removes 919 wrong without correct loss. Thirty-two inherited unknown decisions remain. The count aggregates distinct scenario sets, not unique reference links, and does not add the repeated-runtime results.

### All-Dart repeat and exact runtime comparison

Repeat the two older rosters with the same Dart base encoder used for development and residual. The Dart holdout frozen combined guard adds 125 correct and removes 390 wrong; Dart confirmation adds 72 correct and removes 377 wrong, with no new wrong/unknown or correct loss on either. Compare each native and Dart prediction against the identical skip baseline; the [runtime receipt](benchmarks/parent-global-runtime.json) counts exact symmetric differences in added/removed edge identities rather than inferring parity from aggregate accuracy.

| Roster | Base window cosine mean / minimum | Hybrid differing decisions | Frozen combined differing decisions |
|---|---:|---:|---:|
| Ordered challenge, 628 windows | .9995898 / .9909252 | 2 | 3 |
| Confirmation, 463 windows | .9993170 / .9678044 | 3 | 14 |

**Primary all-Dart scope-aware hybrid result** (400 scenarios, no runtime repeats counted): 2,453 → 2,651 correct decisions (+198); 1,397 → 441 wrong (−956, 68.4%); 32 unknown decisions unchanged; zero newly wrong, newly unknown or lost correct edges. Split/merge correct decisions rise from 1,306 to 1,414 of 3,309 references. The scope veto is eligible for 216 full ordered scenarios and abstains on the other 184. Direct scope-aware skip still retains 2,453 correct and removes 919 wrong. The native repeat has five additional correct decisions and identical wrong counts. The scope-aware policy is a post-observation ablation, so these results justify further independent qualification, not promotion.

The complete [global receipt](benchmarks/parent-global.json.gz) includes development, the two distinct earlier rosters under each runtime, and the residual and partial test; the [scope receipt](benchmarks/parent-global-scope.json.gz) contains exact projected deltas. Use the runtime repeats as paired comparisons, never aggregate them with the same scenarios a second time.

The newly landed [consensus recovery / five-translator transfer study](ARI06_CONSENSUS.md) is synchronized with main but was not used for this frozen fit or scored here. Keep this study's claims limited to the hybrid and overlap alternatives it directly evaluated.

## Reproduction

Use the exact pinned models and reader Dart encoder described in [the previous challenge](ARI06_ORDERED_PARENT_CHALLENGE.md). Recreate the development and two prior rosters as documented there, then:

~~~sh
python tool/prepare_e5_parent_challenge.py "$SOURCES" "$RESIDUAL" --fetch --residual
"$ENCODE" "$RESIDUAL/encoding.json" "$E5_SMALL" "$RESIDUAL/vectors.jsonl"
for d in "$DEV" "$FRESH" "$CONFIRM" "$RESIDUAL"; do
  mkdir -p "$d/base"
  "$ENCODE" "$d/encoding.json" "$E5_BASE" "$d/base/vectors.jsonl" --base
done
OPENBLAS_NUM_THREADS=1 python tool/benchmark_parent_global.py "$DEV" "$FRESH" "$CONFIRM" "$RESIDUAL" > parent-global.json
PYTHONPATH=tool OPENBLAS_NUM_THREADS=1 python -m unittest tool/test_semantic_parent_global.py tool/test_global.py tool/test_semantic_parent_evidence.py tool/test_prepare_e5_parent_natural.py tool/test_semantic_parent_gate.py tool/test_skip_path.py tool/test_overlap.py tool/test_consensus.py
~~~

For staged runs, the driver supports a development-only invocation and an exact-audit-bound development receipt for further qualification. The development receipt was generated before the overlap commit, so the latest overlap ablation is present only in qualification case rows in the measured receipt; running from final code also calculates its development diagnostics without changing the frozen selection. The frozen policy is checked before any qualification inputs are opened. The full compressed receipt retains individual comparator edge deltas, all parent evidence and source/model/vector hashes. No CI model downloads or runtime change are required.

For the native repeat, use the [pinned native build instructions](ARI06_GLOBAL_ENCODERS.md) and the existing C++ adapter executable. Native caches take precedence over Dart when a checked `base.bin` exists beside the manifest; store Dart-only comparisons in a separate directory or remove the native cache from that comparison directory.

~~~sh
python tool/encode_parent_global_base.py ./encoderce "$E5_BASE" "$CE" "$FRESH" "$CONFIRM"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_parent_global.py "$DEV" > development.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_parent_global.py "$DEV" "$FRESH" "$CONFIRM" "$RESIDUAL" --development-receipt development.json > transfer.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_parent_global.py "$DEV" "$RESIDUAL" --partial --development-receipt transfer.json > complete.json
python tool/benchmark_parent_scope.py complete.json > scope.json
~~~

Local environment: Dart 3.14.5, Python 3.12.16, NumPy 2.3.5, SciPy 1.17.0; the benchmark requirements pin SciPy 1.16.3. GCC 14.2.0 and CMake 4.5.2 compiled the pinned native CPU adapter. Neither CI jobs nor model assets are added to the repository.

The final focused local run passes 50 tests, including the additional scope, exact edge-parity, overlap and consensus checks. No change is made to the reader.

## Follow-up

[Scope-aware additive consensus qualification](ARI06_SCOPE_CONSENSUS.md)
combines the newly landed consensus recovery with the scope veto while
retaining the hybrid's correct edges; the original benchmark above remains
unchanged.
