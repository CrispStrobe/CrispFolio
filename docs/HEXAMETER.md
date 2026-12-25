# DID-05 · Evaluating epic hexameter

The reader suggests a scan on request for a single Ancient Greek (`grc`) or
Latin line. It preserves any stored reading. Automatic results are never saved
by opening the panel. A metrical fit alone cannot identify verse.

## What was measured

The predictor gets only unsegmented text. Each key records dactyls (D) and
spondees (S) in feet 1–5. The sixth foot is long plus anceps. Exact agreement
requires all five feet. Abstentions count as misses. This metric does not test
syllable alignment, word links, caesura choice or elision placement.

**Provisional local results** from a JavaScript translation of the Greek
solver and a counterpart of the Latin rules on plain input. The Dart SDK was
unavailable. Rerun the commands below to verify the production implementation.

| Source | Distinct lines | Resolved | Exact | Wrong | Unresolved |
| --- | ---: | ---: | ---: | ---: | ---: |
| Iliad 4 | 532 | 521 | 520 | 1 | 11 |
| Iliad 22 | 505 | 498 | 498 | 0 | 7 |
| Odyssey 10 | 546 | 541 | 539 | 2 | 5 |
| Odyssey 22 | 476 | 472 | 471 | 1 | 4 |
| Aeneid 2.1–65 | 65 | 64 | 48 | 16 | 1 |
| Metamorphoses 1.5–39 | 35 | 35 | 23 | 12 | 0 |

**Greek** scored 2,028/2,059 (98.49%). The most common single scheme
(DDDDD) covers 423 lines. These are four books of Homer. Other poets and
metres remain untested. All four wrong predictions differ in foot one.
Inspect source rows iliad4.2, odyssey10.204, odyssey10.353 and odyssey22.499.
The scanner tries ordinary syllabification and a second reading contracting
eligible εω pairs. Other synizeses and lost consonants remain difficult.
A third-foot word break is a candidate caesura.

**Latin** scored 71/100 on additional project fixtures. These are fresh
transcriptions of public-domain ancient verse with original five-foot keys
released under the repository licence. No modern edition's apparatus or
annotations are included. Three keys (Aen.2.5, 2.9 and 2.31) were revised
during review after the first pass. The original Vergil result was 47/65.
Independent scholarly review is pending. Inspect hiatus in *aer*, *aere*
and *coercuit*, and contraction in *abiete*. Keep these fixtures separate
from external accuracy claims.

## Greek source and transformations

David Chamberlain, [Hypotactic](https://hypotactic.com/), Greek verse
and scansion via [Urdatorn/hypotactic](https://github.com/Urdatorn/hypotactic/tree/64a900b60c4ce7feec9434ffc8e6d6bb9d1a529e)
([licence statement](https://github.com/Urdatorn/hypotactic/blob/64a900b60c4ce7feec9434ffc8e6d6bb9d1a529e/README.md#licence),
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). Retain this
attribution with any converted data. No corpus is downloaded by the app.
The separate Latin JSON export has share-alike terms and is excluded.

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
rev=64a900b60c4ce7feec9434ffc8e6d6bb9d1a529e
src=https://raw.githubusercontent.com/Urdatorn/hypotactic/$rev/hypotactic_txts_greek
for book in iliad4 iliad22 odyssey10 odyssey22; do
  curl -fsSL "$src/$book.txt" -o "$work/$book.txt" || exit 1
done
python3 tool/prepare_hexameter.py "$work" > "$work/greek.tsv" || exit 1
cd packages/folio_tools
dart run tool/evaluate_hexameter.dart grc "$work/greek.tsv"
dart run tool/evaluate_hexameter.dart la test/data/latin_verse.tsv
dart test test/evaluate_hexameter_test.dart
```

Each report includes correct counts per foot, incorrect guesses beside the
reference keys and unresolved IDs. To evaluate another collection supply a
UTF-8 TSV with no header, one unique reference, five-letter key and plain
verse per row. Keep the keys out of the input text.
