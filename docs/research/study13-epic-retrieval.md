# STUDY-13: Independent Latin epic text-reuse retrieval

**Status: first reference run completed on 2027-01-01.** The [CI run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53178805966)
on `6df56cc9aeb564dfbb6f85019572cb359993716a` produced the [archived receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53178805966/artifacts/18417131814).

| Engine | Retrieved known / 133 | Micro Recall@10 | Known nDCG@10 | Queries returning candidates |
|---|---:|---:|---:|---:|
| CrispFolio lexical | 4 / 133 | 0.0301 | 0.0369 | 7 / 64 |
| Passim | 0 / 133 | 0.0000 | 0.0000 | 0 / 64 |

These very low recalls show that the fixed lexical recipes are inadequate for
this literary allusion retrieval task; they do not establish superiority.
The first run produced no Passim candidates at all. The runner now includes an
independent duplicate-text positive execution control under the identical
parameters, in a separate input corpus, without tuning on these gold labels.

## Independent judgments

Use [PoetryMTEB Latin Epic Intertextuality Retrieval](https://huggingface.co/datasets/PoetryMTEB/LatinEpicIntertextualityRetrieval)
(v1.0.0, CC BY 4.0) at revision `27f4fb7a1485f2fd6dffb5f3a2d529b0fc799e95`.
The original scholarly gold is Burns, Brofos, Li, Chaudhuri and Dexter
(2021), [Profiling of Intertextuality in Latin Literature Using Word
Embeddings](https://aclanthology.org/2021.naacl-main.389/). All three
Parquet files (39,675 candidate verses in four epics, 482 query passages
from Valerius Flaccus, 978 known-relevant verse judgments) must match
the publisher's SHA-256 checksums. Original texts are not committed.

Select the first 64 query IDs by SHA-256 order, independently of the
judgments, query text and outputs. No training or threshold adjustment
on the selected labels. Retain the entire set of candidate verses; no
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
  query-source. Fix character n=12, minimum two shingle matches, minimum
  alignment 18 characters and maximum document frequency 200 before
  evaluation. Rank by maximum number of matching aligned characters.
- Rank up to ten unique candidate IDs per query for each engine; resolve
  score ties by candidate ID. Verify result IDs, completion marker and
  Passim bounds, and require a positive duplicate-text execution control. Report per-query retrieved known positives, micro and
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
