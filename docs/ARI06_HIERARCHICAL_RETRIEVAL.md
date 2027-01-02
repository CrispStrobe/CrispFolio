# ARI-06: bounded, multi-scale witness retrieval and omitted-work rejection

Research only, no reader changes. This follows the failed centered-window
qualification in PR #288. There are two independent questions:

1. Can the exact reciprocal CSLS evidence be computed without allocating a
   full window-by-window similarity matrix?
2. Can a pairwise witness identity diagnostic be made safer by competitive
   ranking of all candidate works, including when a true candidate is omitted?

## Bounded numerical engine

`tool/semantic_hierarchical_retrieval.py` visits score tiles twice, retaining
global per-axis top-k means in the first pass and per-axis top-two scaled
competitors in the second. It traverses **every** window competitor within a
witness pair (not a shortlist); it also streams balanced local maxima over
parent groups. Equal parent weighting, strict positive reciprocal margins and
a 1e-12 near-tie abstention prevent overlapping groups or numerical ties from
manufacturing votes. Memory is linear in input vectors, the top-k arrays and
a constant number of bounded score tiles; max_cells bounds each raw score
tile, not overall process memory. max_pairs is a cardinality refusal bound,
not a bound on total arithmetic over the repeated passes. Oversized parent
pairs fail closed rather than silently dropping competitors.

The [historical replay](benchmarks/hierarchical-streaming-replay.json) uses the
three already examined chapter works and Avicenna's On Generation and
Corruption. All 56 structural scenarios (including omissions, merges,
permutations and disjoint controls) yield identical dense/streamed anchor
identities, all 12,784 score and margin observations agree within 1e-12, and
all prior gate decisions are unchanged. 55/56 cases exceed their score-tile
budget. The window-pair census is 1,924,846. The synthetic stress test covers
2.4 million cells using 4,096-cell tiles. Neither replay nor synthetic stress
is new natural passage gold.

## More widely sampled historical witnesses

Pinned Arabic and Latin Corpus v0.4.0, DOI 10.5281/zenodo.21065898 (CC BY-SA
4.0, Tier B). Validate the registry record, edition-local licence, length and
SHA-256 before extracting reading text. Independently sample 24 equal word
strata per side, three 32-word windows at 24-word stride, within a centered
80-word block per stratum. That is 72 windows and 1,920 unique word positions
per witness (4× the earlier 18 windows, 2.5× its 768 word positions). This is
wider **sampling**, not full-text alignment.

Development: Avicenna's On the Soul, Metaphysics, Logic and Actions and
Passions, explicitly reusing previously examined work identities as
development. This provides same-author and same-translator negatives,
including the wrong On the Soul→Metaphysics choice from PR #288.

Qualification: Aristotle's Parts of Animals, Generation of Animals, Posterior
Analytics, and Abū Maʿšar's Abbreviation of the Introduction. These witness
groups were not in the earlier identity rosters. Both animal sections are
parts of the same transmission, so their crossed pairings are section-identity
controls, not claims of unrelated texts. The roster includes translators seen
in earlier research (Michael Scot and Gerard of Cremona) and Adelard of Bath;
it is not wholly translator-independent. Exact edition credits are in the
[source audits](benchmarks/hierarchical-identity-development-source-audit.json)
and [qualification sources](benchmarks/hierarchical-identity-qualification-source-audit.json).

Four scenarios per split: full sample, Arabic first half, Latin last half,
and only three Arabic strata. A true witness group is marked by its registry
identity; no claim that any arbitrary excerpt actually overlaps. The two
short/partial sides are independently sampled, not manually aligned. For
each scenario delete every source or every target witness separately (eight
omission rosters per scenario, 32 per split). Recompute work competition
from the remaining scores; an orphan must abstain. Remaining correct
identity retrieval is separately counted.

The prior frozen centered policy is evaluated on exactly the same vectors.
The new method uses distinct raw parent votes, raw-score and strict
two-sided margin floors, fine/coarse support (or their intersection),
optional continuous weighting, and reciprocal work ranking with an absolute
score floor. All roster competitors, even those below the support floor,
participate in ranking. Window-level CSLS is still pair-local; work-level
competition is global across the supplied roster. Candidate-dependent
normalization is not equivalent to globally pooled window competition.

Freeze all 2,400 policies before evaluating qualification. Select only on
development, requiring zero wrong choices both on the complete roster and
after every omission; maximize correct full, then partial, then remaining
omission choices. For qualification require all full identities, no losses
against the previous correct decisions in any scenario, and no wrong
choices, with development also passing. No default changes regardless.

## Results

Development selected raw fine-parent support, cosine ≥ .60, strict CSLS
margin > .02, minimum two groups, minimum both-sided coverage 2/24, and
strict reciprocal work margin > 0. 1,510/2,400 policies satisfy the
zero-wrong development constraint. The chosen policy remains a failed
research diagnostic, not promoted.

| Metric | Development: prior → hierarchical | Qualification: prior → hierarchical |
| --- | ---: | ---: |
| Full correct (4) | 2 → 2 | 4 → 0 |
| Partial/short correct (12) | 5 → 1 | 3 → 1 |
| Wrong witness choices (48 wrong cells) | 8 → 0 | 8 → 2 |
| Omitted-roster remaining correct (96) | 42 → 18 | 42 → 6 |
| Omitted-roster wrong choices | 48 → 0 | 48 → 12 |
| Omitted orphan incorrectly accepted (32) | 12 → 0 | 13 → 4 |

Both splits contain 576 unique untruncated vectors, 1,152 total.
The development gate fails (4 lost prior correct choices, 24 lost valid
choices under omission); frozen qualification also fails (7 lost prior
correct choices, 42 lost valid choices under omission). The latter still
accepts wrong identities. No threshold was refitted on qualification.

The stringent ranking improves abstention but must recover partial/short
identities without allowing added wrong selections. Next: compare globally
pooled window competition and explicit null candidates against pair-local
scores, calibrate short/partial coverage separately, replace sampled identity
proxies with independently annotated natural overlap/omission evidence,
and reserve completely unseen translators for a new frozen qualification.

## Reproduction (free local compute)

No source text, embeddings, model or dataset uploads are committed. The
prepared text and vectors must be supplied locally from the pinned,
rights-cleared witnesses. The pinned small multilingual E5 GGUF is verified
by the existing encoder. For each split:

```sh
python tool/prepare_hierarchical_identity.py /path/to/verified-alcorpus-xml development /tmp/hier-dev > /tmp/hier-dev-audit.json
dart run tool/encode_tatoeba_retrieval.dart /tmp/hier-dev/encoding.json /path/to/e5.gguf /tmp/hier-dev/vectors.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_hierarchical_identity.py development /tmp/hier-dev > /tmp/hier-dev-receipt.json

python tool/prepare_hierarchical_identity.py /path/to/verified-alcorpus-xml qualification /tmp/hier-qual > /tmp/hier-qual-audit.json
dart run tool/encode_tatoeba_retrieval.dart /tmp/hier-qual/encoding.json /path/to/e5.gguf /tmp/hier-qual/vectors.jsonl
OPENBLAS_NUM_THREADS=1 python tool/benchmark_hierarchical_identity.py qualification /tmp/hier-qual --development-receipt /tmp/hier-dev-receipt.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_streaming_replay.py /path/to/pinned-historical-cache
PYTHONPATH=tool python -m unittest test_semantic_hierarchical_retrieval test_hierarchical_identity_receipts
```

[Development receipt](benchmarks/hierarchical-identity-development.json) ·
[Frozen qualification receipt](benchmarks/hierarchical-identity-qualification.json).
