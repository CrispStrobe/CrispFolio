# STUDY-13: Independent Latin epic text-reuse retrieval

**Status: calibrated comparison completed on 2027-01-01.** The
[confirmatory run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53181624301)
on `296ac2b953572e6b7d832e47324a9015926a1072` passed all four synthetic
duplicate controls, then evaluated a fresh, disjoint block of 64 query IDs.
Its [receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53181624301/artifacts/18418667820)
has ZIP SHA-256 `7e4cea17902486ba4cdd9cc935668eb450eb55612906514bc0674bd99e37646c`.

| Engine | Retrieved known / 138 | Micro Recall@10 | Known nDCG@10 | Queries returning candidates | Unjudged returned |
|---|---:|---:|---:|---:|---:|
| CrispFolio lexical | 4 / 138 | 0.0290 | 0.0469 | 7 / 64 | 4 |
| Calibrated Passim | 2 / 138 | 0.0145 | 0.0252 | 11 / 64 | 17 |

Both engines have very low known-positive recall for these scholarly
intertextual associations. No general method-superiority claim is supported.
The disjoint query block is not work-level independence (both pilots use the
same source corpus and query author). No gold negatives were supplied.

## Exploratory run with failed positive control

The initial 12-character-shingle configuration produced the following numbers. The [CI run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53178805966)
on `6df56cc9aeb564dfbb6f85019572cb359993716a` produced the [archived receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53178805966/artifacts/18417131814).

| Engine | Retrieved known / 133 | Micro Recall@10 | Known nDCG@10 | Queries returning candidates |
|---|---:|---:|---:|---:|
| CrispFolio lexical | 4 / 133 | 0.0301 | 0.0369 | 7 / 64 |
| Passim | 0 / 133 | 0.0000 | 0.0000 | 0 / 64 |

The external zero must **not** be treated as a validated comparison.
The [short duplicate control failed](https://github.com/CrispStrobe/CrispFolio/actions/runs/53181025118):
the actual Spark alignment part files were empty for both inputs. In a separate
probe of the pinned upstream `getPostings` and `vitSrc` functions, n=12 yielded
no extent for an 85-character exact duplicate; n=6 yielded extents for
short synthetic texts (including Latin). This motivates a new configuration
based only on synthetic controls. The first 64 queries remain exploratory;
the next 64 IDs are now reserved for the new comparison, with the same source
corpus and unchanged review budget. No claim of work-level independence is made.

## Independent judgments

Use [PoetryMTEB Latin Epic Intertextuality Retrieval](https://huggingface.co/datasets/PoetryMTEB/LatinEpicIntertextualityRetrieval)
(v1.0.0, CC BY 4.0) at revision `27f4fb7a1485f2fd6dffb5f3a2d529b0fc799e95`.
The original scholarly gold is Burns, Brofos, Li, Chaudhuri and Dexter
(2021), [Profiling of Intertextuality in Latin Literature Using Word
Embeddings](https://aclanthology.org/2021.naacl-main.389/). All three
Parquet files (39,675 candidate verses in four epics, 482 query passages
from Valerius Flaccus, 978 known-relevant verse judgments) must match
the publisher's SHA-256 checksums. Original texts are not committed.

Select query IDs 64–127 (zero-indexed) by SHA-256 order, independently of
judgments and query text, excluding the first 64 inspected in the exploratory
pilot. No training or threshold adjustment on these newly selected labels. Retain the entire set of candidate verses; no
gold-dependent distractor selection.

## Fixed review budget

- CrispFolio: normal production ReuseIndex in verbatim mode, surface and
  character channels, minimum three aligned tokens; group candidate
  verses by author and book for indexing. Require an alignment to be
  contained in one candidate verse before limiting each scan. Deduplicate
  the two channels by maximum score. The scan cap is 200 per query/channel.
- Passim 2.0.1: actual independent alignment engine at commit
  `878ccb3c396e814cf5110d1575ab823c21fa74c9` with Spark 4.0.1. Supply each
  query and candidate verse as separate documents; restrict pairing to
  query-source. Fix character n=6 (from synthetic short-text calibration), minimum two shingle matches, minimum
  alignment 18 characters and maximum document frequency 200 before
  evaluation. Rank by maximum number of matching aligned characters.
- Rank up to ten unique candidate IDs per query for each engine; resolve
  score ties by candidate ID. Verify result IDs, completion marker and
  Passim bounds, and require all four separate synthetic duplicate-text controls to pass before running the historical comparison. Report per-query retrieved known positives, micro and
  macro Recall@10, hit rate and known-positive nDCG@10.

This is a positive-only, line-level retrieval pilot, not complete
adjudication of all possible pairs. Unknown candidates are explicitly
unjudged, not hard negatives or false positives; nDCG only credits known
positives. Literary intertextuality is not necessarily word-for-word
reuse or evidence of direction of borrowing. No gold token offsets
are available; no span IoU, cross-language, semantic-vector or
attribution accuracy claim is made. Neither engine is optimized for
this benchmark. Full-dataset evaluation and independent negative
judgments remain future extensions.

## Reproduction

Run [.github/workflows/study13-epic-retrieval.yml](../../.github/workflows/study13-epic-retrieval.yml).
All methods, source pins, and query/source IDs are recorded by
`tool/study13_epic_retrieval.py`. The output receipt contains rankings,
known-positive counts and missed IDs, not copied corpus text.
