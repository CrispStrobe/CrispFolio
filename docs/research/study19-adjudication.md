# STUDY-19: Blinded historical retrieval judgments

The Latin epic benchmark has positive-only scholarly qrels. An unlisted pair is
not necessarily a false positive, and a high hit rate is not evidence of high
precision. This protocol adds a **human** pooled judgment layer without changing
the existing frozen query set, models, candidate ranks or review budget.

## Freeze and blind

Take the actual `anchor-receipt.json` produced by the independent STUDY-13/18
workflow. Run:

```sh
python tool/study19_blind_review.py prepare anchor-receipt.json review
```

The panel is the union of each method's returned pairs, at the same ten-result
budget on the same 64 queries. Each pair is reviewed exactly once by each person,
even if several methods returned it. The panel ID binds all six original ranked
lists and the immutable dataset revision. The packet shows only opaque pair IDs
and query/source references, in deterministic hash order; no methods, ranks,
scores, or published gold judgments are shown.

The historical run 53191413909 yields **498** distinct pairs, or 996 independent
first-pass judgments before adjudication. This is a workload estimate, not
judgment coverage. Do not select or tune a retrieval default from this panel.

For a local text-bearing reviewer packet, install the pinned Parquet dependency
used by the existing workflow (`pyarrow==20.0.0`) and run:

```sh
python tool/study19_blind_review.py prepare anchor-receipt.json review \
  --evidence-cache review-data
```

The optional evidence command downloads and verifies the frozen corpus and
query files from PoetryMTEB/LatinEpicIntertextualityRetrieval, revision
`27f4fb7a1485f2fd6dffb5f3a2d529b0fc799e95`, CC BY 4.0; it never loads qrels.
Do not commit or archive the local text-bearing packet. CI publishes only the
reference-ID packet and the blank template separately from the benchmark receipt.

## Two independent readers and a third adjudicator

Use two qualified readers of historical Latin, working independently and
without knowledge of the retrieval engines, rankings, scholarly qrels, or the
other reviewer's labels. Give both the identical evidence and rubric:

- `relevant`: a meaningful lexical, phrase-level or semantic textual parallel
  plausibly useful to a scholar studying intertextuality.
- `not_relevant`: no meaningful parallel in the supplied evidence; a shared
  common word or generic formula alone is insufficient.
- `uncertain`: evidence is ambiguous, depends on more edition/context
  information, or the reviewer cannot confidently decide. Never force a binary
  answer.

Require a short evidence-based reason for each submitted judgment. If broader
context is consulted, record the source and context in the reason and apply
the same access policy to both readers. This is a relevance judgment, not a
claim of authorial intent, attribution or historical dependence.

Each reader copies the template to a separate private JSON file, enters a
distinct reviewer identifier, and fills in `label` and `reason` for each
pair. Leave unfinished labels null. Do not reveal whether a pair is in the
original scholarly qrels.

```sh
python tool/study19_blind_review.py score anchor-receipt.json \
  reader-a.json reader-b.json results
```

The scorer accepts agreed binary labels; any disagreement or uncertain double
review needs a third, distinct adjudicator. Provide that reader with the
conflicting pair IDs, original evidence and the two reasons. Use
`results/adjudicator-template.json` for these pairs, then rerun the scorer
with `--adjudicator adjudicator.json`. An unreviewed pair cannot be resolved
by the adjudicator as a shortcut. Keep uncertainty when evidence remains
insufficient.

## Interpret results

Report double-review coverage, binary inter-reader agreement and Cohen's kappa
(with undefined cases explicitly null), remaining conflicts and each method's
adjudicated/returned counts. The precision among adjudicated results is a
**judged-subset** value and may be biased by incomplete review. Complete
returned-result precision is null until all of that method's results are
resolved. Lower/upper precision bounds treat unresolved pairs as potentially
negative/positive, not established false positives. Results per fixed
review-budget slot distinguish abstention from a wrong result.

This is pooled precision evidence for the frozen returned pairs, not exhaustive
relevance annotation or corpus-wide recall. New methods or changed rankings
require a new panel. Retain the original known-positive recall report
separately. Do not insert model-supplied labels in place of independent human
judgments. The repository currently ships no human annotation files or
adjudicated historical precision numbers.
