# ARI-06 — Model-free lexical parent corroboration on human CES alignments

Research only, 2026-12-30. This is a new, independent **lexical** scoring
lane, not a replay of E5, not a model-vs-model performance comparison, and
not a reader-default change. The earlier real E5 results remain separate.
The strict safety gate applies to individual **compatible sentence edges**,
not automatically sure edges within a human-annotated many-to-many group.

## Inputs and split

Use Xu & Yvon's [TransRead/LIMSI corpus](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels)
([LREC 2016](https://aclanthology.org/L16-1099/)); the corpus [README](https://github.com/fyvo/TransReadAlignments/blob/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels/README.md)
licenses annotations and database rights as CC BY-SA 4.0 and notes
the mostly Gutenberg source texts. This experiment evaluates the exact
upstream tokenized witnesses locally. It does not assert new clearance
of the individual underlying translations or publish any sentence text,
annotation payload, lexical table or vector.

- Train on the full aligned cuts of Jane Eyre and Voyage au centre de la
  Terre, already examined in ARI-06. Remove entire training groups
  containing normalized exact sentence strings in development or the
  initial qualification prefixes (text-only exclusion, no gold labels).
  860 remaining positive training groups, 5 excluded, 303 induced term
  associations. Binary document presence, minimum 2 total co-occurrences spanning
  both training works, positive lift and Dice, and strict reciprocal top
  three (including rejection of cutoff ties). No positional features.
- Develop on independent first-96-sentence prefixes on each side of Emma
  and Les Travailleurs de la mer. Freeze a 144-policy grid of lexical
  floor, strict full-pool margin, distinct matching-term count and
  optional split extension. The selected policy is (.16, .005, 2, false).
  The comparator is strict reciprocal surface word matches with fixed
  floor .10, margin .01, minimum 2 distinct terms.
- Apply on the new first-96-sentence prefixes of La Faute de l'abbé Mouret
  (Zola), Les Confessions (Rousseau), and The Last of the Mohicans
  (Cooper). Both directions, intact, each directed cross-work comparison,
  and mixed candidate pools. Distinguish genuine one-sided nulls from
  clipping/unknown groups; any new unreviewable edge fails safety too.
- After observing the first qualification, freeze the same lexical
  thresholds and use the **complete** independently annotated Du côté
  de chez Swann (Proust) cut (495 English, 492 French sentences; 463
  human group annotations). Separate post-score veto of new proposals
  touching exact normalized sentence strings from retained lexical
  training or prior query prefixes. This exclusion never reranks the
  pool or changes baseline edges. Compare intact, absent and mixed
  controls in both directions. Initially use two previously examined
  decoy prefixes. This is a fresh positive work but seen decoy material.
- Replay against disjoint decoy slices [96,192) of Zola and Rousseau.
  After observing two false additions, specify a further parent veto:
  a candidate's own document must support at least
  max(3, ceil(.02 × min(source units, candidate-parent units))) monotone
  strict surface-baseline anchors. No added link contributes support.
  Abstain at the proposal level, preserve baseline and rankings; no
  reference identity or annotation enters the predictor. Evaluate on
  previously unscored decoys [192,288) of Zola/Rousseau and [96,192) of
  Cooper, clipped only to document length. The Proust positive work is
  reused: this is **new negative material with a post-observation
  positive replay**, not fresh positive-work qualification for the
  parent gate. All source files are checked against 24 pinned git blob
  IDs; receipts also include exact SHA-256 and byte counts.

## Results

All scores are deterministic NumPy/SciPy CPU lexical results, no new
embeddings. Strict maximum-weight one-to-one lexical evidence prevents
repetition or synonym reuse. Complete split proposals require disjoint
leftover terms and reject conflicting anchors, but the development
winner disables splits: none of these results demonstrates recovery of
a complete new natural multi-sentence group. No word-level sure-gold
claim or generalization to Greek/Arabic/Latin is made.

| Stage | Compatible baseline → candidate | Baseline wrong → candidate wrong | New wrong | New unreviewable | Lost compatible |
|---|---:|---:|---:|---:|---:|
| Development, bidirectional | 76 → 126 / 856 | 0 → 0 | 0 | 0 | 0 |
| First qualification, bidirectional | 109 → 153 / 1224 | 0 → 0 | 0 | 4 | 0 |
| Complete Proust (unguarded) | 135 → 195 / 2128 | 4 → 7 | 3 | 0 | 0 |
| Complete Proust (duplicate veto) | 135 → 195 / 2128 | 4 → 4 | 0 | 0 | 0 |
| Disjoint decoy replay (duplicate veto) | 136 → 196 / 2128 | 3 → 5 | 2 | 0 | 0 |
| Further new decoys (duplicate veto only) | 136 → 196 / 2128 | 4 → 6 | 2 | 0 | 0 |
| Further new decoys (parent veto) | 136 → 196 / 2128 | 4 → 4 | 0 | 0 | 0 |

Counts weight repeated intact/mixed and directional scenario decisions,
not independent discoveries. In the complete-book experiment, 60 extra
compatible decisions are the **same 15 links** in four scenarios.
The original complete-book duplicate veto mechanically excludes every
target in the already seen decoy prefixes, so do not claim independent
negative qualification from it. The next disjoint decoys exposed two
wrong links (reverse absent and mixed). The parent veto preserves the
60 decisions and rejects all proposed additions on further unseen decoy
sections; the true parent has 34 monotone anchors and requires 10,
whereas each decoy has zero and requires at least 3. Four existing wrong
links remain. Absolute recall remains low (136/2128 to 196/2128 in
the final replay); this high-precision lexical baseline is deliberately
different from E5 and not a replacement for it.

**Do not promote.** The first full qualification failed the stricter
unknown gate; known-decoy exclusion was too easy, and the fresh-decoy
replay failed exact safety. The final post-observation parent gate is
promising but needs a genuinely fresh positive work and natural
Greek–English/Arabic–Latin spans, including short parents, before
integration as a corroborating view of the existing E5 reader.

## Reproduction

Obtain the pinned upstream CES cut XML and alignment files under their
original work subdirectories (equivalent to `dat/novels`), not full uncut
novels. The scripts reject changed git blobs, incomplete/overlapping CES
coverage, wrong edition IDs and mismatched frozen source/training receipts.
Local NumPy/SciPy only; no hosted jobs, text or tables published.

```sh
export OPENBLAS_NUM_THREADS=1
python tool/benchmark_ces_lexical_residual.py "$SOURCES" development > dev.json
python tool/benchmark_ces_lexical_residual.py "$SOURCES" qualification --development dev.json > qual.json
python tool/confirm_ces_lexical_full.py "$SOURCES" dev.json qual.json > full.json
python tool/confirm_ces_lexical_full.py "$SOURCES" dev.json qual.json --fresh-decoys > decoys.json
python tool/confirm_ces_lexical_full.py "$SOURCES" dev.json qual.json --parent-decoys > parent.json
python -m unittest discover -s tool -p 'test_benchmark_ces_lexical_residual.py'
```

Receipts: [development](benchmarks/ces-lexical-development.json),
[qualification](benchmarks/ces-lexical-qualification.json),
[full](benchmarks/ces-lexical-full-confirmation.json),
[disjoint decoys](benchmarks/ces-lexical-fresh-decoys.json),
[parent evidence](benchmarks/ces-lexical-parent-decoys.json).
All 14 local tests pass, including no duplicate-term inflation,
strict full-pool ties, conflicting split proposals, clipped/null gold,
sparse/dense score equivalence, duplicate veto and parent-order evidence.
