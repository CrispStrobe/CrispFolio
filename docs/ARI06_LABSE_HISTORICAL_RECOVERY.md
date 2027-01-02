# ARI-06 — LaBSE-first historical full-excerpt recovery

**Correction (2027-01-01):** the two 128-unit human CES slices chosen at 1/5 and 3/5 of the legal start range overlap in the short TransRead cuts. A foreign record ID therefore did **not** imply a foreign passage. An audit against the absolute original CES group coordinates found that all 177 additions labeled wrong in the human transfer receipt were actually compatible (156 foreign-only, 21 mixed). The four clipped unknowns remain unknown under the original protocol. Preserve the receipts and their original counts, but do not use their false-positive counts or the failed refinement gates as independent negative evidence. See [the corrected complete-cut protocol](ARI06_CES_PATH_CONSENSUS.md), which uses genuinely different works as decoys. The five historical verse-edition results used disjoint chapter ranges; this overlap correction concerns only the human slice experiment.

The prior [window-expansion experiment](ARI06_WINDOW_EXPANSION.md) admitted only two correct additions on the displaced historical verse suite. Its exact E5/MiniLM/old outside-only receipt is replayed before further fitting. All existing decisions remain immutable, including existing wrong and unknown links. This is additive researcher-only evaluation, not a reader default, word alignment result, or reason to remove links.

## Method and frozen development

Use the previous pinned quantized E5 and MiniLM encoders and a separately trained LaBSE sentence embedding: the last hidden state CLS token, the official 768×768 dense projection and bias, `tanh`, and L2 normalization. The quantized encoder/tokenizer are from [Xenova/LaBSE](https://huggingface.co/Xenova/LaBSE/tree/147002d501fc76ecd313c631999ea796520fea74); projection and sentence-transformer configuration are from [sentence-transformers/LaBSE](https://huggingface.co/sentence-transformers/LaBSE/tree/836121a0533e5664b21c7aacc5d22951f2b8b25b). SHA-256 pins in the runner cover both sets of files; use full inputs, no truncation (over-256 inputs abstain), CPU ONNX length buckets, and safe local NumPy caches. The official learned projection is essential; the CLS alone is not the final LaBSE embedding. No inference service, text, model binaries, or vectors are committed.

- Expand only the existing scenario's roster. `far` stays bounded and `cross_absent` contains only the other document. `withheld` excludes the withheld target from the candidate list but its neighboring context may include it (same limitation as the parent experiment).
- Offer the union of strict global reciprocal raw LaBSE and double-centered valid-vector cosine winners. Require positive row/column margin, raw LaBSE deficit ≤.075, the stronger E5 raw/context score ≥.65, valid MiniLM score and independent E5/MiniLM global-deficit support. Centering never bypasses the raw score or independent models.
- Obtain strict LaBSE raw reciprocal anchors with raw score ≥.45, margin ≥.01, MiniLM ≥.20, E5/combined minimum deficit ≤.08 and MiniLM deficit ≤.10. Geometry uses actual excerpt indices within the same target document, across former panel boundaries. A candidate cannot supply its own geometric flank or side-chain support. Require bounded strictly flanking anchors, or two consistently ordered anchors on one side with at least three strict anchors in that target document (the aggregate count may include a strict candidate itself). No verse ID, CES label, or prior accepted edge is used as an anchor. Repeated normalized candidate strings and earlier ALIBI development strings abstain. Restrict additions to outside the original pool, with all baseline endpoints reserved; reject collisions, no second-choice rematching.
- Search exactly 576 configurations only on the previously exposed displaced editions (Tyndale, Darby, Stapfer, Elberfelder, Reina-Valera). Gate by zero new wrong, zero new unknown and zero lost correct. Maximize distinct compatible pairs, then scenario decisions, with deterministic stricter tie breaks. All grid outcomes are recorded as compact tuples (policy, distinct correct, correct, wrong, unknown).
- Freeze the chosen configuration `[.40, .005, .15, .20, 'chain', 8, 1]` (LaBSE raw floor, reciprocal margin, maximum independent deficits, MiniLM floor, geometry, span, offset drift). It is applied unchanged to both transfers; neither can select a fallback policy.

## Qualification design

The first transfer uses five target editions never used for window-expansion policy selection or this LaBSE development, and chapter ranges disjoint from both previous verse suites. Sources are [scrollmapper/bible_databases](https://github.com/scrollmapper/bible_databases/tree/59b18c5af5845728c275d5b7178ad0d024172b1f); StatResGNT is CC BY 4.0, targets Public Domain according to source metadata. Exact file blobs and SHA-256 are in the receipt. Same numbered verse means reference compatibility, not a sure bilingual semantic/word link or identical underlying Greek recension. Variants missing on one side are unknown. Historical editions may have appeared in model pretraining; no pretraining independence asserted.

| Target edition | Book / two disjoint ranges |
|---|---|
| George R. Noyes | Mark 13–14 / 15–16 |
| Joseph B. Rotherham | John 15–16 / 18–19 |
| Augustin Crampon | Luke 16–17 / 19–20 |
| Tafel | Matthew 20–21 / 24–25 |
| Daničić–Karadžić Ekavski | Acts 15–16 / 20–21 |

A separate transfer uses human CES sentence groups from Jane Eyre, La Faute de l'abbé Mouret and The Last of the Mohicans, pinned [TransRead CES corpus](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels) (Xu & Yvon, LREC 2016, annotations/database CC BY-SA 4.0). These witnesses were already known to earlier project experiments but not used to fit this LaBSE policy. Each language contributes two independent 128-unit slices starting at 1/5 and 3/5 of its legal start range, without alignment labels. Partial ordinary groups are unknown, not null or counted gold; natural nulls remain null. Whole CES compatible groups define sentence-span compatibility rather than word gold. Displacement is synthetic for both transfers. This tests a different reference source and different splitting behavior, not an entirely unseen human corpus.

## Results

| Suite | Full compatible decisions | Prior correct | Added correct (distinct pairs) | New wrong / unknown / lost correct | Outcome |
|---|---:|---:|---:|---:|---|
| Displaced historical development | 4,008 | 224 | 508 (128) | 0 / 0 / 0 | Development pass |
| Five new editions | 3,834 | 208 | 549 (143) | 0 / 0 / 0 | Historical qualification pass |
| Human CES transfer | 4,416 | 1,178 | 443 (159) | **177 / 4 / 0** | **Fail** |

Scenario decisions repeat some underlying pairs. Distinct gains deduplicate by work and natural direction; they need not be distinct from an old link in a different scenario. Development recall rises from 5.59% to 18.26%, the new-edition recall from 5.43% to 19.74% (+14.32 percentage points). These denominators include deliberate absent-candidate controls, so they are not ordinary full-text alignment recall. Existing wrong links remain (88 development; 74 new editions; 507 human); there is no assertion of perfect final precision. All five new editions improve, with 14 unknown variant units retained as unknown, no new unknown links. Development additions by scenario: projected 2, one shift 184, two shifts with decoys 149, withheld 173. New-edition additions: projected 0, one shift 209, two shifts with decoys 162, withheld 178. Neither absent-control scenario adds anything in either verse suite.

| New edition | Additional correct decisions |
|---|---:|
| Noyes | 147 |
| Rotherham | 136 |
| Crampon | 93 |
| Tafel | 109 |
| Daničić–Karadžić | 64 |

The Tyndale development witness gains only two instances; historical recall remains far from complete. The raw LaBSE rule is **not safe for human sentence-group transfer**: 156 wrong links are in the foreign-only control and 21 in the mixed shift, with four unknown additions. Preserve these negative results and disable this method as a general alignment policy. Synthetic displacement and verse-number compatibility are insufficient to establish word-level or real-parent robustness.

### Human-only recovery attempts (development after failed transfer)

Reproduce the failed human report exactly. Freeze nothing from a failed gate. Search 2,304 stricter local-score policies, requiring both E5 views independently (minimum absolute score and maximum individual global deficits), stronger LaBSE/MiniLM floors and optionally much stronger independent anchor geometry. None has zero new wrong, even at the highest raw score floor (best minimum wrong count: 1). No selected human policy.

Then use full source and full target encodings for every candidate document pair, without known correspondence or reference labels. Require the candidate itself to be a full-document strict reciprocal LaBSE winner (floor .55, margin .01), E5 ≥.70, MiniLM ≥.20, both within .12 of full-document best; evaluate coverage of the longest increasing chain among those independent anchors, ≥.80 ordered fraction, and abstain within four or eight units of either excerpt boundary. This additional gate does not change the original historical method. The 1,152 document-gated development policies have at least 11 wrong additions, so none can be selected. For comparison, one minimum-error grid row gives 36 correct and 11 wrong, zero unknown; that is a failure, not a deployment choice. The three reserved human works (Emma, Les Travailleurs de la mer, Les Confessions) have not been evaluated or used for threshold selection. No qualification is run if no policy passes the development gate. A model-free or explicit source-identity document-resolution stage needs a separate independently evaluated design.

**Research-only disposition:** retain the positive historical result and both negative human refinements. Do not ship the LaBSE model, alter reader thresholds, or apply this rule automatically. Human semantic spans require further work.

Receipts: [historical development](benchmarks/labse-historical-development.json), [unseen historical qualification](benchmarks/labse-historical-qualification.json), [failed human transfer](benchmarks/labse-historical-human-transfer.json), [failed local human refinement](benchmarks/labse-historical-human-refinement.json), [failed document-gated human development](benchmarks/labse-historical-human-document-development.json).

## Reproduction

Use pinned files from the prior experiment and both LaBSE model revisions; `$LABSE` is a local directory containing `tokenizer.json`, `onnx/model_quantized.onnx` from Xenova and the official `1_Pooling/config.json`, `2_Dense/config.json`, `2_Dense/model.safetensors`, `modules.json`, `sentence_bert_config.json`. `numpy`, `onnxruntime` and `tokenizers` are optional local inference dependencies (observed ONNXRuntime 1.23.2, tokenizers 0.22.1). The CPU unit tests require only the existing benchmark test dependencies. Do not fetch models or run inference in GitHub CI.

```sh
export OPENBLAS_NUM_THREADS=1
B=docs/benchmarks
G=$B/alibi-leaf-guard-development.json
R=$B/alibi-leaf-rescue-development.json
D=$B/window-expansion-development.json
F=$B/window-expansion-refined-development.json
P=$B/window-expansion-displaced-verse.json
L=$B/labse-historical-development.json
python tool/benchmark_labse_historical_recovery.py development "$BIBLE" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$P" > /local/labse-dev.json
python tool/benchmark_labse_historical_recovery.py qualification "$BIBLE" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$P" --frozen "$L" > /local/labse-qual.json
python tool/benchmark_labse_historical_recovery.py human-transfer "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$P" --frozen "$L" > /local/labse-human.json
H=$B/labse-historical-human-transfer.json
HF=$B/labse-historical-human-refinement.json
python tool/benchmark_labse_historical_recovery.py human-refinement "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$P" --frozen "$L" --human-prior "$H" > /local/labse-human-refine.json
python tool/benchmark_labse_historical_recovery.py human-document-development "$CES" "$ALIBI" "$E5" "$MINILM" "$LABSE" "$CACHE" "$G" "$R" "$D" "$F" "$P" --frozen "$L" --human-prior "$H" --failed-local "$HF" > /local/labse-human-doc-dev.json
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_labse_historical_recovery.py
```

The committed development receipt is compact from the outset; qualification hashes its exact bytes. Runtime metadata is not asserted byte-identical across machines. The older compacted expansion receipt still reconstructs its original pretty-JSON freeze identity, as documented in [its storage repair](ARI06_WINDOW_EXPANSION.md#receipt-storage-and-exact-freeze-identity).
