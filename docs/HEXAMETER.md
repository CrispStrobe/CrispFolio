# DID-05 · Evaluating epic hexameter

The reader suggests a scan on request for a single Ancient Greek (`grc`) or
Latin line. It preserves any stored reading. Automatic results are never saved
by opening the panel. A metrical fit alone cannot identify verse.

## What was measured

The predictor gets only unsegmented text. Each key records dactyls (D) and
spondees (S) in feet 1–5. The sixth foot is long plus anceps. Exact agreement
requires all five feet. Abstentions count as misses. This metric does not test
syllable alignment, word links, caesura choice or elision placement.

## Independent Latin evaluation

Dart 3.14.5 on Linux ran both production scanners. The Latin comparison uses
the same input for the previous implementation (`e0c5bba`) and the revision.
We used *Aeneid* 3 and *Metamorphoses* 2 for development (1,584 lines,
1,214 → 1,487 exact). We froze the scanner before evaluating the five books
below. No external weights, author names, line numbers or keys enter the solver.

| Latin source | Lines | Previous exact | Revised exact | Wrong | Unresolved |
| --- | ---: | ---: | ---: | ---: | ---: |
| Vergil, Aeneid 4 | 695 | 555 | 648 | 44 | 3 |
| Vergil, Georgics 2 | 539 | 411 | 508 | 24 | 7 |
| Ovid, Metamorphoses 3 | 733 | 558 | 681 | 43 | 9 |
| Lucan, Bellum civile 1 | 690 | 533 | 646 | 36 | 8 |
| Lucretius, De rerum natura 2 | 1,163 | 904 | 1,067 | 67 | 29 |
| **Total** | **3,820** | **2,961** | **3,550** | **214** | **56** |

Exact agreement rose from 77.51% to 92.93%. The revision fixed 662 readings
and lost 73. The first through fifth feet matched on 3,689, 3,670, 3,662,
3,693 and 3,749 lines respectively. The rules now track glides and position
in one pass, handle more hiatus and contraction patterns, and use endings and
third-foot word breaks to rank possible scans. The reader still needs a verse
selected by the user. Two of six Latin prose controls admitted a metrical fit.

The 100 hand-labelled project examples improved from 71 to 97 exact. These
are regression tests on public-domain verse under the repository licence.
Three keys (Aen.2.5, 2.9 and 2.31) were revised during earlier review.
They are excluded from the independent benchmark.

## Independent Greek evaluation

| Source | Distinct lines | Resolved | Exact | Wrong | Unresolved |
| --- | ---: | ---: | ---: | ---: | ---: |
| Iliad 4 | 532 | 521 | 520 | 1 | 11 |
| Iliad 22 | 505 | 498 | 498 | 0 | 7 |
| Odyssey 10 | 546 | 541 | 539 | 2 | 5 |
| Odyssey 22 | 476 | 472 | 471 | 1 | 4 |
| **Total** | **2,059** | **2,032** | **2,028** | **4** | **27** |

**Greek** scored 2,028/2,059 (98.49%). The most common single scheme
(DDDDD) covers 423 lines. These are four books of Homer. Other poets and
metres remain untested. All four wrong predictions differ in foot one.
Inspect source rows iliad4.2, odyssey10.204, odyssey10.353 and odyssey22.499.
The scanner tries ordinary syllabification and a second reading contracting
eligible εω pairs. Other synizeses and lost consonants remain difficult.
A third-foot word break is a candidate caesura.

## Latin source and transformations

David Chamberlain, [Hypotactic, Greek and Latin Meter](https://hypotactic.com/latin/index.html).
The [site licence](https://hypotactic.com/latin/about.html) explicitly covers
the identification and metrical tagging of individual syllables under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Keep this credit
and the following change description with any derived TSV. We use the HTML
annotations on ancient Latin verse. The separately licensed share-alike
JSON export is excluded. No corpus files ship with the application.

The converter checks each HTML file against its SHA-256 digest. It rejoins
syllables into words, retains elided text, strips macrons, normalizes j to i
and derives labels from long and short syllables only. IDs count source rows.
It excludes damaged, flagged or incomplete readings and checks normalized
text against 121 earlier Latin fixtures, the development set and earlier rows.
Of 3,843 test rows, 10 failed validation and 13 repeated existing text.
Nine development rows failed validation. All exclusions precede prediction.

## Greek source and transformations

David Chamberlain, [Hypotactic](https://hypotactic.com/), Greek verse
and scansion via [Urdatorn/hypotactic](https://github.com/Urdatorn/hypotactic/tree/64a900b60c4ce7feec9434ffc8e6d6bb9d1a529e)
([licence statement](https://github.com/Urdatorn/hypotactic/blob/64a900b60c4ce7feec9434ffc8e6d6bb9d1a529e/README.md#licence),
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). Retain this
attribution with any converted data. No corpus is downloaded by the app.

Use the original Greek text files in the pinned snapshot. The converter
checks SHA-256, collapses whitespace, validates quantities and converts
them to five-foot keys. References are one-based source rows. It keeps
the first occurrence by lowercase decomposed letters across books. Of
2,134 rows, 75 repeated verses were omitted and zero labels were invalid.
A normalized comparison found no copies of the 17 Greek regression lines.

## Reproduce from the repository root

With Python 3, curl, the project Dart SDK and resolved packages, run

```sh
work=$(mktemp -d)
for book in aen3 met2 aen4 geo2 met3 lucan1 lucretius2; do
  curl -fsSL "https://hypotactic.com/latin/$book.html" -o "$work/$book.html" || exit 1
done
python3 tool/prepare_latin_hexameter.py "$work" dev > "$work/dev.tsv" || exit 1
python3 tool/prepare_latin_hexameter.py "$work" test > "$work/test.tsv" || exit 1
rev=64a900b60c4ce7feec9434ffc8e6d6bb9d1a529e
src=https://raw.githubusercontent.com/Urdatorn/hypotactic/$rev/hypotactic_txts_greek
for book in iliad4 iliad22 odyssey10 odyssey22; do
  curl -fsSL "$src/$book.txt" -o "$work/$book.txt" || exit 1
done
python3 tool/prepare_hexameter.py "$work" > "$work/greek.tsv" || exit 1
cd packages/folio_tools
dart run tool/evaluate_hexameter.dart la "$work/dev.tsv"
dart run tool/evaluate_hexameter.dart la "$work/test.tsv"
dart run tool/evaluate_hexameter.dart grc "$work/greek.tsv"
dart run tool/evaluate_hexameter.dart la test/data/latin_verse.tsv
dart test test/evaluate_hexameter_test.dart
```

Each report includes totals by book, correct counts per foot, incorrect guesses beside the
reference keys and unresolved IDs. To evaluate another collection supply a
UTF-8 TSV with no header, one unique reference, five-letter key and plain
verse per row. Keep the keys out of the input text.
