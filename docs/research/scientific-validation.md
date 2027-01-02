# Permanent scientific validation

The [Scientific validation workflow](../../.github/workflows/scientific-validation.yml)
reuses the independent studies rather than implementing a second set of scorers.
Its public Actions run summary is the evidence dashboard; JSON, Markdown and
standalone HTML snapshots are available in the named report artifact. The
reports are associated with the exact tested Git revision and run URL, and only
explicitly selected receipts are summarized. Receipt SHA-256s and sizes make
the evidence traceable. Artifacts expire after 90 days; archive reviewed release
reports separately if permanent retention is required.

| Trigger | Required comparisons |
|---|---|
| Every ordinary PR (existing CI) | Package/Reader tests, numeric correctness, seeded property tests, receipt and review-interface unit tests |
| PR modifying the validation pipeline | Weekly suite against the actual merged PR checkout |
| Weekly (Monday 03:25 UTC) | CQP exact spans and windows, quanteda keyness and historical/multilingual feature selection, four-language scikit-learn matrix comparison, SciPy collocation opportunity tables and direct-SVD correspondence analysis, paired 100k and 1M scale |
| Monthly (2nd day, 03:35 UTC) | Weekly suite, Latin/Greek/Sanskrit grammar scorer parity, Latin reuse with Passim, Greek patristic retrieval with BM25, historical 100k and 1M scale; paired synthetic scale also at 2M tokens |
| Manual release suite / published release | Monthly suite associated with the selected revision |

The ordinary full CI and individual path-triggered/manual study workflows remain
available. The paired scale schedule has moved into this orchestrator to avoid
two scheduled runs for the same study. Manual release mode does not publish or
approve a release: run it before release promotion; the published-release event
provides a post-publication verification if GitHub emits that event. A successful
report is not a substitute for signed device checks or independent peer review.

The protocol fails on unexpected skipped/failed required jobs, absent or
duplicate receipts, invalid JSON, failed comparisons, wrong paired-scale commit
or changed baseline/candidate digests. A report marks intentionally skipped
monthly studies as not requested in a weekly run. The individual reference
workflows continue to enforce their frozen input/tool revisions and validation.
Timing changes remain advisory; a scientific claim requires comparable
environments and repeated measures. The stable baseline is explicit and should
only be moved in a separately reviewed change.

## Reproducible local checks

```sh
PYTHONPATH=tool python -B -m unittest tool/test_scientific_validation_report.py \
  tool/test_scientific_blind_reviewer.py -v
dart test packages/folio_core/test/scientific_statistics_properties_test.dart
```

The 512 generated 2×2 tables exercise an independent entropy-based likelihood
identity, zero margins, count and denominator preservation, reversal of signed
G² and log ratio, and exclusion of one candidate without changing denominators
or another candidate's statistic. The seed is fixed; a failing case includes
its input counts. These are synthetic mathematical checks, not research data.

The context-collocation differential additionally exports 518 generated/edge
contingency tables and two rows from a production overlap fixture and checks
signed G² against SciPy's likelihood-ratio statistic (absolute tolerance 1e-9).
The recurring report requires the observation digest and the complete receipt,
as well as the four-language scikit-learn receipt for raw, per-10k and TF-IDF
matrices. Missing evidence is a failed lane, even when a sibling check passes.
The context-model default fixes inconsistent margins rather than selecting a
ranking hyperparameter from a held-out sample. The comparison validates the
specified arithmetic and fixture geometry, not relevance or significance.

The correspondence-analysis differential uses direct SciPy singular value
decomposition rather than CrispFolio's Gram/Jacobi decomposition. It checks
57 cases (48 deterministic generated matrices, eight edge cases, and a
production scoped part-frequency fixture). Nonnegative population and selected
labels must agree; eigenvalues and total inertia use absolute tolerance 1e-8,
explained percentages 1e-6, and weighted singular equations and truncated
residual reconstruction 1e-7. Reconstruction is compared only when the
truncation does not split a repeated eigenspace; sign changes and rotations
within tied eigenspaces are legitimate. The report requires the receipt and
observations digest. This establishes arithmetic and the stipulated fixture
geometry, not the interpretive validity of a particular linguistic CA plot.

## Local human review interface

The existing Latin and Greek scripts generate hash-bound, shuffled ID panels and
blank judgment templates. The new form can use either an ID-only packet (read
the passages from the frozen source) or a licensed local text-bearing packet.
The form runs offline, shows one pair at a time, requires a label and evidence
reason, supports uncertain and incomplete cases, and can export/resume scorer-
compatible JSON. Never share ratings between the two independent readers.

```sh
python tool/scientific_blind_reviewer.py review/blind-panel-with-text.json review.html
# Or use a blank adjudication subset produced by the scorer:
python tool/scientific_blind_reviewer.py review/blind-panel-with-text.json adjudicate.html \
  --template results/adjudicator-template.json
```

Open the generated file locally, enter a distinct pseudonymous reviewer ID,
review and export frequently. The form does not retain data when closed. Import
only your own exported JSON to resume. The existing study scorer remains the
authority for panel binding, independent reader identity, agreement, unresolved
judgments and precision bounds. The form does not infer a label. Text-bearing
packets and human judgments are private and must not be committed or uploaded
as automated artifacts. Only approved aggregate, anonymized adjudication
receipts may later be published. See [Latin protocol](study19-adjudication.md)
and [Greek protocol](study19-pta-holdout.md).

## Interpretation and outstanding work

The report separates exact numerical parity, candidate counts, known-positive
recall and speed. It reports human precision as unavailable; it never equates
retrieval selectivity with accuracy. It does not show missing/untested lanes as
passed. The existing morphology comparison is scorer parity using pinned Stanza
predictions, not a head-to-head independent quality claim. UDPipe, citation detection, authored-relevance adjudication, broader language sampling,
specialist Reader export receipts, directed context networks, historical context
window validation and real mobile/web
performance need their own preregistered checks. No new defaults are chosen
from synthetic tests or a single held-out panel. Add lanes to the explicit
report contract only once their expected artifacts and failure semantics are
known, with negative tests for missing, stale and incorrect evidence.
