# ARI-06 — ALIBI semantic chunk and natural-constituent transfer

Research only. The previous lexical local-bracket experiment was reproduced
in Python against the exact published receipt (all 30 CES pins, selection
and changed-edge lists verified). Here use a separate actual multilingual
E5 inference lane, human-reviewed data not previously scored in ARI-06,
and a pre-qualification freeze. No reader defaults, CI workflow or
benchmark-dependency changes.

## Sources and splits

[Xu & Yvon's hierarchical ALIBI alignments](https://github.com/fyvo/AlibiWordAlignments/tree/4cb0097dfa1217623223382eb8de8bc716c507b7),
annotation/database CC BY-SA 4.0, originate in the ALIBI project and are
related to the [2016 divisive annotation paper](https://aclanthology.org/L16-1099/).
The flat files use the corpus authors' conversion to extended Pharaoh word
links. The hierarchical XML supplies naturally annotated leaf spans. Every
input is pinned by SHA-256 and length; no source strings, word-link payloads,
model weights or vectors are committed. Underlying edition rights are not
newly cleared for distribution; these remain local research witnesses.

| Stage | Author / work | Aligned flat chunks | Edition identity |
|---|---|---:|---|
| Development | Perrault, Blue Beard | 68 | English HTML explicitly credits Charles Welsh |
| Development | Perrault, Master Cat | 52 | Separate pinned French/English witness; translator not asserted |
| Qualification | Daudet, The Last Lesson | 92 | English source edition/translator unverified |
| Qualification | Maupassant, The Inn | 204 | English HTML credits Albert M. C. McMaster, A. E. Henderson, Mme. Quesada and others; individual story translator not attributed |
| Qualification | Mérimée, The Vision of Charles XI | 106 | English *Writings of Prosper Mérimée*, vol. III; George Saintsbury is credited as **editor**, not translator |

Qualification is author- and edition-witness-disjoint from Perrault
selection, with a different credited translation group in *The Inn*.
Unknown translator attributions prevent claiming all three are named,
translator-disjoint witnesses. No claim about exclusion from encoder
pretraining. The flat and hierarchical tasks use the same works; results
are not five independent datasets or independently new translators per task.

## Local semantic inference

Pin [Xenova multilingual-e5-small ONNX](https://huggingface.co/Xenova/multilingual-e5-small/tree/761b726dd34fb83930e26aab4e9ac3899aa1fa78),
revision `761b726dd34fb83930e26aab4e9ac3899aa1fa78`, quantized model
118,308,185 bytes, SHA-256 `f80102d3f2a1229f387d3c81909990d8945513e347b0eab049f7de3c6f98c193`;
tokenizer SHA-256 `0b44a9d7b51c3c62626640cda0e2c2f70fdacdc25bbbd68038369d14ebdf4c39`.
Use `passage: ` prefix, attention-mask mean pooling, 384-dimensional L2
normalization, CPU ONNX Runtime 1.23.2, tokenizers 0.22.1, NumPy 2.6.0 in a
local optional dependency directory (no CI dependency changes). No truncation
or inference network. The ONNX export/quantization differs from the reader's
GGUF; parity is not asserted. Inputs and vectors have ordered hashes; counts
repeat some inputs across stages. Development and qualification encode 1,345
and 4,953 unique strings per stage; flat challenge adds 1,043; hierarchical
leaf stages encode 7,904 and 28,486, including local context views. Maximum
135 tokens including prompt, well within 512. Timing is local only.

## 1. Chunk residuals: independent positive works

The flat row is a human-aligned chunk; this is supplied segmentation, not
end-to-end sentence boundary detection. Correspondence IDs are used only
in scoring. Candidate pools are intact, all other works absent, and all
allowed works mixed, in both directions. Development uses only the two
Perrault stories. The baseline is full-pool strict mutual nearest cosine
≥.76, margin ≥.01 in both directions and candidate-parent monotone reciprocal
chain fraction ≥.15. Preserve all baseline edges. Nearest same-parent
baseline anchors delimit a rectangle; bound both gap widths and their ratio,
score raw cosine minus .20 fractional-position discrepancy, demand a
unique adjusted mutual winner within the bracket and a bounded deficit
from each full-roster raw maximum. Veto endpoint collisions, normalized
repeated strings and exact development strings at proposal time, with no
second-choice rematching.

192 predeclared policies, maximize distinct compatible edges then scenario
gains subject to zero newly wrong, newly unknown or lost prior correct
links. Prefer smaller gap/discrepancy, higher cosine, smaller raw deficit,
higher adjusted margin on ties. The selected policy is max gap **4**,
position discrepancy **.15**, cosine floor **.84**, global raw deficit
**.02**, adjusted margin **.015**. Development 395→476/480 scenario
compatible decisions (+81, 21 distinct), zero wrong before and after.
Qualification receipt binds the exact frozen development receipt digest;
no qualification parameter selection.

| Qualification work | Gold | Baseline correct | With residual | New wrong / unknown / lost |
|---|---:|---:|---:|---:|
| The Last Lesson | 368 | 320 | 355 | 0 / 0 / 0 |
| The Inn | 816 | 720 | 772 | 0 / 0 / 0 |
| The Vision | 424 | 404 | 418 | 0 / 0 / 0 |
| Total | 1,608 | 1,444 | 1,545 | 0 / 0 / 0 |

31 distinct compatible chunk links (the 101 decisions repeat intact/mixed
and reverse pools). Recall 89.80%→96.08%; existing wrong = 0. This is safe
on these tested works, not universal false-positive protection.

### New perturbation challenge, frozen rule unchanged

After scoring the independent works, stress the same policy with deterministic
sparse deletion (every seventh target starting at 3), a contiguous missing
band, adjacent swaps every eleventh starting at 4, and same-work disjoint
halves. Test in both directions with and without a Perrault distractor.
Score original stable row IDs (never compacted ordinals). These are recycled
positive works and *synthetic* missing candidate chunks, not new translators
or naturally omitted phrases.

| Challenge | Gold | Baseline correct | With residual | Existing wrong | New wrong |
|---|---:|---:|---:|---:|---:|
| Sparse omissions | 1,380 | 1,250 | 1,316 | 0 | 0 |
| Missing band | 1,480 | 1,344 | 1,416 | 0 | 0 |
| Adjacent swaps | 1,608 | 1,452 | 1,508 | 0 | 0 |
| Same-work absent | 0 | 0 | 0 | 16 | 0 |
| Total | 4,468 | 4,046 | 4,240 | 16 | 0 |

194 repeated compatible decisions (22 distinct links, all already among
the 31 intact qualification additions), zero new wrong, unknown or lost.
The baseline's 16 same-work-absent errors remain; the rule adds none.
Do not add 194 to the independent link count.

## 2. Short independent cuts: abstain

Make independent eight-token, nonoverlapping cuts within each supplied
chunk. Project sure/possible word edges onto the cuts. A conservative
closed-support pair requires at least one sure word edge and all incident
word edges on both constituent blocks to stay in that pair. This is a
closed word-support **proxy**, not sure semantic span equivalence. Possible
or partial support, or blocks without reviewed links, are unknown, not
null. Cross-work matches remain wrong. The same 192-policy bracket grid
found no nonzero safe policy on development; freeze abstention. Qualification
has 752 scenario closed-support pairs, 442 baseline compatible, 59 known
wrong and 1,276 unreviewable baseline decisions. No additions; do not
promote this baseline or infer omission accuracy from unknown blocks.

## 3. Natural annotated leaf spans: positive development, failed transfer

Parse the pinned hierarchical XML rather than treating arbitrary cuts as
natural phrases. Validate each leaf's parent ID, certainty, doc-language,
nonoverlapping inclusive token ranges and nonempty text. Sort leaves by
independent source/target token positions, not shared link IDs. Correctness
uses the exact human leaf ID pairing; no Cartesian word proxy. Empty
annotation chunks and unlinked gaps are not scored as natural omissions.
The outer chunk boundaries and leaf segmentation are supplied; this is
conditional retrieval, not boundary discovery. Test each outer chunk
against intact, one deterministic middle target leaf removed, same-work
next chunk absent, different-work chunk absent and the mixed full pool.
The missing-member case removes a candidate; adjacent context views still
use the original witness, so it is not true text omission.

Keep raw phrase strict mutual baseline (.76,.01). For added proposals use
.65 raw cosine + .35 cosine from independent surrounding visible leaves
(up to two each side), with the same geometry penalty and duplicate veto.
Select from earlier Perrault only (192-policy grid), freeze before the
natural-leaf qualification. Selected max gap 3, discrepancy .10, combined
floor .84, deficit .01, adjusted margin .015. Development +525 compatible
scenario decisions / 139 distinct (37 with multi-token source in at least
one direction), no new wrong; 1,610 existing wrong. Exact success does not
transfer:

| Qualification work | Gold | Baseline correct | New correct | New wrong |
|---|---:|---:|---:|---:|
| The Last Lesson | 8,336 | 2,804 | 124 | 0 |
| The Inn | 25,800 | 7,949 | 338 | 2 |
| The Vision | 12,778 | 4,069 | 201 | 4 |
| Total | 46,914 | 14,822 | 663 | **6** |

7,953 distinct annotated leaf pairs in qualification (1,825 have multiple
source or target tokens); 164 distinct added pairs, 90 with multi-token
source in at least one direction. Six repeat-level false additions (two
same-work neighboring-chunk errors and a repeated bidirectional within-chunk
boundary error) **fail exact safety**. Existing wrong 4,207; 0 lost correct.
No unknown added because all tested units are annotated linked leaves and
negative pools are explicit; naturally unaligned gaps are excluded. Results
from the previously scored chunk witnesses are new for this leaf task,
not wholly fresh translators. No threshold adjustment after qualification.
Keep this rule offline and unpromoted; next test stronger independent
parent/phrase evidence on a different human-reviewed translation corpus.

## Receipts and reproduction

- [Flat development](benchmarks/alibi-semantic-development.json), [flat qualification](benchmarks/alibi-semantic-qualification.json), [perturbation challenge](benchmarks/alibi-semantic-challenge.json).
- [Natural leaves development](benchmarks/alibi-natural-leaves-development.json), [natural leaves qualification (failed)](benchmarks/alibi-natural-leaves-qualification.json).

Use the exact upstream ALIBI checkout and pinned model directory, with optional
local `onnxruntime==1.23.2`, `tokenizers==0.22.1`, `numpy==2.6.0` installed
separately from regular benchmark requirements. All local CPU, no paid jobs.
Preserve the exact saved development receipt bytes when scoring qualification.

```sh
export OPENBLAS_NUM_THREADS=1
python tool/benchmark_alibi_semantic_residual.py development /local/alibi /local/e5 --threads 4 > /local/flat-dev.json
python tool/benchmark_alibi_semantic_residual.py qualification /local/alibi /local/e5 --frozen /local/flat-dev.json --threads 4 > /local/flat-qual.json
python tool/benchmark_alibi_chunk_challenge.py /local/alibi /local/e5 /local/flat-dev.json --threads 4 > /local/challenge.json
python tool/benchmark_alibi_natural_leaves.py development /local/alibi /local/e5 --threads 4 > /local/leaves-dev.json
python tool/benchmark_alibi_natural_leaves.py qualification /local/alibi /local/e5 --frozen /local/leaves-dev.json --threads 4 > /local/leaves-qual.json
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_benchmark_alibi_semantic_residual.py
```

Only tiny CPU unit tests enter the existing tool test discovery; no model
or corpus downloads in CI. The successful chunk lane is research evidence,
not reader promotion or ancient Greek/Arabic–Latin calibration. The natural
leaf failure and unknown cut evidence are reasons to continue conservatively.

Follow-up: [two-encoder natural constituent corroboration and cross-language transfer](ARI06_LEAF_CORROBORATION.md).
