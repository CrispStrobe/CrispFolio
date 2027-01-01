# CrispFolio independent validation report — 2027-01-01

Version 0.1.0; research snapshot, not an application release certification.

This report distinguishes **executed independent comparisons**, **constructed
regression fixtures**, and **unfinished evaluation**. The first question is
whether the implementation gives the same answer as an external reference
under a defined protocol. That must not be conflated with accuracy on
unseen historical data, authorial attribution, or general model quality.

## Evidence register

| Study | Evidence and result | Reference run / source | Scope |
|---|---|---|---|
| STUDY-08–11 | Regression tests for CLI/Reader parity, provenance, UD alignment and text-reuse ranking/overlap | [roadmap](../../PLAN.md), [history](../HISTORY.md) | Software correctness, not corpus-wide empirical accuracy |
| STUDY-12 CQP | Initial 14/14 exact-span cases; expanded 22/22 after fixing token-predicate disjunction | [initial run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53176211043), [expanded run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53179913741), [receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53179913741/artifacts/18418350380), [PR #459](https://github.com/CrispStrobe/CrispFolio/pull/459) | 27,299 pretokenized gold words, 1,208 passages in UD Latin LLCT and Greek PTNK; fixed query semantics |
| STUDY-12 quanteda | 54 finite external comparisons and two explicitly unsupported zero-margin cases | [run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53164398563), [receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53164398563/artifacts/18412180779), [protocol](study12-keyness.md) | Constructed contingency tables; independent formula evaluation, not natural distribution validity |
| STUDY-12 Stanza | 69/69 checks against the official CoNLL-2018 scorer and independent feature counts | [Latin/Sanskrit run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53158656015), [Greek run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53163903071), [protocol](study12-ud.md) | Small pinned pretokenized cross-treebank pilots; agreement of scoring, not high tagger accuracy |
| STUDY-13 lexical / Passim | Preliminary 4 / 133 and 0 / 133 known relevant verses at a ten-verse budget; external positive control failed | [run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53178805966), [receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53178805966/artifacts/18417131814), [PR #460](https://github.com/CrispStrobe/CrispFolio/pull/460) | Positive-only scholarly intertext retrieval, 64 fixed queries and 39,675 candidate verses; no validated negatives |
| STUDY-14 historical scale | 100,019 and 1,000,030 actual basic tokens, independent hit counts and cancel/restart parity passed | [run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53179594184), [receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53179594184/artifacts/18417941208), [PR #461](https://github.com/CrispStrobe/CrispFolio/pull/461) | Five licensed historical treebanks; distinct source-file packs, not a proof of bibliographic independence |

Artifacts are subject to GitHub Actions retention. The protocols, pinned
source identifiers, code revisions and observed values are recorded in the
repository so the runs can be reproduced even after artifacts expire.
A successful CI workflow records an executed study, not a claim that the
associated code has already been merged into the release branch.

## Grammar: distinguish scorer agreement from model accuracy

The 23 checks per language establish agreement on the evaluation accounting
under forced pretokenization. Actual Stanza accuracies on the released gold
samples were considerably lower, especially for Sanskrit UFAL with the Vedic
model. These are cross-treebank results, not estimates of generic-language
accuracy.

| Gold / model | Words | UPOS | Lemma | Morph feature micro-F1 | UAS | LAS |
|---|---:|---:|---:|---:|---:|---:|
| Latin LLCT / ITTB | 1,027 | 80.14% | 72.54% | 69.88% | 58.03% | 45.28% |
| Sanskrit UFAL / Vedic | 143 | 10.49% | 12.59% | 19.31% | 16.78% | 6.29% |
| Ancient Greek PTNK / Perseus | 863 | 87.02% | 87.95% | 79.45% | 70.57% | 56.89% |

Source: [grammar protocol and receipts](study12-ud.md). Do not report the
constructed CC0 Latin/Greek benchmark as a held-out historical evaluation;
[PR #457](https://github.com/CrispStrobe/CrispFolio/pull/457) explicitly
corrects this classification and closes a standalone UD provenance bypass.

## Query evaluation: external comparison found a parser defect

The first expanded CQP comparison [passed
20/22](https://github.com/CrispStrobe/CrispFolio/actions/runs/53179295651).
CrispFolio incorrectly returned no results for token-predicate OR where
the reference found 2,458 Latin and 1,605 Greek spans. The query parser
was corrected to compile predicate disjunction into the existing NFA,
with the original two failing cases retained. The corrected expanded
comparison passed 22/22, on commit
`bf0a83f80f4926853c5a6e0d8464b362beee6488`.
This covers selected exact-span POS, morphology, bounded adjacency,
three-token alternation and labelled case agreement queries, not every
CQP syntax feature or corpus.

## Historical text reuse: preliminary retrieval and failed execution control

The initial Passim pilot used independent scholarly annotations (Burns et al.,
2021, [NAACL paper](https://aclanthology.org/2021.naacl-main.389/))
from the CC BY 4.0 PoetryMTEB Latin Epic Intertextuality Retrieval packaging.
The 64 queries were selected by hash of ID before evaluation, keeping all
candidate verses. The same per-query review budget of ten was used.

| Method | Retrieved known | Micro recall | Known nDCG | Queries returning candidates |
|---|---:|---:|---:|---:|
| CrispFolio lexical | 4 / 133 | 0.0301 | 0.0369 | 7 / 64 |
| Passim 2.0.1 | 0 / 133 | 0.0000 | 0.0000 | 0 / 64 |

Commit `6df56cc9aeb564dfbb6f85019572cb359993716a`. The external zero is
**not a validated measurement**: a separate duplicate-text execution control
[failed](https://github.com/CrispStrobe/CrispFolio/actions/runs/53180123648).
Do not use the figures to compare the engines until the control passes.
No meaningful claim of method superiority follows from these low scores. Gold is positive-only;
unjudged suggestions are neither false positives nor independently
adjudicated hard negatives. The runner now rejects missing Spark part files and archives synthetic-control
outputs to diagnose the failure without changing detection thresholds or using
test labels to tune. Non-verbatim literary
allusion, semantic retrieval, and author/edition grouping need additional
protocols; use a development split and a frozen independent test split.

## Scale: genuine historical source streams

| Actual words | Distinct source-file packs | Cold / warm index (ms) | First hit p50 / p95 (ms) | Full query p50 / p95 (ms) | Verified hits | Peak RSS (MiB) |
|---:|---:|---:|---:|---:|---:|---:|
| 100,019 | 5 | 445.99 / 248.36 | 0.519 / 14.130 | 2.775 / 16.269 | 5,401 | 629.3 |
| 1,000,030 | 9 | 3,752.00 / 2,278.49 | 2.887 / 35.022 | 9.406 / 50.071 | 60,305 | 1,132.7 |

Commit `1c34048e9a07dc66142fbebec831665cf69b10a0`; both tiers independently
verified gold UPOS/FEATS counts, complete basic word and passage counts, and
mid-flight cancellation and restart parity. Fresh Dart VM per tier, nine
samples, fixed query `pos=VERB & feat.Tense=Past`. Exact source-file and
sample digests and the runner environment are recorded in each receipt.
These are one-run descriptive measurements, not guaranteed performance on
every computer or evidence of accuracy. Compare future releases only with
matching pinned corpora, environment, query, and protocol.

## Remaining scientific work

1. **Fix and pass the external-engine execution control.** Investigate
   Passim alignment output before interpreting historical retrieval metrics.
   Then use independent development and test splits for Latin allusion retrieval.
   Improve semantic/lemmatized channels and lexical recall on development data;
   rerun once on untouched gold. Add adjudicated negatives and explicit
   ambiguous/shared-source cases for FPR and attribution-sensitive reporting.
2. **Broaden query and statistical parity.** Test variable-length alignment,
   structural and dependency constraints, corpus-derived keyness and sparse
   statistics, with independent CQP/quanteda receipts. Keep unsupported
   operations separate from genuine mismatches.
3. **Cross-treebank annotation accuracy.** Larger matched and mismatched
   historical test strata, appropriate language models and official scoring,
   including raw-text segmentation and explicitly unavailable metrics.
4. **Release regressions.** Re-run frozen historical scaling workloads and
   query/citation checks with `study-diff`, separate correctness failures
   from noisy timings, and retain runner provenance.

The existing P0 validation foundations, synthetic fixtures and independent
pilots together provide a useful beginning, not a blanket claim of
scientific validation.
