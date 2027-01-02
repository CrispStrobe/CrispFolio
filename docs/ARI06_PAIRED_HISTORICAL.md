# ARI-06: paired block transfer to historical Arabic–Latin witnesses (2026-12-30)

**Research only. Neither candidate qualified; keep the existing reciprocal/reader
path unchanged.** Exact additions matter: a constant total count of wrong links
can hide a swapped error, and improved aggregate recall is insufficient.

## Independent historical reference cohorts

Source XML is pinned to the edition registry (`tool/alcorpus_works.json` and
`prepare_alcorpus_paragraph_splits.REVISION`); every downloaded witness's SHA-256
and explicit CC BY-SA 4.0 licence must match. The source audits identify the
specific witnesses, verified headings/opening topics, anomalous numbering,
excluded non-corresponding matter and structural reference edges. These are
edition-level structural proxies, independently checked against printed
headings and topics before any scoring, not manually annotated word/span gold.
No protected edition text, vectors, or weights are copied to GitHub by this
experiment. Inference receives ordered units and vectors only, not references.

First untouched cohort (33 aligned structural units):

- Albumasar, *Great Conjunctions*, tract II: 8.
- Avicenna, *De actionibus et passionibus qualitatum primarum*, part I: 9.
- Al-Ghazālī, *Maqāṣid*, metaphysics: 8.
- Aristotle, *Parts of Animals*, book XIII: 8.

Second untouched cohort (27 aligned structural units):

- Avicenna, *De caelo*: 10.
- Albucasis, *Chirurgia*, part I: 12.
- Ibn Tumart, *De unione Dei*: 5.

The second cohort was selected and audited before its embeddings were scored;
the first failed cohort was explicitly reclassified as examined development.
Up to four distributed non-overlapping 32-word windows per unit in the raw
and normalized views; sampling does not establish full-span coverage. The
first and second cohorts use 306 and 267 unique actual windows, respectively,
zero encoder truncations, and the same pinned multilingual E5-small GGUF
SHA-256 `0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8`.
Synthetic boundary perturbations are independent scenarios, not additional
historical works; directed cross-work cases test entirely absent correspondences.

## Policy and results

First candidate: enumerate contiguous 1:1, 1:2, 2:1 blocks (never a 2:2
Cartesian product), require common near ordered anchors, full-pool strict
outside competition and distinct directional member votes in both views.
Abstain on overlapping maximal candidates. Preserve the baseline; test both
raw and strict-consensus extensions, without silently treating existing baseline
errors as new errors. Select on 17 previously examined verse panels only,
including omissions, merges, permutations and cross-panel negatives. Of 216
policies, 182 were safe against raw on this development set; stacking on prior
strict consensus did not yield a safe incremental policy. Freeze the raw
candidate on the development receipt before evaluating the first new cohort.

Second candidate: additionally require the *same* globally reciprocal exact
window pairs in raw and normalized full pools, bilateral distinct coverage
on every constituent edge, and monotone window order. Independently search
192 policies and a predeclared six-policy conservative subset (closed gap,
touching an accepted split anchor, two votes capped by member length, 50%
coverage). Refit only against 17 earlier verse panels and the four now-examined
historical panels. Freeze primary and conservative selections before scoring
three different historical works. The conservative subset selected no extension.

| Stage | Scenarios | Gold edges | Baseline correct | Candidate correct | Baseline wrong | Candidate wrong | New correct | New wrong | Lost correct |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| First development | 544 | 1370 | 631 | 657 | 1037 | 1037 | 26 | 0 | 0 |
| First historical qualification | 76 | 380 | 321 | 337 | 58 | 67 | 16 | 9 | 0 |
| Exact-pair development | 620 | 1750 | 952 | 980 | 1095 | 1095 | 28 | 0 | 0 |
| Exact-pair historical confirmation | 54 | 314 | 209 | 213 | 42 | 45 | 4 | 3 | 0 |
| Conservative confirmation (no-op) | 54 | 314 | 209 | 209 | 42 | 42 | 0 | 0 | 0 |

Split/merge constituent recall: first development 193→214/694; qualification
33→45/66; exact-pair development 226→252/760; independent confirmation
20→22/52. On confirmation, false additions occur for De caelo both-staggered
and source-merge/target-omission, and Ibn Tumart source-terminal-omission.
No threshold retuning on this confirmation, no new reader links, and no claim
of error-free alignment. Exact per-case deltas and policy freezes are in the
receipts. Future work should examine independently evidenced omissions,
section-level bilingual anchor evidence, and genuine non-synthetic editorial
boundary gold before selecting another policy on development and confirming
on an entirely new cohort.

## Reproduction

Use the existing pinned encoder and prior clause-boundary caches (see the
existing ARI-06 benchmark tools); local NumPy/SciPy for diagnostics. Source
texts/encoding caches remain local. `SOURCE_XML` contains exact registry
files named `<work>.<lang>.xml`. `PRIOR` contains the existing dev/fresh verse
caches. `ENCODER` and `MODEL` refer to the local pinned encoder and GGUF.

```sh
python tool/prepare_paired_historical_panels.py "$SOURCE_XML" historical-fresh > first-audit.json
cmp first-audit.json docs/benchmarks/paired-historical-source-audit.json
python tool/prepare_paired_historical_confirmation.py "$SOURCE_XML" historical-confirmation > second-audit.json
cmp second-audit.json docs/benchmarks/paired-historical-confirmation-source-audit.json
"$ENCODER" historical-fresh/encoding.json "$MODEL" historical-fresh/vectors.jsonl
"$ENCODER" historical-confirmation/encoding.json "$MODEL" historical-confirmation/vectors.jsonl
python tool/benchmark_paired_historical.py development "$PRIOR" > first-dev.json
python tool/benchmark_paired_historical.py qualification historical-fresh \
  --development-receipt first-dev.json \
  --development-sha256 6d652c76915900274f513142ccda6e708ef6351aae776211e5046fce246e5926 > first-result.json
python tool/benchmark_paired_historical_confirmation.py development "$PRIOR" \
  --examined-historical historical-fresh > second-dev.json
python tool/benchmark_paired_historical_confirmation.py confirmation historical-confirmation \
  --development-receipt second-dev.json \
  --development-sha256 562422d75dd2173ee1e849e64140d8639da46d2a1701a40874459d3440c9897a > second-result.json
python -m unittest discover -s tool -p 'test_semantic*.py'
python -m unittest discover -s tool -p 'test_normalization_consensus.py'
```

Both source-preparation manifests, unit files and source audits were reproduced
byte-identically; 52 local model-free regression tests pass. No hosted CI or
HF jobs are necessary for these standalone research tools and receipts.
All four development/qualification/confirmation receipts also reproduced
byte-identically with the final code and the pinned local vectors.
