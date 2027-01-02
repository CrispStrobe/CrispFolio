# What has been checked?

A software comparison asks whether two implementations agree on specified inputs. A research evaluation asks how well a method answers a question on relevant material. The [validation report](research/validation-report.md) records the protocols, revisions and limits of the January 2027 studies.

| Evidence | Result in the cited run | Scope of the claim |
|---|---|---|
| [CQP spans](research/study12-cqp.md) | 22 of 22 expanded cases agreed | Specified queries on pretokenized Latin and Greek data |
| [Keyness](research/study12-keyness.md) | 54 finite comparisons with quanteda, two unsupported zero-margin cases | Formula agreement for constructed tables |
| [UD scoring](research/study12-ud.md) | 69 checks against the reference scorer and feature counts | Agreement in scoring. Tagger quality still depends on corpus and checkpoint. |
| [Latin epic parallels](research/study13-epic-retrieval.md) | CrispFolio lexical retrieval recovered 4 of 138 known pairs at rank 10, calibrated Passim 2 of 138 | Both missed most known positives. Unjudged pairs cannot be treated as negatives. |
| [Historical scale](research/study14-historical-scale.md) | Counts and restart checks on 100,019 and 1,000,030 basic tokens | A measurement on specific treebanks, hardware and operations |

## A check you can repeat

Run [the small Latin recipe](RESEARCH.md#try-a-complete-study). In the documentation check using CrispFolio 0.3.0+3, `folio research --recipe=@docs/research/study.json --format=verify` returned 12 passed out of 12. Inspect the checks table if a result changes. Check IDs, inputs, annotation conventions and version before changing any expectation.

For a new corpus, report the script, period, genre, tokenization and training overlap where known. With OCR, count missed lines separately from character errors. With word alignment, inspect omissions and many-to-one links. The [alignment benchmarks](ALIGNMENT_BENCHMARKS.md), [OCR benchmarks](OCR_BENCHMARK.md) and [model guide](MODELS.md) document different tasks and metrics.
