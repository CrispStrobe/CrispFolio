# ARI-06: edition-pinned Arabic–Latin reader ranges

A separate reader operation uses explicit editorial references, not semantic
word alignment. The Arabic and Latin Corpus v0.4.0 (University of Würzburg,
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/),
[dataset DOI](https://doi.org/10.5281/zenodo.21065898)) is optional Tier B;
the new lookup is disabled in store builds.

## Results

All 209 immutable source files (80,540,322 bytes: 53 Arabic, 156 Latin)
were checksum-verified at HF revision
`367369bf22532f512d5437ff9c759f08babc27b6`. The bibliography controls
accepted nine intended edition pairs and rejected 674 alternative editions.
Seven exact bibliography matches and two explicitly reviewed bibliography
variants form the supported schemes. The two Abū Maʿšar translations are
distinct editions, not interchangeable translations.

| Pair | Closed reader ranges |
| --- | ---: |
| Alexander, De sensu | 58 |
| al-Fārābī, De intellectu | 30 |
| Jūzjānī, prologue | 5 |
| Averroes, De interpretatione | 68 |
| Ibn al-Jazzār, Bos edition | 17 |
| Abū Maʿšar, Great Introduction (Hermann) | 421 |
| Abū Maʿšar, Great Introduction (John) | 1,515 |
| Avicenna, De anima | 261 |
| al-Fārābī, De scientiis | 128 |
| **Total** | **2,503** |

There are 2,325 additional ranges beyond the previous 178; another 85
ambiguous intervals remain withheld. All 2,503 surviving intervals resolve
through 17 real catalogue packs (448,648 tokens) with no further rejection.
For 71 ranges, inward rounding excludes a token that straddles a boundary.
The observed and unobserved importer produce identical pack bytes.

## Guardrails

All cuts are half-open whole-token intervals. Unsupported, duplicate,
unresolved or inverted editorial boundaries abstain; no interpolation across
gaps. The reader requires the exact source and target pack digests, pinned
source revisions and matching metadata. A locally changed/enriched edition
does not inherit these coordinates. Selecting a result opens its containing
passages at the start token; the preview shows only the verified interval,
not a claim that the enclosing passages or individual words correspond.
The existing semantic thresholds remain unchanged. The bibliography
controls are not independent human-annotated omission or word-alignment gold.

## Reproduction

Use the verified source files named by witness ID (`ID.xml`) in a local
directory; no source text or full packs are committed.

```sh
python tool/prepare_cited_reader_ranges.py SOURCES /tmp/cited-manifest.json
dart run tool/verify_cited_reader_ranges.dart SOURCES /tmp/cited-manifest.json \
  /tmp/cited-reader-ranges.json /tmp/alcorpus_cited_data.g.dart
dart format /tmp/alcorpus_cited_data.g.dart
ALCORPUS_CITED_SOURCE=SOURCES dart test packages/folio_import/test/alcorpus_cited_ranges_test.dart
ALCORPUS_CITED_SOURCE=SOURCES PYTHONPATH=tool python -m unittest tool/test_cited_reader_ranges.py
```

Receipts: [corpus audit](benchmarks/ari06-citation-corpus-audit.json),
[reader coordinates](benchmarks/ari06-cited-reader-ranges.json).
Next: independent human verified split/omission clauses and paired semantic
proposals on novel translators; test browser and native import parity before
expanding the scope of the exact digest gate.
