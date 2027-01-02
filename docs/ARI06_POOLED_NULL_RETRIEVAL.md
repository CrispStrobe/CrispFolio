# ARI-06: global work competition, explicit null, short calibration and cited intervals

Research follow-up to #295. No reader promotion. The earlier failed
qualification becomes development, not new held-out evidence. Four lanes
are tested together; no thresholds were fitted on the new qualification
vectors.

## Pooled competition and explicit abstention

`tool/semantic_pooled_retrieval.py` computes two-pass reciprocal-CSLS
backgrounds over **all windows of all candidate works**, not separate
work pairs. It retains per-window best scored competitor per work in each
direction, and computes a second level using balanced parent-group local
maxima. Each parent has one equal-weight row. At each level a parent may
vote at most once; a raw-score floor, scaled null and strict margin over
the other works are all required. Tied scores abstain. Continuous affinity
complements distinct parent votes, but does not substitute for the explicit
distinct-vote requirement. Work ranking is reciprocal with a second
explicit null score and strict margin. Scores are not probabilities.

The score matrix is tiled; per-work maxima require storage proportional to
window counts times opposite work count (after the top-k statistics), and
have an independent 2-million-cell refusal budget. The maximum tile and
pair-count budgets are also checked. On deletion of a witness both CSLS
backgrounds and work competitors are recomputed from scratch, not sliced
from the previous ranking. Work identities are supplied only as grouping
metadata; the reference pairing is used only in evaluation. No identity
decision implies word alignment.

The development grid contains 3,888 full policies and 7,776 each for
partial, short and span (27,216 total). Each of the four profiles is
independently selected on development only. In every case, compare changed
edge sets, not just net counts: an extra wrong edge cannot be offset by
removing a different wrong edge, and a lost prior correct link cannot be
offset by a new correct link. Evaluate replacement and add-only rescue;
among policies safe in every case maximize recovered correct edges and
then minimize wrong edges. If no qualifying gain, abstain from promotion.
The compressed canonical grid, digest, candidate census, selection and
per-case edge sets are in the development receipt.

## Source and split

Use the previous Avicenna and Aristotle/Abū Maʿšar identity panels only in
development. Deterministically resample them to 16 parents, first two
windows of each selected parent. For the span profile use the four
previously examined structural chapter panels, at most 12 common reference
groups per work with at most six evenly sampled windows per group. These
are reference proxies, not natural word alignment truth.

The fresh identity roster is independently supplied by the pinned Arabic
and Latin Corpus v0.4.0, DOI 10.5281/zenodo.21065898 (CC BY-SA 4.0,
Tier B), all eight witnesses checked byte-for-byte against the registry.
The four translators are disjoint from the exact frozen development
rosters:

| Witness | Translator |
| --- | --- |
| Avicenna, On Cardiac Medicines | Arnald of Villanova |
| Avicenna, Poem on Medicine | Armengaud Blaise |
| Rhazes, Secrets of Medicine | Giles of Santarem |
| Ibn al-Jazzār, On Forgetfulness | Constantine the African |

This is translator-disjoint from this selection, not a claim that the
broader project has never examined any of the editions (for example, its
older cardiac structural study). The medical roster is same-topic and
particularly challenging. Four medical works, each with a genuine
translation and three distractors, are sampled independently in 16 strata,
two overlapping 32-word windows at 24-word stride (896 distinct word
positions per witness; not full-work coverage). One pinned terminal
printed Latin Cantica colophon in an add element is excluded explicitly;
no other changed reading tags are accepted. Fresh preparation includes
334 unique untruncated vectors, including the cited span samples.

Identity scenarios: complete samples, source first half, target last
half, three source strata, three target strata. Each is evaluated with
the complete roster and every one-sided omission (nine rosters each).
The short profile permits one distinct parent vote but retains both nulls
and reciprocal work competition.

## Natural editorial spans: a separate exact-link route

The Arabic TEI of On Forgetfulness contains paragraph milestones carrying
edRef="#la". Its secondary bibliography specifies Gerrit Bos, 1994,
Liber de oblivione, pp. 226–232, the same edition cited by the Latin witness.
This is a direct cross-edition annotation, not an inferred equal numbering.
There are 18 Arabic markers and 31 Latin paragraph markers. Only intervals
between consecutive explicitly marked Arabic boundaries are used; exactly
17 closed intervals cover 25 Latin paragraphs (2–26). Some are
many-paragraph intervals. Finer correspondence, the unclosed Arabic
prefix/suffix, and Latin paragraphs 1 and 27–31 remain unknown.

`tool/alcorpus_explicit_intervals.py` validates the exact pinned witnesses,
the bibliography reference and marker census and emits a separate
[source-cited evidence receipt](benchmarks/ari06-bos-explicit-intervals.json).
It supports bidirectional lookup of the interval, without text or model
inference. For example, Latin paragraph 6 resolves to Arabic interval
5–7 (end exclusive), encompassing Latin paragraphs 5–6; Arabic marker 6
itself is not claimed to exist. Querying the unclosed suffix abstains.
These 17 provenance-backed intervals are useful independently of semantic
retrieval; they are not a model benchmark improvement and no reader pack
or token link is installed.

For the genuinely independent semantic span test, use just these closed
intervals as labels (Latin paragraphs grouped over the cited range).
Evaluate whole pool, deterministic source/target deletions and disjoint
halves. Deletions are synthetic tests of known absences; lack of an
editorial milestone is NOT natural omission gold. Do not fit on these
vectors or convert the cross-reference ranges into fine token gold.

## Results: no qualified semantic promotion

All counts below are **repeated scenario decisions**, not distinct works
or distinct original text spans. Baseline for identities is the previous
centered pairwise diagnostic on the same downsampled windows; for spans it
is reciprocal balanced-unit CSLS. Baselines themselves contain wrong
links. The newer policy does not excuse an added wrong edge merely because
another edge is removed.

| Profile | Dev. correct (prior → pooled) | Dev. wrong | Fresh correct | Fresh wrong | Fresh added wrong / lost correct |
| --- | ---: | ---: | ---: | ---: | ---: |
| Full | 42 → 56 | 63 → 63 | 21 → 23 | 56 → 57 | 1 / 0 |
| Partial | 56 → 95 | 56 → 56 | 14 → 19 | 63 → 64 | 1 / 0 |
| Short | 0 → 7 | 7 → 0 | 7 → 0 | 7 → 2 | 2 / 7 |
| Cited span | 76 → 76 | 9 → 9 | 30 → 33 | 4 → 8 | 4 / 0 |

All development choices preserve each prior correct edge and introduce
zero new wrong edges in every case. Full, partial and short improve
development recall, but only full and partial improve fresh recall and
each introduces one wrong identity. The short replacement loses seven
correct decisions despite lowering net wrong choices; the cited-span
policy has no development gain and adds four fresh errors. Thus **every
profile fails the combined qualification gate** and production defaults
remain untouched.

Next: develop a strictly conservative consensus of pooled directions and
independent translation-context signals, with separately calibrated
absolute nulls for short evidence; reserve a *new* translator-disjoint
confirmation set rather than tuning on the just-examined medical
qualification. Extend direct cross-edition editorial interval support
only where edition-specific references establish the mapping. Obtain
independent human span/omission annotations for fine alignment.

## Reproduction

The data, local source text, model and embeddings are not in Git. The
audits and compact receipts contain only source metadata, numeric
evidence and reference IDs. The existing pinned multilingual E5 encoder
verifies the GGUF, prompt, vector order and truncation status. No HF
publication or CI job was added.

```sh
python tool/prepare_pooled_retrieval.py /path/to/verified-editions /tmp/pooled-fresh > /tmp/pooled-fresh-audit.json
dart run tool/encode_tatoeba_retrieval.dart /tmp/pooled-fresh/encoding.json /path/to/e5.gguf /tmp/pooled-fresh/vectors.jsonl

OPENBLAS_NUM_THREADS=1 python tool/benchmark_pooled_retrieval.py development --old-dev /tmp/hier-dev --old-qual /tmp/hier-qual --historical /tmp/ari06 > /tmp/pooled-dev.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_pooled_retrieval.py qualification --fresh /tmp/pooled-fresh --development-receipt /tmp/pooled-dev.json
python tool/alcorpus_explicit_intervals.py /path/to/verified-editions --lookup la --marker 6
PYTHONPATH=tool python -m unittest test_semantic_pooled_retrieval test_pooled_retrieval_receipts
```

[Fresh source audit](benchmarks/pooled-retrieval-fresh-source-audit.json) ·
[Frozen development grid](benchmarks/pooled-retrieval-development.json) ·
[Qualification cases](benchmarks/pooled-retrieval-qualification.json).
