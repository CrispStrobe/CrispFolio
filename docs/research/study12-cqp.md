# STUDY-12: CWB/CQP historical query parity pilot

**Status: first independent run passed 14/14 exact-span cases (2027-01-01).**
The [GitHub Actions run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53176211043)
installed the pinned RcppCWB source, verified both input streams, executed both
engines, and reported `14/14 exact-span cases passed`.
The [reference artifact](https://github.com/CrispStrobe/CrispFolio/actions/runs/53176211043/artifacts/18416591225)
contains both engines' spans and the comparison receipt (ZIP SHA-256:
`c3658aa845ef6a5d19063a5c0f7fd34131f6822e5e8da771f52bea907a2af1f8`).
The successful run used commit `1b7ad3c2155a30c5d46b5fad7962801d48a9fda9`.

This pilot compares the production CrispFolio corpus query evaluator with the
Corpus Workbench (CWB) CQP engine, accessed through the independently maintained
[RcppCWB](https://github.com/PolMine/RcppCWB) R bindings. It uses version 0.6.11,
source revision `482694a85bd7fc882880bf36c6218b6f0257e651` (GPL-3), installed
only in the research workflow, outside the application.

## Extended protocol — 22/22 exact-span cases passed

The full mode verifies the original source and small-sample pins, then freezes
all eligible released sentences: Latin LLCT (803 passages, 17,112 words) and
Ancient Greek PTNK (405 passages, 10,187 words), with separate SHA-256 pins.
It adds four query cases per language: POS disjunction, three-token sequence
with alternation, morphology alternation, and a labelled adjective/noun case
agreement constraint. CWB indexes the Case feature as a separate positional
attribute, independently derived from raw UD FEATS. The prior 14-case result above is unchanged. The first expanded reference run
[passed 20/22](https://github.com/CrispStrobe/CrispFolio/actions/runs/53179295651):
both POS-predicate disjunction cases failed with no CrispFolio hits (2,458 Latin
and 1,605 Greek expected). The query parser now compiles explicit token-level
disjunction into existing NFA alternation; the same cases are retained for
retesting without changing the external expectations. The [corrected run](https://github.com/CrispStrobe/CrispFolio/actions/runs/53179913741)
at `bf0a83f80f4926853c5a6e0d8464b362beee6488` passed **22/22 exact-span cases**
on 27,299 basic historical tokens (1,208 passages). The [extended receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53179913741/artifacts/18418350380)
ZIP digest is `sha256:6c700fa7466f11529b59dbd7f2e86ef4b4a8b55fb84333466cba166e4fb4fbd8`.

## Inputs and comparison

Reuse the frozen gold UD 2.17 test samples and selection protocol from
[study12-ud.json](study12-ud.json): Latin LLCT (32 passages, 1,027 words) and
Ancient Greek PTNK (32 passages, 863 words), both CC-BY-SA-4.0. Resolve the
original licensed releases at their pinned revisions and verify both source
and sample sizes/identifiers and SHA-256 digests. The samples are not bundled.

Python writes CWB's vertical format directly from the gold CoNLL-U columns.
Dart imports the same frozen CoNLL-U through the normal Pack importer.
Both drivers verify the complete word, UPOS, FEATS and sentence-position
streams before running queries. A gold sentence is one CrispFolio passage
(`within p`) and one CWB XML sentence region (`within s`).

Seven fixed queries per language cover POS, regex morphology, three
bounded adjacent POS sequences, and a zero-hit negative. For morphology,
CQP's full-attribute regex is wrapped with `.*` to match CrispFolio's
substring semantics. Each backend exports zero-based, half-open absolute
token spans with the original sentence ID. The comparator evaluates the
entire multiset of spans, not just totals; missing/extra results and equal
counts at different positions fail. An empty successful query is distinct
from a missing or unexecuted case.

This measures query semantics given gold tokenization and annotation. It is
not evidence of NLP annotation accuracy, broad CQP-language compatibility,
or historical-corpus coverage beyond these two small convenience samples.
It excludes dependency joins, flexible-length overlaps, and normalized lemma
queries, which need separately specified equivalence protocols.

## Reproduction

Run the [CQP reference workflow](../../.github/workflows/study12-cqp.yml) or,
with Python, Dart, R, RcppCWB and jsonlite installed as in that workflow:

```sh
dart pub get
python3 tool/study12_cqp.py prepare study12-cqp-output --full
dart run tool/study12_cqp_observations.dart study12-cqp-output
Rscript tool/study12_cqp_reference.R study12-cqp-output
python3 tool/study12_cqp.py compare study12-cqp-output
```

The generated `receipt.json` includes the source and sample pins, tool
revision, queries and per-case agreement, including any differing positions.
Raw text and CWB indexes are not uploaded.
