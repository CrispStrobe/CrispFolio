# Preregistered Greek patristic holdout (v1)

This panel is independent of the Latin epic benchmark used for STUDY-13/18.
The input is the Berlin-Brandenburg Academy's [Patristic Text Archive](https://pta.bbaw.de),
[data repository](https://github.com/PatristicTextArchive/pta_data), pinned at
`524eb9763b1181bc9f14edf52943bfe2f7a43aed`. The PTA documents individual
Creative Commons licences in TEI headers. The panel is not a benchmark of
existing citation annotations or an assertion that the sampled texts contain
known positive pairs.

## Frozen before ranking

- Use original Greek edition files matching `data/pta*/pta*/*.pta-grc1.xml`,
  with an explicit single attributed author key matching the directory and
  an explicit CC0, CC BY or CC BY-SA 3.0/4.0 licence from the allowlist. Reject
  missing/ambiguous licences, translations, alternate editions, and documents
  without an explicit ancient Greek edition.
- Extract the visible editorial reading only, dropping notes, references,
  apparatus alternatives, and display headings. Retain the lemma of an
  apparatus and the original/sic reading of a choice where available. Ignore
  markup attributes (including any citation targets). Use NFC Unicode
  letter/mark tokens; retain accents in the local evidence. This segmented
  reading is an evaluation derivative, not a diplomatic edition.
- Fixed non-overlapping 36-token windows in each eligible work, discarding
  the final incomplete window. Require at least 60 full windows per candidate
  work. Order attributed authors by SHA-256 priority over protocol, source
  revision and author key; choose the first 12. First six form the source
  cohort; next six form the query cohort. Choose one work per author by
  fixed SHA priority. Select 60 source windows per source author and four
  query windows per query author by independent deterministic SHA priorities.
  Source corpus: 360 windows; query panel: 24 windows. Do not reduce the
  counts or change eligibility after looking at retrieval outputs; if the
  preregistered cohort cannot be constructed, report failure.
- The resulting work and window manifest records the chosen source path,
  individual licence, credits, raw XML SHA-256, token extent and token-list
  digest. The new cohort is attributed-author and work-disjoint between source
  and query groups and independent of the four Latin epic authors; anonymous
  or misattributed historical authorship and common formulae may still create
  shared wording. This is not a claim about a hidden model training corpus.

## Fixed methods and review

All methods receive the same source and query windows and a maximum ten
results per query with deterministic ID tie-breaking:

1. Internal Tesserae-inspired scorer, no lexical exclusions.
2. Same scorer, legacy top-10 frequency exclusions.
3. Same scorer, existing Greek preset v1 (exact terms verified).
4. Same scorer, exclude anchors found in more than 10% of source passages
   **within each source work**.
5. Independent Python BM25, k1=1.2, b=0.75, binary query term frequency,
   Unicode casefold/NFD/mark stripping.

The four anchor variants use at least two shared terms, no sound bonus or
concept bridge. The ranking is not an external Tesserae run. BM25 is an
independent lexical baseline, not a human annotation method. The receipt
records the number of eligible candidates per query, not raw text or
corpus-derived anchor lists.

Pool the distinct returned pairs. Two independent Greek-reading reviewers,
blinded to method, rank and score, judge each as relevant (evidence of specific
verbal reuse or a plausible textually supported allusion), not relevant
(generic thematic or grammatical similarity alone, shared formula without
specific reuse evidence), or uncertain, with a reason. A third reviewer
adjudicates only double-reviewed conflicts. Unsubmitted and unresolved pairs
must not be treated as negatives. Report agreement, coverage, bounded
precision and relevant pairs per budget slot. Do not claim recall or MAP:
there is no exhaustive relevance inventory for this panel. Do not choose
global defaults based on results from this one panel.

The workflow uploads an ID-only blinded panel and template separately from the
non-blinded ranking receipt; it does not upload extracted text. To reconstruct
a private review packet, check out the exact PTA revision locally, run
`python tool/study19_pta_holdout.py prepare PTA_CHECKOUT PANEL_DIR`, verify the
recorded manifest, copy the ranking receipt to PANEL_DIR, then run
`python tool/study19_pta_holdout.py evidence PANEL_DIR review-packet.json`.
The packet includes text, individual licence, attribution and pinned source URL.
The adjudication scorer reuses the established independent-review contract:
`python tool/study19_pta_holdout.py score PANEL_DIR first.json second.json --adjudicator third.json`.
Do not submit constructed labels as actual human reviews.
