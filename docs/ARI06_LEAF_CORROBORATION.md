# ARI-06 — Two-encoder natural constituent corroboration and transfer

Research only. The previous [ALIBI natural-leaf experiment](ARI06_ALIBI_SEMANTIC.md)
failed exact safety (663 new correct scenario decisions, six wrong). The
new work preserves the raw E5 baseline and **vetoes proposals**, not
existing links. The original qualification is deliberately a replay, not
new blind evidence. Keep reader defaults unchanged.

## Independent evidence and development freeze

The latest [ordered reciprocal parent challenge](ARI06_ORDERED_PARENT_CHALLENGE.md)
introduced a useful reject-only ordering statistic on historical parents. Adapt
its fixed coverage ≥.10 and conditional order-tail ≤.05 to raw/context
phrase matrices within each candidate parent, rather than recalibrating
against ALIBI qualification labels. This is a conditional LIS order statistic,
not a probability that a text is parallel. The two E5 views share one model.

Add a separately trained [multilingual MiniLM sentence-transformer](https://huggingface.co/sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2/tree/e8f8c211226b894fcb81acc59f3b34ba3efd5f42),
revision `e8f8c211226b894fcb81acc59f3b34ba3efd5f42`, official CPU AVX2
quantized ONNX `model_quint8_avx2.onnx` (118,453,870 bytes), SHA-256
`98a01d88b7de996cdea58c32ca71208c09968d143798814b2ea09d3439dc334f`;
tokenizer SHA-256 `2c3387be76557bd40970cec13153b3bbf80407865484b209e655e5e4729076b8`.
The model config requires maximum 128 tokens and attention-mask mean pooling,
384 dimensions, no prompt or forced lowercase. Overlength units receive no
MiniLM evidence and cannot be additions. The prior pinned quantized E5 ONNX
still uses `passage: ` and its 512-token limit, no truncation. These are
separately trained encoders, not statistically independent votes or
reader-GGUF parity. NumPy 2.6.0, ONNX Runtime 1.23.2, tokenizers 0.22.1;
no paid inference or CI dependency changes.

Exact original E5 natural-leaf proposals are replayed from the previous
frozen rule `(3,.10,.84,.01,.015)` and both old receipts are verified by
all case/changed-edge IDs and totals, not just aggregates. The additional
veto requires candidate parent order support (E5, either encoder, or both),
MiniLM raw cosine floor and a bounded deficit from both full-roster
MiniLM raw maxima. An independent model-free ablation additionally requires
lexical evidence: 42 unique reciprocal token associations from sure links
observed in **both** Perrault development works, minimum two occurrences
and at least .5 conditional frequency in each direction, or normalized
identical content token of ≥4 characters/numeric. No learned table published.
No candidate reranking or replacement after a veto. Exact-duplicate veto
and original baseline occupancy remain intact.

Choose one neural and one neural+lexical policy from 96 predeclared
combinations on Perrault only, including new deterministic adjacent swaps
and middle-band removal in earlier intact chunks. Require additional gain,
zero wrong/unknown/lost previous correct edges over the raw E5 baseline.
Select most distinct gains, then scenario gains, then stricter parent/floor/
deficit order. The selected neural gate is `(E5 order, MiniLM ≥.25,
max deficit .10, no lexical requirement)`. The lexical variant uses .70
floor and the same .10 deficit with mandatory lexical corroboration.
The seed E5 proposals include one new wrong on the new development stress;
both selected guards remove it. Development original +233 neural and +56
lexical; stresses +79 and +14 respectively, all zero new wrong.

## Previously examined ALIBI witnesses: safe replay, not blind qualification

| Replay | Seed E5 added correct / wrong | Neural retained correct / wrong | Lexical retained correct / wrong |
|---|---:|---:|---:|
| Original qualification | 663 / 6 | 228 / 0 | 9 / 0 |
| New order/omission stresses | 223 / 6 | 68 / 0 | 6 / 0 |

The stronger neural guard removes all six previous errors (and six in the
new stresses) but also foregoes 435 originally correct additions in the
original qualification. That is a substantial precision/recall tradeoff,
not a claim that no correct proposal was rejected. Relative to the immutable
raw baseline it adds 228 scenario decisions (56 distinct, 34 with multi-token
source in one direction), preserves all prior correct links and introduces
no wrong or unknown edges. The existing 4,207 baseline wrong decisions remain.
Lexical support selected on earlier French/English works does **not**
transfer as a broad phrase-recovery method: only nine gains survive on the
same replay, with no error. Do not select among these variants on replay and
claim new qualification.

### Independent MiniLM-first rescue

A separate proposal route starts from MiniLM-adjusted reciprocal local-bracket
winners, the original raw E5 anchors and the same parent order evidence.
The already neural-guarded links and raw baseline links are immutable; no
admitted extra edge is used as an anchor. Require independent high E5
combined raw/context score and near-global winner support too; abstain on
endpoint collisions. Choose from 216 development policies, still requiring
zero new wrong or lost prior correct. Selected max gap 3, MiniLM floor .70,
MiniLM global deficit .02, E5 floor .84, E5 global deficit .025, both parent
order views, fixed geometry discrepancy .10 and MiniLM adjusted margin .015.
The second route adds +6 development original and +2 stress decisions.

| Qualification replay | Neural additions | Extra rescue | Combined additions | New wrong / unknown / lost |
|---|---:|---:|---:|---:|
| Original | 228 | 16 | 244 | 0 / 0 / 0 |
| New stresses | 68 | 6 | 74 | 0 / 0 / 0 |

Original recall 14,822→15,066/46,914 compatible scenario decisions;
60 distinct additional annotated leaf pairs in the original replay (56+4,
no overlap). Stress recall 9,991→10,065/28,916 and 42 distinct additions
within stress (not independently disjoint from original). Existing 4,207
and 590 baseline wrong respectively are not corrected. The natural-leaf
protocol still has annotation-supplied outer and leaf boundaries and artificial
candidate omissions, so it is not end-to-end boundary discovery.

## Independent transfer protocols

Before inspecting any new source results, freeze both Perrault-selected
policies. Two new research datasets extend beyond ALIBI's French/English
authors and witnesses. Neither new dataset is used for policy fitting.
The length-bucketed CPU runs sort by encoded length, batch similar lengths
with an approximate 2,048-token budget and scatter back to the exact input
order. The model, text, prefix and attention-mask pooling stay fixed, with
no token truncation. Because the quantized computation can differ by batch,
record this as a separate inference batching protocol. Earlier full-context
attempts were interrupted **before any scores** for CPU cost; the final
panel-sampling protocols below were fixed without inspecting outcomes.

- **Human CES Candide EN–Greek and EN–Spanish:** Xu & Yvon's [TransRead source](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels),
  annotation/database CC BY-SA 4.0, initial alignments acknowledged to André
  Farkas. Full files SHA-1 Git-blob checked, complete disjoint coverage of
  every tokenized sentence ID. The English witness is reused from EN–FR;
  Greek and Spanish are separate new translation witnesses to this method,
  not identified named translators or new authors. Use every twelfth fixed
  24-group panel plus **every genuine one-sided null-containing panel**.
  This diagnostic is deliberately omission-focused, not representative.
  Curation-supplied outer panel boundaries, no alignment labels in model
  inputs. Multi-unit groups yield compatible Cartesian edges, not sure
  individual equivalences. Intact, two disjoint same-work absent controls,
  mixed parents and middle target withheld; original IDs preserved.
- **Parallelium medieval prose:** [pinned repository](https://github.com/ProMeText/parallelium-multilingual-alignment-dataset/tree/9b0d32347d24d3157c939de6fbad7707145d4f88),
  alignment metadata **CC BY-NC-SA 4.0**, local noncommercial research only;
  do not integrate into the reader, redistribute source/annotation payloads,
  or rely on it for commercial model/threshold qualification. The repository
  describes semi-automatic alignment with manual correction of narrative
  segments; the JSON mode is `edited_for_manual_alignment`, so treat these
  as provisional narrative references rather than final independently
  verified word/phrase gold. Five new works: Catilina Latin/Spanish, De
  Regimine Principum Latin/Spanish, Magdalena Latin/Spanish, Mélusine
  French/English and Sydrac French/English. Independent edition witnesses,
  not assured named translator attribution. First/last and every eighth
  24-row block; extracted sides sorted independently within each supplied
  parent. Missing version field is unknown, not a natural omission.
  Same-language cross-work/neighbor absent and mixed candidate panels plus
  withheld members. Only the neural veto transfers (no Perrault lexical
  dictionary for Latin/Spanish). Publish aggregate counts and exact
  changed-edge digest, no source text or group annotations.

### Frozen transfer results

Human CES: 408 selected groups across 17 fixed conditional panels (144 Greek,
264 Spanish), 121 multi-unit positive groups and **all 17 genuine one-sided
null groups** from the two complete pinned gold files. 980 selected edition
units total; the shared English witness is deduplicated when encoding.
E5 encodes 1,856 distinct strings, maximum 477 tokens; MiniLM encodes 924
unique strings, ten exceed its 128-token contract and abstain rather than
truncate. No new unknown edge; no source null unit acquires a new edge.

| CES qualification witness | Compatible gold (repeated scenarios) | Baseline correct | Guard + rescue | Baseline wrong | New wrong / unknown / lost |
|---|---:|---:|---:|---:|---:|
| Candide English–Greek | 1,320 | 636 | +39 | 42 | 0 / 0 / 0 |
| Candide English–Spanish | 2,185 | 1,148 | +80 | 94 | 0 / 0 / 0 |
| Total | 3,505 | 1,784 | **+119** | 136 | **0 / 0 / 0** |

28 distinct compatible additions, all from the frozen neural guard; the
independent MiniLM-first rescue abstains in this sample. Four existing
natural-null false decisions remain. The original seed offers 131 compatible
and zero wrong here, so the guard foregoes 12 safe scenario decisions in
exchange for the previously demonstrated replay protection; no claim that
it outperforms the seed everywhere. Recall 50.90%→54.29% on this conditional,
omission-focused independent human reference. No new threshold fitting.

Medieval provisional references: 317 paired narrative groups in 16 sampled
blocks. The full datasets include missing version fields and two blocks
with no counterpart under the chosen versions; do not score these as known
natural nulls. E5 encodes 1,340 distinct strings (max 327 tokens) and MiniLM
670 unique strings (max 103), no truncation/overlength. The neural gate
alone is frozen; the rescue route is not evaluated here.

| Medieval witness | Gold | Baseline correct | New correct | Baseline wrong / unknown | New wrong / unknown / lost |
|---|---:|---:|---:|---:|---:|
| Catilina | 248 | 116 | 17 | 4 / 0 | 0 / 0 / 0 |
| De Regimine | 1,136 | 592 | 55 | 7 / 0 | 0 / 0 / 0 |
| Magdalena | 189 | 69 | 10 | 3 / 0 | 0 / 0 / 0 |
| Mélusine | 182 | 98 | 22 | 1 / 0 | 0 / 0 / 0 |
| Sydrac | 117 | 62 | 0 | 14 / 5 | 0 / 0 / 0 |
| Total | 1,872 | 937 | **104** | 29 / 5 | **0 / 0 / 0** |

22 distinct compatible additions, 0 new unreviewable links; existing 29
wrong and five unknown retained. Four works gain, the fifth abstains. The
seed offers 347 compatible and no new wrong/unknown, so the guard again
trades some observed seed recall for conservative corroboration. Recall
50.05%→55.61% on these provisional conditional narrative references. This
is not independent human-verified medieval word gold or a licence for
commercial use. No raw NC texts, labels or changed edge IDs are published.

## Receipts and reproduction

- [Guard development](benchmarks/alibi-leaf-guard-development.json), [guard replay](benchmarks/alibi-leaf-guard-replay.json).
- [Rescue development](benchmarks/alibi-leaf-rescue-development.json), [rescue replay](benchmarks/alibi-leaf-rescue-replay.json).
- [Fresh CES transfer](benchmarks/ces-candide-cross-language-corroboration.json), [provisional medieval transfer](benchmarks/medieval-narrative-corroboration.json).

Guard/replay receipts preserve exact previous receipt SHA-256, full development
policy grid, model and source fingerprints, exact changes, and per-stage
unknown/wrong/lost-edge gate. The fresh CES receipt binds both frozen
policy receipts and records exact accepted changes by stable original
unit index. The medieval receipt binds the guard freeze, exact source/model
pins and changed-decision SHA-256 only. No raw text, annotation payload,
learned table or vectors committed. Optional local vector caches are keyed
by exact text sequence digest, model pins and batching protocol, verified
on reuse. No paid compute or workflow edits. Use the existing optional
ONNX environment from the prior ALIBI experiment, and the two exact model
checkouts above. The regular CI tests import neither ONNX nor tokenizers.

```sh
export OPENBLAS_NUM_THREADS=1
python tool/benchmark_alibi_leaf_corroboration.py development "$ALIBI" "$E5" "$MINILM" "$CACHE" --original docs/benchmarks/alibi-natural-leaves-development.json > /local/guard-dev.json
python tool/benchmark_alibi_leaf_corroboration.py replay "$ALIBI" "$E5" "$MINILM" "$CACHE" --frozen /local/guard-dev.json --original docs/benchmarks/alibi-natural-leaves-qualification.json > /local/guard-replay.json
python tool/benchmark_alibi_leaf_rescue.py development "$ALIBI" "$E5" "$MINILM" "$CACHE" /local/guard-dev.json > /local/rescue-dev.json
python tool/benchmark_alibi_leaf_rescue.py replay "$ALIBI" "$E5" "$MINILM" "$CACHE" /local/guard-dev.json --frozen /local/rescue-dev.json > /local/rescue-replay.json
python tool/benchmark_ces_candide_cross_language.py "$CES" "$ALIBI" "$E5" "$MINILM" "$CACHE" /local/guard-dev.json /local/rescue-dev.json > /local/candide.json
python tool/benchmark_medieval_narrative_corroboration.py "$PARALLELIUM" "$ALIBI" "$E5" "$MINILM" "$CACHE" /local/guard-dev.json > /local/medieval.json
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_benchmark_leaf_corroboration.py
```

The successful independent human CES check and provisional medieval
narrative check warrant research follow-up, not reader promotion; current
baseline false links and uncertain source editions still constrain claims.
Test same-work unseen historical constituents, genuine omissions and reader
GGUF versus independent encoder parity before any deployment decision.

## Independent position windows: no annotation-supplied parents

The frozen Perrault neural guard and MiniLM-first rescue were transferred
without changing thresholds to three further [TransRead CES gold sentence
witnesses](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels):
Alice's Adventures in Wonderland, Du Côté de chez Swann, and Vingt Mille
Lieues sous les Mers. These were not used to select the semantic policy;
Alice previously appeared in a separate lexical experiment, and the corpus
does not certify translator identity or model pretraining disjointness.
The resource is CC BY-SA 4.0 for annotations/database rights; Alice and
Vingt Mille refine initial Farkas alignments. See source README and Xu &
Yvon (LREC 2016). Only aggregate counts, original unit indices and pins
are recorded; no source text or embeddings are committed.

Unlike the earlier gold group panels, each witness is independently cut
into fixed 16-sentence windows. The projected target window uses only the
source-window midpoint and relative document lengths, not gold groups;
probe the projected window, the projected plus both adjacent windows,
those windows plus a cross-work decoy, a far window, and the neighboring
pool with the central target sentence withheld. Fixed sample: first and
last windows, every 16th window, plus all source windows containing genuine
one-sided null sentences (gold-aware sample stratification, not a feature).
All 12 genuine null groups (23 null sentences) are represented. The three
pinned cut excerpts contain 1,987 complete CES groups and 4,365 sentences;
selected 35 source windows covering 525 source sentences in both directions.
Gold compatibility is Cartesian with the complete original CES group,
including partial multi-unit coverage; no excluded compatible edge is
classified wrong solely because its other member lies outside the pool.

The first run halted before producing scores on an E5-overlength sentence.
The fixed sample and frozen thresholds were unchanged: retain all positions
and gold denominators, use zero vectors for the one overlength E5 sentence
in both views, and allow no truncation; shorten 58 surrounding context views
as needed. 4,351 E5 strings scored, MiniLM 2,180 raw strings with 71 over
128 tokens unscored. Same local length-bucketed CPU protocol and pinned
models as earlier. No outcome-based exclusions or retuning.

| Fixed-window scenario | Full gold | Pool gold | Raw correct | New correct | New wrong |
|---|---:|---:|---:|---:|---:|
| Projected only | 555 | 285 | 213 | 3 | 0 |
| Neighbor pool | 555 | 524 | 374 | 14 | 0 |
| Mixed with cross-work decoy | 555 | 524 | 372 | 15 | 0 |
| Far window | 555 | 0 | 0 | 0 | 0 |
| Withheld target | 555 | 507 | 363 | 11 | 0 |
| Total | 2,775 | 1,840 | 1,322 | 43 | 0 |

**Gate passes:** 1,322→1,365 of 2,775 full-reference scenario decisions
(47.64%→49.19%), or 71.85%→74.18% conditional on the candidate pool.
43 scenario additions, 16 distinct compatible pairs, zero new wrong,
unknown, native-null or lost correct. Alice +16, Swann +2, Vingt Mille +25;
MiniLM-only rescue abstained. The raw baseline's 116 wrong decisions
(including 11 native-null decisions, 56 wrong in the far scenario) remain.
The unguarded E5 seed offered 59 correct and zero wrong here, so the guard
forgoes 16 safe seed offers; do not claim superiority on this particular
sample. The 935 compatible opportunities outside the pools are a retrieval
coverage limitation; they stay in the full denominator. Different pools
can change raw reciprocal winners, so the table is not an immutable
single-pool gain claim across scenarios. This is a more realistic parent
retrieval test, but still known parallel documents and sentence boundaries,
not full reader end-to-end alignment. Independent Arabic/Greek historical
work and raw-baseline false-positive rejection remain priorities.

[Exact result receipt](benchmarks/ces-blind-windows-corroboration.json).

```sh
python tool/benchmark_ces_blind_windows.py "$CES" "$ALIBI" "$E5" "$MINILM" "$CACHE" /local/guard-dev.json /local/rescue-dev.json > /local/ces-blind-windows.json
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_benchmark_ces_blind_windows.py
```
