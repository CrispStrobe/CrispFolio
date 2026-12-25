# DID-05 · Evaluating epic hexameter

The reader suggests a scan on request for a single Ancient Greek (`grc`) or
Latin line. It preserves any stored reading. Automatic results are never saved
by opening the panel. A metrical fit alone cannot identify verse.

## What was measured

The predictor gets only unsegmented text. Each key records dactyls (D) and
spondees (S) in feet 1–5. The sixth foot is long plus anceps. Exact agreement
requires all five feet. Abstentions count as misses. This metric does not test
syllable alignment, word links, caesura choice or elision placement.

## Latin verse and mixed text after PR 25

The Latin scanner groups *eu* in additional Greek names and uses more
word-level quantity hints. These change where a foot ends without forcing
a particular pause. The reader retains the conventional ranking. On the
three earlier Latin break sets the default matched 181/185 explicit marks,
up from 175/185. Those books informed development.

We evaluated in three stages against PR 25. Each stage excludes earlier
rows after normalization. The first two sets informed the final design.
A trial ranking improved some results in the first stage but dropped from
490 to 479 matches on 678 ambiguous punctuation cues in the second.
We discarded it along with a stricter default cadence filter. The table
compares the **shipped rules** with PR 25, including abstentions as misses.

| Split and books | Lines | Exact feet before → after | Unique break before → after | Explicit marks before → after |
| --- | ---: | ---: | ---: | ---: |
| `latin_mixed` · Aeneid 9, Metamorphoses 9, Lucan 2 | 2,333 | 2,176 → 2,177 | 836 → 836 / 863 | 59 → 59 / 63 |
| `latin_final` · Aeneid 10–11, Metamorphoses 10, Lucan 3 | 3,299 | 3,076 → 3,076 | 1,229 → 1,229 / 1,267 | 128 → 128 / 131 |
| `latin_check` · Aeneid 12, Metamorphoses 11–12, Lucan 4–5 | 4,004 | 3,733 → 3,745 | 1,367 → 1,370 / 1,412 | 70 → 70 / 72 |

Only the last five books were unseen by the final rules. On these, the
default matched 721/944 ambiguous punctuation cues (previously 719).
The contextual alternative matched 730 (previously 727) but only 64/72
explicit marks. A unique metrical boundary and a punctuation cue are
proxies. Neither establishes the intended rhetorical pause. The small
gains do not establish an improvement on explicit marks. The annotations
come from the same independent project as before, David Chamberlain's
[Hypotactic](https://hypotactic.com/latin/about.html) (CC BY 4.0).
We omitted 15, 15 and 3 unsuitable rows and 4, 10 and 7 duplicates
respectively. Two final elisions in Aeneid 10 require the following line,
so the converter excludes them from this single-line task.

Use `scanLatinHexameter(line, mixedText: true)` to screen unmarked text
when its genre is unknown. This requires a central break, a dactylic
fifth, a two- or three-syllable ending and stronger quantity evidence.
The cost was 3,600/4,004 exact schemes and 66/72 explicit marks on the
last set. Use the ordinary mode for known poetry.

| Seven-word prose windows | PR 25 | Ordinary | Mixed |
| --- | ---: | ---: | ---: |
| Caesar (development) | 4/24 | 2/24 | 0/24 |
| Cicero and Sallust | 6/38 | 6/38 | 2/38 |
| Livy and Nepos | 2/35 | 2/35 | 0/35 |
| Tacitus | 1/17 | 1/17 | 0/17 |

The five new public-domain excerpts start at Cicero, *In Catilinam* 1.1,
Sallust, *Bellum Catilinae* 1, Livy and Cornelius Nepos, respective
prefaces, and Tacitus, *Annales* 1.1. We transcribed the openings, stripped
punctuation and took consecutive non-overlapping groups of seven words,
omitting incomplete tails. All five were unseen when the mixed filter
was defined. Only Tacitus was added after the last scanner revision.
These small samples measure accidental fits at one window length.

## Follow-up after PR 21

The scanner now exposes all central candidates in `caesuraCandidates`. The
reader continues to use `suggestedCaesura`. The experimental
`contextualCaesura` ranks the same boundaries using prepositions, connecting
words and Greek postpositives. Manual readings do not acquire suggestions.
The experiment used the earlier break sets for development and kept the
following three books separate until the rules were fixed.

| New sample | Lines | Exact feet | One possible break | Ambiguous with one punctuation mark, default | Contextual |
| --- | ---: | ---: | ---: | ---: | ---: |
| Aeneid 8 and Metamorphoses 7 | 1,585 | 1,457 | 629/653 | 221/309 | 219/309 |
| Iliad 8 | 523 | 518 | 219/222 | 63/72 | 66/72 |

The default matched 55/55 sparse Latin source marks. The alternative matched
48/55. No explicit Greek marks occurred. Keep the alternative experimental.
Five invalid Latin and six repeated Latin rows were omitted, as were 42
repeated Greek rows. The new files use the same Hypotactic HTML licence and
credit below. Punctuation is hidden for both predictors.

For Latin, the converter records zero-based word indices of final syllables
tagged as elided. The benchmark compares sets on every line, including
unresolved lines. On the new Latin books all 597 predicted positions matched
all 597 annotated positions. On the earlier Latin samples 1,109 positions
matched and nine extra positions were suggested. Greek already spells out
many elisions as contracted words, so absent Greek labels are left unscored.

Unmarked Latin lines ending with two spondees need evidence for the heavy
syllables. The filter abstained on three more of the new Latin lines without
changing the total number of exact schemes. On the earlier two sets of
project prose the number accepted fell from 3/30 to 0/30 and 5/24 to 2/24.
Both sets influenced development. A new check on public-domain Caesar,
*Bellum Gallicum* 1.1, accepted 4/24 windows before and after the change.
The fixture takes consecutive non-overlapping groups of seven words after
the familiar opening seven words, dropping the incomplete tail. These
windows test accidental metrical fits across phrase boundaries.

## Regression review and prose controls at PR 21

Dart 3.14.5 on Linux ran both production scanners. The original five Latin
books are now a regression set. The latest revision recovered all 73 lines
lost between `e0c5bba` and `d9fa332`, plus 24 other lines, without losing a
previously correct scheme on those books. Exact matches rose from 3,550 to
3,647/3,820 (95.47%). There were 113 wrong suggestions and 60 abstentions.
This result includes tuning on those examples. Use the fresh comparison below
to assess generalisation.

The scanner distinguishes possessive *suas* from glides, compares alternate
readings of *aere* and *sueti*, and ranks ambiguous nuclei using a small
original quantity lexicon. Explicit vowel marks and length by position
take precedence. Several conflicting vowel lengths or an unusual closing
rhythm with weak support can cause abstention on unmarked input.

| Plain Latin controls | Previous false positives | Current false positives |
| --- | ---: | ---: |
| Six original examples, included in development | 2/6 | 0/6 |
| All development prose | 15/30 | 3/30 |
| Separate sentences written after freezing the filter | 10/24 | 5/24 |

These project sentences are short prose examples of varying lengths.
They do not estimate the error rate on running prose. The scanner still
expects the reader to select verse.

## Earlier caesura evaluation at PR 21

The [Hypotactic description](https://hypotactic.com/latin/about.html) explains
that many caesurae are generated dynamically. The converter uses the CC BY
syllable and word annotations, without running the site's scripts. The scanner
receives only unsegmented words with punctuation hidden and Latin macrons
removed. A candidate is a word boundary after the first long of foot three
or four, or after the first short of a third-foot dactyl. Elided endings do
not qualify. The prediction prefers the first long of foot three, then the
third-foot short in Greek or the fourth-foot long in Latin.

| Source | Lines | Five feet exact | One possible cut | One punctuated cut | Explicit source mark |
| --- | ---: | ---: | ---: | ---: | ---: |
| Vergil, Aeneid 6 and Ovid, Metamorphoses 5 | 1,573 | 1,448 | 556/583 | 358/472 | 62/64 |
| Vergil, Aeneid 7, confirmation | 807 | 741 | 308/318 | 127/188 | 59/66 |
| Homer, Iliad 6 and 12 | 967 | 957 | 466/470 | 146/167 | None available |

The first Latin run yielded 1,447 exact schemes and 555 unambiguous hits.
Review of Met. 5.660 corrected the lexical hint for *fēcit*. The table gives
the rerun. Aeneid 7 was scored only after this correction. No Greek examples
were used to tune the scanner during this evaluation.

The three denominators overlap. A candidate hit requires the exact foot,
offset within that foot, active syllable count and preceding word index.
With only one possible cut this measures structural alignment. The punctuation
column tests agreement with editorial pauses hidden from the predictor.
On the harder subset with multiple candidates and one punctuated break the
scores were 240/346, 69/127 and 92/112 respectively, in table order.
Sparse literal `caesura` tags are scored separately by syllable and word.
Their selection is uneven and they may be machine-generated. None of these
measures establishes a single authoritative reading of ambiguous lines.
Abstentions count as misses.

The source and credit below apply to these five additional HTML files too.
The converter checks pinned digests, strips markup, counts elided syllables
only in the text, rejects incomplete scans and deduplicates against earlier
fixtures and benchmarks. Latin discarded 13 invalid lines and 3 duplicates.
Greek discarded 33 duplicates. Keep the attribution with derived JSONL.

## Earlier Latin evaluation at d9fa332

Dart 3.14.5 on Linux ran both production scanners. The Latin comparison uses
the same input for the previous implementation (`e0c5bba`) and the revision at `d9fa332`.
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
for book in aen3 met2 aen4 geo2 met3 lucan1 lucretius2 aen6 met5 aen7 iliad6 iliad12 aen8 met7 iliad8 aen9 met9 lucan2 aen10 aen11 met10 lucan3 aen12 met11 met12 lucan4 lucan5; do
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
for split in la grc confirm latin_next greek_next latin_mixed latin_final latin_check; do
  python3 tool/prepare_caesura.py "$work" "$split" > "$work/$split.jsonl" || exit 1
done
cd packages/folio_tools
dart run tool/evaluate_caesura.dart la "$work/la.jsonl"
dart run tool/evaluate_caesura.dart la "$work/confirm.jsonl"
dart run tool/evaluate_caesura.dart grc "$work/grc.jsonl"
dart run tool/evaluate_caesura.dart la "$work/latin_next.jsonl"
dart run tool/evaluate_caesura.dart grc "$work/greek_next.jsonl"
for split in latin_mixed latin_final latin_check; do
  dart run tool/evaluate_caesura.dart la "$work/$split.jsonl"
  dart run tool/evaluate_caesura.dart la-mixed "$work/$split.jsonl"
done
dart test test/evaluate_caesura_test.dart
dart run tool/evaluate_hexameter.dart la "$work/dev.tsv"
dart run tool/evaluate_hexameter.dart la "$work/test.tsv"
dart run tool/evaluate_hexameter.dart grc "$work/greek.tsv"
dart run tool/evaluate_hexameter.dart la test/data/latin_verse.tsv
dart test test/evaluate_hexameter_test.dart
```

Each five-foot report includes totals by book, correct counts per foot, incorrect guesses beside the
reference keys and unresolved IDs. To evaluate another collection supply a
UTF-8 TSV with no header, one unique reference, five-letter key and plain
verse per row. Keep the keys out of the input text.
