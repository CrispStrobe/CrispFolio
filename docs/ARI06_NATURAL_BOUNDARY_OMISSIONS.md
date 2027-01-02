# ARI-06 — Open-set parent rejection and independently annotated natural boundaries

**2026-12-30. Research only. No reader-default change.** The previous
[medical same-topic controls](ARI06_POOLED_NULL_RETRIEVAL.md) and
[historical split/omission replays](ALIGNMENT_BENCHMARKS.md) do not supply
independent natural sentence-boundary truth. Here we use Xu & Yvon's
[TransRead/LIMSI human sentence alignment corpus](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels)
(paper: [LREC 2016](https://aclanthology.org/L16-1099/)). These are editorial
sentence groups, **not** word-alignment gold or validated Ancient Greek
semantic scores. In particular *Emma* is a naturally abridged translation,
not artificially deleted sentences.

## Editions and reproducible local-only panels

The complete CES file for each admitted work is size/SHA-checked and its
IDs validated against both tokenized documents before taking independent
prefixes (64 sentences per side for development and confirmation, 96 for
qualification). Do not cut at a gold boundary or turn a missing counterpart
into a known omission. Source annotations/database rights are CC BY-SA 4.0
([grant](https://github.com/fyvo/TransReadAlignments/blob/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels/README.md));
underlying editions are separately identified below. No source text,
annotation payload, vocabulary, model or vectors are committed or published.
Only aggregate metrics, code and hashes are included; not an edition mirror.
The earlier Jane Eyre/Voyage edition and licence checks remain in
[ALIGNMENT_BENCHMARKS](ALIGNMENT_BENCHMARKS.md).

| Split | Translation and edition witnesses | Fresh prefix comparison |
|---|---|---|
| Development | Brontë, *Jane Eyre* (PG1260) / Noëmi Lesbazeilles-Souvestre (1854; PG16235); Verne *Voyage au centre de la Terre* (PG4791) / F. A. Malleson (1877; PG3748) | Prior audited texts; expanded earlier prefixes |
| Qualification | Austen, *Emma* ([PG158](https://www.gutenberg.org/ebooks/158)); Pierre de Puliga, [1910 Journal des débats translation](https://fr.wikisource.org/wiki/Emma_(traduction_Puliga)) ([full text](https://fr.wikisource.org/wiki/Emma/Texte_entier)) | 93/93 EN, 91/93 FR sampled sentences |
| Qualification | Hugo, *Les Travailleurs de la mer* ([1891 French edition](https://fr.wikisource.org/wiki/Les_Travailleurs_de_la_mer/Partie_1/Livre_1/1)); W. Moy Thomas (1828–1910), [PG32338](https://www.gutenberg.org/ebooks/32338) | 93/93 EN, 93/93 FR (chapters 1–7) |
| Fresh confirmation | Carroll, *Alice's Adventures in Wonderland* ([PG11](https://www.gutenberg.org/ebooks/11)); Henri Bué (1843–1929), [1869 translation, PG55456](https://www.gutenberg.org/ebooks/55456) | 58/61 EN, 61/61 FR |
| French-only negative | Verne, *Vingt mille lieues sous les mers*, [1870 Hetzel](https://fr.wikisource.org/wiki/Vingt_mille_lieues_sous_les_mers/Texte_entier) | 54/60 FR |

Comparisons strip punctuation/spacing/case/combining marks and check each
sampled CES sentence against the independent witness (skip opening headings).
They identify edition families, not identical transcriptions or exact print
revisions. Puliga's authority dates are not established here; the 1910
publication and Wikisource witness are identified for local analysis only,
not a new distribution clearance. The modern Frederick Paul Walter English
translation of *Vingt mille lieues* is not used (nor do we assume rights from
its presence in the corpus). Xu & Yvon acknowledge André Farkas's initial
alignments for Verne and Carroll. No annotation was created by this model.

| Natural group coverage | Closed positive groups | Of these split/merge | One-sided null groups | Partial / unknown groups |
|---|---:|---:|---:|---:|
| Jane Eyre | 48 | 16 | 2 | 0 / 7 |
| Voyage | 59 | 7 | 1 | 0 / 1 |
| Emma | 64 | 18 | 9 | 1 / 18 |
| Travailleurs | 81 | 19 | 3 | 0 / 4 |
| Alice | 43 | 16 | 0 | 1 / 13 |

A positive group of one-to-many or many-to-many is a correspondence of
**spans**, not sure Cartesian individual edges. Individual edges within a
closed group are compatibility evidence only. Partial/unknown cut groups
are excluded from correctness denominators; cross-work matches are false
regardless of clipping. One-sided groups are explicit natural absence.

## Encoding and open-set rejection

Real reader multilingual E5-small Q8_0, immutable HF revision
`178420da727e544c2689e89b6648b205ad176eda`, 131,624,960 bytes,
SHA-256 `0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8`.
Dart 3.14.5, `passage: ` prompt, 384 dimensions. All 695 unique initial
sentences and 126 fresh confirmation encodes checked for no truncation and
complete input/sequence/model identity. An interrupted write resumed from a
validated complete prefix. The encoder receives only sentence strings,
never CES group labels or pairings. Cosine scores in NumPy float64; no GPU,
paid model or network inference. Exact artifact bytes/digests and metrics:
[`tool/ari06_natural_boundary_receipt.json`](../tool/ari06_natural_boundary_receipt.json).

For each source sentence search pooled targets with and without its parent
work. Qualification queries are unseen authors/translators, with seen
candidate works included deliberately as distractors; separate confirmation
adds *Alice* only after development policy selection and first held-out
results. Focused negatives pair Emma/Jane (domestic/social fiction, both
directions), Voyage/Vingt (same author and scientific adventure, EN→FR),
Travailleurs/Vingt (sea fiction, EN→FR), Alice/Voyage (fantastic adventure,
both directions, a broader genre control). Focused and missing-work counts
are scenarios, **not disjoint unique sentences**. There is no metadata rule
that knows which candidate is the real work. Candidate grouping is needed
for parent-level evidence.

Parent evidence: for every candidate work compute the longest monotonic
chain of unique reciprocal sentence maxima, divided by the query-parent
length. This discounts random isolated scores and repeated/tied maxima.
The first grid searched raw score, local runner-up margin, work contrast,
reciprocity, nearby ordered support and parent fraction, selecting no loss
of a development-compatible top-one edge. It selected ≥15% parent chain
and ≥1 supporting neighbour. This removed all wrong-work and absent-parent
links on full panels, but lost two compatible *Emma* and three *Alice* top
matches. **Rejected** as a universal gate.

The follow-up parent-only and reciprocal-neighbour fallback ablations were
specified after the initial qualification was examined, re-fit only on
original development then frozen before evaluating new Alice vectors.
The parent-only threshold was 0.15; the fallback accepts if parent passes
and there is an ordered neighbour or a reciprocal best with margin ≥0.01.

| Full query prefix | Missing-work + focused decoy offers | Nearest cross-work offers (present work) | Compatible nearest offers | Parent-only accepted negatives / cross-work / lost compatible | Fallback lost compatible |
|---|---:|---:|---:|---:|---:|
| Development | 320 | 13 | 213 | 0 / 0 / 0 | 0 |
| Qualification | 672 | 54 | 273 | 0 / 0 / 0 | 0 |
| Fresh confirmation | 256 | 20 | 86 | 0 / 0 / 0 | 1 |

The parent-only rule eliminated all 1,248 absent-parent offers and 87
cross-work offers, preserving all 572 compatible nearest-neighbour offers
in these **64/96-unit English–French parents only**. Since it only removes
links, it introduces no new false edges. It does *not* guarantee the
remaining same-work boundaries: qualification still had 34 wrong-boundary
and 9 explicit-absence offers; confirmation 9 wrong-boundary offers.
Fallback qualification reduced these to 7 and 5, respectively, and retained
all 273 compatible offers, but confirmation lost one of 86 — exact-safety
failure. The ordinary reciprocal baseline retained only 254/273 and 73/86
compatible respectively and admitted 192 and 85 absent-parent offers.

**Short-parent stress:** rerun the frozen policies with non-overlapping
16-source-sentence windows and full target rosters. Parent-only accepts
567 of 672 and 214 of 256 missing-work/focused offers respectively;
fallback accepts 185 and 60, loses one compatible edge in each split, and
admits 13 and 1 cross-work matches. Thus even the otherwise exact-safe
full-parent rule is **not a short-passage rejection policy**. No reader
promotion, no generalization to Greek/English, Arabic/Latin or single
paragraphs. Next calibrate size-dependent parent evidence, particularly
shorter, omitted and reordered units with historical same-topic controls.

## Natural boundary recovery (separate known-work task)

Independent of rejection, use the known paired editions with ordered
non-overlapping DP. Unmatched steps have zero reward. Baseline is 1:1 with
cosine threshold 0.82. Multispan centroid scores approximate 1–3 sentence
spans; threshold 0.74 and extra-unit penalty 0.075 selected by exact group
F1 on development. A separate conservative extension attaches one adjacent
unclaimed unit to an existing baseline anchor only if the new unit prefers
that anchor over every alternative (cosine ≥0.76, strictly unique best),
with ambiguous claims abstaining. Its development grid is constrained by
exact edge safety. The extension ablation was frozen before fresh Alice.
Neither method encodes full cross-boundary text again; no invented word
correspondences.

| Split | Complete groups | Baseline exact | DP exact (multi) | Conservative exact (multi) | DP newly wrong / lost compatible edges | Extension newly wrong / lost compatible |
|---|---:|---:|---:|---:|---:|---:|
| Dev | 107 | 84 | 98 (17) | 94 (10) | 6 / 0 | 0 / 0 |
| Qualification | 145 | 106 | 115 (17) | 112 (10) | 21 / 0 | 4 / 0 |
| Fresh confirmation | 43 | 27 | 38 (12) | 33 (6) | 1 / 2 | 0 / 0 |

More correct group boundaries do not pay for newly wrong individual edges.
The unrestricted DP and conservative extension both fail the combined
exact-edge safety criterion, even though the extension is safe on the
fresh Alice work in isolation. DP's qualification additionally maps 13
explicitly absent units; extension maps two. Keep all defaults unchanged.
Next collect independent non-literary natural span boundaries, test actual
full-span embeddings and compare stronger independent lexical/sentence
corroboration rather than increasing permissiveness. This English–French
control tests rejection and segmentation, not ancient-language accuracy.

## Reproduction

Use only local source and verified model; commands from repo root:

```sh
python tool/prepare_natural_boundary_gold.py /local/TransReadAlignments/dat/novels /local/initial
python tool/prepare_natural_boundary_gold.py /local/TransReadAlignments/dat/novels /local/fresh --confirmation
dart tool/encode_tatoeba_retrieval.dart /local/initial/inputs.json /local/e5.gguf /local/initial/vectors.jsonl --passage
dart tool/encode_tatoeba_retrieval.dart /local/fresh/inputs.json /local/e5.gguf /local/fresh/vectors.jsonl --passage
OPENBLAS_NUM_THREADS=1 python tool/benchmark_natural_boundary_gold.py /local/initial --confirmation /local/fresh
PYTHONPATH=tool python -m unittest tool/test_natural_boundary_gold.py
```

All artifact inputs/outputs are local-only. Source XML and CES hashes are
checked before preparation. Cache verification checks exact input, sequence,
model identity, dimension, order, finite values and completeness; this is a
local reproducibility receipt, not external attestation of model execution.
