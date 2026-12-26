# DID-01 and DID-02 · Passage search and word usage

Measurements from 26 December 2026 use the same local packs before and
after the change. The baseline is `b345478515f94a63022206e5a345cd82d4b76592`.
No benchmark text or prepared pack is distributed with the application.

## Editions and coverage

The [offline builder](../packages/folio_tools/tool/prepare_reading_benchmarks.dart)
stores the checked SHA-256 digest as the pack revision. It uses the concatenated
USFM files in filename order for the Vulgate because ZIP timestamps change.
The other digests cover the downloaded bytes. An upstream change stops the
build. The benchmark directory must be empty and separate from the user's library.

| Pack ID | Tokens | Input and transformations |
| --- | ---: | --- |
| sblgnt | 137,741 | SBLGNT, © 2010 Society of Biblical Literature and Logos Bible Software. MACULA Greek © 2022–2024 Biblica, Inc. [CC BY 4.0](https://github.com/Clear-Bible/macula-greek/blob/main/LICENSE.md). Text and morphology without apparatus or glosses. |
| wlc | 469,476 | Westminster Leningrad Codex, tanach.us. Open Scriptures Hebrew Bible and MACULA Hebrew © 2022–2024 Biblica, Inc. [CC BY 4.0](https://github.com/Clear-Bible/macula-hebrew/blob/main/LICENSE.md). Written tokens and morphology, omitting unwritten articles. |
| vulgata | 612,221 | Public-domain [Clementina](https://ebible.org/details.php?id=latVUC), USFM without Strong numbers. |
| confessiones | 371 | Augustine, [Confessiones](https://www.gutenberg.org/ebooks/33849), ed. Pusey and Goibaud Du Bois, public-domain Latin. Only 8.12.29–30, removing notes, page numbers and typographical markup. |

The five Greek starter cases are new comparisons within the Synoptic Gospels.
The catalogue's Swete transcription and analysis require share-alike terms.
These results cannot stand in for the pending comparison against the Greek
Old Testament. All Greek queries and known targets had lemma coverage.
The Latin packs had none. Missing modes are omitted from averages.

## Parallel search

All numbers below are macro averages at ten. Each cell reports known
precision, recall and reciprocal rank in that order. Precision always uses
ten as denominator. Other candidates may also be genuine parallels.

| Cases | Auto before | Auto after | Exact | Spelling | Lemma |
| --- | --- | --- | --- | --- | --- |
| Greek starter, 5 | .08 / .60 / .60 | .12 / 1 / 1 | .12 / 1 / .90 | .12 / 1 / .90 | .08 / .60 / .60 |
| Vulgate starter, 5 | .08 / .80 / .367 | .10 / 1 / .567 | .08 / .80 / .40 | .08 / .80 / .367 | unavailable |
| Augustine, 2 | .15 / 1 / .75 | .15 / 1 / .75 | .15 / 1 / .75 | .15 / 1 / .75 | unavailable |
| Additional Greek, 6 | .10 / .667 / .583 | .15 / .917 / .917 | .167 / 1 / 1 | .167 / 1 / 1 | .10 / .667 / .583 |
| Additional Latin, 6 | .117 / .833 / .694 | .117 / .833 / .694 | .117 / .833 / .694 | .117 / .833 / .694 | unavailable |

No labelled control appeared in the top ten. The starter review exported
29 Greek, 44 Latin and 51 Augustine unjudged rows across modes, including
repeated references. Matthew 19.21 in Augustine 8.12.29 and Ephesians 3.20
in 8.12.30 are other quotations in those paragraphs. In Latin, Luke 4
competes with the Deuteronomy references. In Greek, Mark 1.16 contributes
a shared word next to the labelled Mark 1.17. We retained the original
targets and did not label every unjudged row a false positive.

When an automatic query within a single passage returns nothing, a second
pass looks for at least five consecutive matching tokens with at least
three distinct keys and one uncommon anchor. It uses the original frequency
weights, minimum score and matching keys. It stays within a target passage
and skips whole-book queries and selections over 512 tokens. Existing
rankings and explicit modes are unchanged.

The twelve additional queries were kept separate from development. The
retry recovered Luke 6.5 for Matthew 12.8 but missed Mark 2.28. It also
returned Luke 16.17 for Matthew 24.35, a plausible extra parallel.
Matthew 2.15 still failed to surface Hosea 11.1 in Latin. The frequent
introductory formula already produces results, so the retry never runs.

## Word usage

Linux x64, Intel Xeon Platinum 8573C, Dart 3.14.5 AOT. Three alternating
baseline and revised processes per selection. Values are medians across
processes, with seven calls per warm median. Peak resident memory includes
startup. The first call excludes opening the source pack. Timings are local
measurements on a shared machine and do not predict tablet responsiveness.

| Pack and zero-based token | Lemma occurrences | First call ms | Warm median ms | Peak RSS MiB |
| --- | ---: | ---: | ---: | ---: |
| sblgnt 22 | 8,984 | 151.7 → 125.8 | 65.4 → 33.7 | 51.8 → 51.3 |
| wlc 0 | 15,768 | 674.1 → 309.2 | 80.4 → 33.8 | 88.8 → 80.8 |

The revised code reuses canonical spellings inside one request and tries
the existing canonical index before normalizing a lookup. Counts of
collocations before and after the token stayed at 3,046 and 3,121 in
Greek and 3,246 and 2,762 in Hebrew.

## Reproduce

From the repository root with resolved Dart packages, Python 3 and curl,
run the following in a shell with network access for the four inputs.
The Dart tools themselves operate offline.

```sh
set -e
work=$(mktemp -d)
curl -fsSL https://raw.githubusercontent.com/Clear-Bible/macula-greek/main/SBLGNT/tsv/macula-greek-SBLGNT.tsv -o "$work/nt"
curl -fsSL https://media.githubusercontent.com/media/Clear-Bible/macula-hebrew/main/WLC/tsv/macula-hebrew.tsv -o "$work/wlc"
curl -fsSL https://ebible.org/Scriptures/latVUC_usfm.zip -o "$work/lat"
curl -fsSL https://www.gutenberg.org/cache/epub/33849/pg33849.txt -o "$work/aug"
export FOLIO_HOME="$work/packs"
cd packages/folio_tools
dart run tool/prepare_reading_benchmarks.dart "$work" "$FOLIO_HOME"
dart compile exe tool/benchmark_parallels.dart -o "$work/bench"
dart compile exe tool/profile_usage.dart -o "$work/profile"
grep '^vulgata' tool/parallel_cases.tsv > "$work/latin.tsv"
for lang in sblgnt vulgata; do
  grep "^$lang" tool/parallel_check.tsv > "$work/$lang.tsv"
done
for cases in tool/parallel_{synoptic,augustine}.tsv "$work"/{latin,sblgnt,vulgata}.tsv; do
  out="$work/$(basename "$cases" .tsv)"
  "$work/bench" "$cases" > "$out.jsonl"
  python3 ../../tool/review_parallels.py < "$out.jsonl" > "$out.json"
done
"$work/profile" sblgnt 22
"$work/profile" wlc 0
```

Use Bash for the brace expansions. For the baseline build the two executables
in a checkout of the recorded revision and pass the same packs and cases.
