# DID-01 and DID-02 · Passage search and word usage

Measurements from 26 December 2026 use the same local packs before and
after the change. The baseline is `b345478515f94a63022206e5a345cd82d4b76592`.
No benchmark text or prepared pack is distributed with the application.

## Editions and coverage

The [offline builder](../packages/folio_tools/tool/prepare_reading_benchmarks.dart)
stores the checked SHA-256 digest as the pack revision. It uses the concatenated
USFM files in filename order for both eBible packs because ZIP timestamps change.
The other digests cover the downloaded bytes. An upstream change stops the
build. The benchmark directory must be empty and separate from the user's library.

| Pack ID | Tokens | Input and transformations |
| --- | ---: | --- |
| sblgnt | 137,741 | SBLGNT, © 2010 Society of Biblical Literature and Logos Bible Software. MACULA Greek © 2022–2024 Biblica, Inc. [CC BY 4.0](https://github.com/Clear-Bible/macula-greek/blob/main/LICENSE.md). Text and morphology without apparatus or glosses. |
| wlc | 469,476 | Westminster Leningrad Codex, tanach.us. Open Scriptures Hebrew Bible and MACULA Hebrew © 2022–2024 Biblica, Inc. [CC BY 4.0](https://github.com/Clear-Bible/macula-hebrew/blob/main/LICENSE.md). Written tokens and morphology, omitting unwritten articles. |
| lxx-brenton | 577,359 | Public-domain [Greek Brenton](https://ebible.org/details.php?id=grcbrent), USFM without lemma tags. |
| vulgata | 612,221 | Public-domain [Clementina](https://ebible.org/details.php?id=latVUC), USFM without Strong numbers. |
| confessiones | 371 | Augustine, [Confessiones](https://www.gutenberg.org/ebooks/33849), ed. Pusey and Goibaud Du Bois, public-domain Latin. Only 8.12.29–30, removing notes, page numbers and typographical markup. |

The Greek starter comparison within the Synoptic Gospels uses tagged
text on both sides. The five cross-edition starter queries use the Greek
Brenton Septuagint instead of the share-alike Swete transcription. Brenton
and the Latin packs have no lemma coverage. Missing modes are omitted from
averages. Greek and English Brenton use the same numbering profile, though
chapter lengths differ in Proverbs. Check the actual reference before
assuming a verse correspondence.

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

No labelled control appeared in the top ten. The initial starter review exported
29 Greek, 44 Latin and 51 Augustine unjudged rows across modes, including
repeated references. Matthew 19.21 in Augustine 8.12.29 and Ephesians 3.20
in 8.12.30 are other quotations in those paragraphs. In Latin, Luke 4
competes with the Deuteronomy references. In Greek, Mark 1.16 contributes
a shared word next to the labelled Mark 1.17. We retained the original
targets and did not label every unjudged row a false positive.

### Follow-up on short quotations

This comparison uses `87a33411fe2ccafe7eb311c74e94f8ea141e20a2` as its
baseline (the “after” column above). It revisits the six Greek queries
that exposed a miss and adds 21 cases. The new cases are hand-selected
checks, not a random sample. The transfer set informed the choice of
retry policy and should no longer be treated as an unseen test set.

| Cases | Auto before | Auto after | Exact | Spelling | Lemma |
| --- | --- | --- | --- | --- | --- |
| Additional Greek revisited, 6 | .15 / .917 / .917 | .167 / 1 / .917 | .167 / 1 / 1 | .167 / 1 / 1 | .10 / .667 / .583 |
| Brenton starter, 5 | .10 / 1 / 1 | .10 / 1 / 1 | .10 / 1 / .90 | .10 / 1 / 1 | unavailable |
| Brenton transfer, 6 | .083 / .75 / .833 | .083 / .75 / .833 | .10 / .833 / .639 | .067 / .583 / .667 | unavailable |
| Synoptic transfer, 5 | .10 / .80 / .60 | .14 / 1 / .667 | .14 / 1 / .80 | .14 / 1 / .80 | .10 / .80 / .60 |
| Vulgate transfer, 5 | .08 / .70 / .467 | .08 / .70 / .467 | .08 / .70 / .467 | .08 / .70 / .467 | unavailable |

Automatic search retries empty single-passage queries of 5–512 tokens
using a run of five matching tokens, at least three distinct keys and
one uncommon anchor. It excludes whole books. For 5–32 tokens with tags
on both sides, a matching formula elsewhere no longer prevents that
retry. If the first search was empty, tagged queries of 6–16 tokens can also
match in a different order within a target passage up to twice as long.
This requires five distinct keys and one-to-one matches for at least 80%
of query tokens. The original score threshold still applies.

Mark 2.28 now joins Luke 6.5 for Matthew 12.8. Mark 1.11 and Luke 3.22
surface for Matthew 3.17 despite a competing match at Matthew 17.5.
The change also raises unjudged rows across modes from 43 to 49 on the
Synoptic transfer set. These require review before estimating precision.
No labelled control surfaced in automatic mode. Exact mode returned the
nearby control Isaiah 40.6 for Matthew 3.3 in Brenton.

In the Latin check, Hosea 11.1 was already sixth for Matthew 2.15.
The miss was Habakkuk 2.4 for Romans 1.17 (*in fide sua vivet* versus
*ex fide vivit*). Automatic search also misses Psalm 36.11 and the
Jeremiah 7.11 half of Matthew 21.13 in both untagged targets. Broadening
the phrase retry to nonempty Latin results lowered reciprocal rank
from .694 to .617 on the six additional cases without improving recall.
The restricted retry leaves those rankings unchanged.

### Latin endings in automatic search

Against `b7545a3536b8fd536e84f6a1be9c4223c253f1a2`, the next comparison
uses the same pinned editions and adds twelve Vulgate quotations selected
before implementation. These are small, hand-selected samples. Values
are macro averages at ten. A query with two known targets contributes
half recall when one is found.

| Latin queries | Known precision before → after | Recall before → after | Reciprocal rank before → after |
| --- | --- | --- | --- |
| Additional, 6 | .117 → .133 | .833 → 1 | .694 → .750 |
| Transfer, 5 | .080 → .100 | .700 → .800 | .467 → .467 |
| New, 12 | .083 → .083 | .792 → .792 | .519 → .519 |

The retry operates on one passage of 5–64 tokens when the two Latin
packs lack a shared lemma layer. It allows one changed ending within
five positions of an unchanged uncommon word, in the same order on both
sides. Both spellings of the variant must also pass the frequency cut.
The more frequent spelling sets the weight. The four pairs are *-a/-am*,
*-i/-is*, *-us/-um* and *-it/-et*. The reader labels these as tentative.
No dictionary entries or morphological tags are created.

Habakkuk 2.4 now ranks third for Romans 1.17 (*vivit / vivet*).
Jeremiah 7.11 ranks fourth for Matthew 21.13 (*speluncam / spelunca*),
alongside Isaiah 56.7. No labelled control appeared in automatic mode.
Psalm 36.11 still needs a way to connect synonyms such as *mites* and
*mansueti*. In the new set, John 19.37 and 1 Corinthians 9.9 miss their
targets and Romans 12.20 finds only Proverbs 25.21 of the two verses.
The gains on the development queries did not carry over to this set.
All 27 Greek comparisons and all explicit modes retained their results.
Five additional unjudged references appeared in Latin automatic results,
including three other passages with similar introductory wording for
Matthew 3.3. Review these separately before interpreting precision.

### Repeated Latin introductions

Compared with PR #36 on the same packs, automatic search discounts a
later match when every shared source position already occurs in at least
three stronger results. This applies to single-passage Latin selections
of 5–64 tokens without a shared lemma layer. No candidate is removed.
Explicit modes retain their original ordering.

| Automatic queries | Mean recall@10 before → after | MRR@10 before → after | Control hits |
| --- | --- | --- | --- |
| Previous 30 Latin cases including Augustine | 88.33% → 91.67% | .5798 → .5892 | 0 → 0 |
| Twelve Vulgate cases within those 30 | 79.17% → 87.50% | .5188 → .5355 | 0 → 0 |
| Twelve additional letter cases | 66.67% → 66.67% | .5833 → .5833 | 0 → 0 |

Deuteronomy 25.4 rose from eleventh to fifth for 1 Corinthians 9.9.
Hosea 11.1 rose from sixth to fourth for Matthew 2.15. The additional
cases returned identical results, so the gain remains confined to the
earlier sample. Controls do not measure precision over all unjudged hits.

Matthew 5.4 and Psalm 36.11 share *terram* but differ on *mites / mansueti*
and *possidebunt / hereditabunt*. John 19.37 and Zechariah 12.10 share
*quem* but use *transfixerunt / confixerunt*. These common words alone
are weak evidence. The ranking change leaves both misses visible.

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

## Reader checks

The Flutter widget suite exercises headword positions at 659 and 660
logical pixels with normal text, 768 and 1366 at 200%, and 1024 at 150%.
Hebrew checks include 744 and 1024 at 150% and 1299 and 1300 at 200%.
Usage tests open, close and reopen the panel. Closed panels skip counting.
It also covers tapping paired words, filtering installed texts, reader
navigation, Greek metre suggestions and the priority of stored readings.
Run from `app/` with dependencies installed.

```sh
flutter test -j 1 test/dictionary_columns_test.dart test/parallel_words_test.dart test/latin_metre_test.dart test/reader_test.dart test/words_test.dart
```

These simulated layouts do not measure physical device performance.

## Quran root estimates

On 26 December 2026 the offline estimator recovered 28,040 of 49,968
annotated word–root pairs (56.1%). An estimate can help locate candidates.
It is unreliable as evidence for the derivation of an individual word.

| Subset | Words | Supplied pairs | Matched | Missed | Conflicting guesses | Guesses without a root annotation |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Full text | 77,429 | 49,968 | 28,040 | 21,928 | 21,100 | 13,466 |
| Root with wāw or yāʾ | 18,211 | 18,212 | 7,799 | 10,413 | 10,246 | 0 |
| Attached prefix other than the article | 19,311 | 10,586 | 3,771 | 6,815 | 6,808 | 7,948 |
| Opening at 1:1 | 4 | 4 | 4 | 0 | 0 | 0 |
| Normalized spelling قل | 298 | 298 | 297 | 1 | 1 | 0 |

The [evaluation](../packages/folio_tools/tool/evaluate_quran_roots.dart)
reassembles each written word from its segments. It passes only that spelling
to the same estimator used for **Possible root matches**. It compares a
single normalized prediction with the set of normalized roots supplied for
that word. A wrong root both misses a supplied pair and contributes a
conflict. A missing prediction contributes only misses. An unannotated
word gives no basis to count a guess as right or wrong. Subsets overlap.

A separate check matched the normalized four-word opening of 1:1 at the
start of 113 suras in the simple Arabic edition. The estimates matched all
452 repeated pairs. These are repetitions of one formula and are excluded
from the table totals.

To repeat the check, supply the original [morphology 0.4 file](https://corpus.quran.com/download/)
by Kais Dukes with the Tanzil text and the
[simple Arabic edition](https://quran-json.risanb.com/text/simple/quran.json).
The morphology file used here had SHA-256
`a1d12923815341face765083805d2148ed2d9f5cc3f7d6665219d887675d8c46`.
Run from the repository root with resolved packages. The command writes
aggregate counts to standard output and keeps the inputs local.

```sh
nice -n 10 dart packages/folio_tools/tool/evaluate_quran_roots.dart /path/to/morph.txt /path/to/simple.json
```

## Arabic passage predictions

On 27 December 2026 the native helper processed the same 26 verses from the
morphology 0.4 file above in six configurations. The sample includes 1:1,
2:255, 114:1 and verse 1 of every fifth sura starting at 2 through 112.
All six runs matched all 184 written words at their original UTF-8 offsets.

| Model | Input | Unclassified (X) out of 184 | Same class out of 62 |
| --- | --- | ---: | ---: |
| `nlp-ar-v3` | Original | 156 | 5 |
| `nlp-ar-v3` | Without vowel marks | 64 | 43 |
| `nlp-ar-v3-distilled` | Original | 156 | 6 |
| `nlp-ar-v3-distilled` | Without vowel marks | 68 | 42 |
| `nlp-ar-v3-continued` | Original | 130 | 9 |
| `nlp-ar-v3-continued` | Without vowel marks | 50 | 39 |

Only 62 words had one segment and a mapped tag. The comparison pairs V, N,
PN, PRON, P, ADJ and CONJ with VERB, NOUN, PROPN, PRON, ADP, ADJ and CCONJ,
respectively. An X counts as a disagreement on those words. Differences
in annotation conventions remain. The fixed sample overrepresents opening
verses and cannot establish general accuracy or rank the models. Keep the
edition’s morphology available even when a prediction looks plausible.

The continued model left fewer words unclassified while agreeing on fewer
of the 62 comparable tags without vowel marks. To reproduce the check,
install the helper and all three pinned Arabic models, then run

```sh
nice -n 19 dart packages/folio_tools/tool/check_arabic_tags.dart /path/to/morph.txt
```

## Reproduce

From the repository root with resolved Dart packages, Python 3 and curl,
run the following in a shell with network access for the five inputs.
The Dart tools themselves operate offline.

```sh
set -e
work=$(mktemp -d)
curl -fsSL https://raw.githubusercontent.com/Clear-Bible/macula-greek/main/SBLGNT/tsv/macula-greek-SBLGNT.tsv -o "$work/nt"
curl -fsSL https://media.githubusercontent.com/media/Clear-Bible/macula-hebrew/main/WLC/tsv/macula-hebrew.tsv -o "$work/wlc"
curl -fsSL https://ebible.org/Scriptures/grcbrent_usfm.zip -o "$work/grcbrent"
curl -fsSL https://ebible.org/Scriptures/latVUC_usfm.zip -o "$work/lat"
curl -fsSL https://www.gutenberg.org/cache/epub/33849/pg33849.txt -o "$work/aug"
export FOLIO_HOME="$work/packs"
cd packages/folio_tools
dart run tool/prepare_reading_benchmarks.dart "$work" "$FOLIO_HOME"
dart compile exe tool/benchmark_parallels.dart -o "$work/bench"
dart compile exe tool/profile_usage.dart -o "$work/profile"
grep '^sblgnt' tool/parallel_cases.tsv > "$work/lxx.tsv"
for target in sblgnt vulgata lxx-brenton; do
  awk -v t="$target" '$3 == t' tool/parallel_transfer.tsv > "$work/transfer-$target.tsv"
done
grep '^vulgata' tool/parallel_cases.tsv > "$work/latin.tsv"
for lang in sblgnt vulgata; do
  grep "^$lang" tool/parallel_check.tsv > "$work/$lang.tsv"
done
for cases in tool/parallel_{synoptic,augustine,latin,letters}.tsv "$work"/*.tsv; do
  out="$work/$(basename "$cases" .tsv)"
  "$work/bench" "$cases" > "$out.jsonl"
  python3 ../../tool/review_parallels.py < "$out.jsonl" > "$out.json"
done
"$work/profile" sblgnt 22
"$work/profile" wlc 0
```

Use Bash for the brace expansions. For the baseline build the two executables
in a checkout of the recorded revision and pass the same packs and cases.
