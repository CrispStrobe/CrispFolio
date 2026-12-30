# Latin analysis across editions

Word and sentence study both call `latinReadingsAt`. The reader first tries
the regular dictionary, irregular forms, contractions and enclitics. If all
miss, a second, lazily expanded index checks 10,283 class F stem records
against the same WORDS inflection tables. This keeps established readings
ahead of rare alternatives. The [name lexicon](LATIN_NAME_LEXICON.md)
separates reusable paradigms and article aliases from historical identity.
It has 477 records, 14 paradigms and 1,107 form readings. Of the records,
164 have original English, French and German glosses.

If no entry matches, the reader labels spelling-based hypotheses separately.
After established variants, the [broader medieval spelling search](LATIN_HYPOTHESES.md)
requires one substitution and agreement on a single lemma among eligible
dictionary hits. The longest supported ending supplies the fallback. A generator learns the
ending, restored lemma ending and grammatical label from WORDS. Each
distinct lemma has one vote per rule. The 3,337 retained rules have at
least 30 supporting lemmas for the strongest reading, one citation ending
and at most four plausible analyses. The retained alternatives together
account for at least 90% of votes for the ending. These are selection
thresholds, not probabilities of correctness. A guess cannot become an
edition annotation, a dictionary article, a quantity source or a coverage hit.

The [candidate audit](LATIN_CANDIDATES.md) measures the subsequent
pronoun update and separates absent features from conflicting values.
The tables below retain their original comparison baselines.

## Context and optional syntax

A preposition can favor the same case across many nouns and adjectives.
A greeting or imperative can favor the vocative of different names.
The rules stop at passage boundaries and punctuation, allowing a comma
for direct address. The existing more specific phrase rules remain in
the comparison baseline.

The small case model was trained by counting adjacent words in Genesis
through 2 Chronicles, excluding intervening punctuation. These 14 books
belong to the public-domain Clementine Vulgate archive pinned by the
trainer. A word can supply a training label only when all its regular
readings are nouns, pronouns or adjectives and agree on the case.
The 28,900 observations produced 151 stored preceding-word contexts.
The reader uses a stricter threshold of at least 20 observations and 90%
agreement. It uses this evidence only for nouns without a stronger cue
and only to reorder existing readings within the same lemma and class.
This model cannot predict a complete dependency tree.

**Predict syntax** adds the existing distilled CrispNLP model locally.
The reader checks the original UTF-8 token range and spelling before
attaching a prediction. A user choice belongs to the selected occurrence.
It takes priority over automatic order. Edition labels stay separate.

## Measurements

The [per-class report](benchmarks/latin-pipeline-r214.json) contains aggregate
measurements and source hashes. The diagnostic emits JSON lines with the
input digest, time for the
scoring loop, strict and mapped counts by part of speech, candidate
gaps and separate spelling guesses. The loop performs several lookups
per token, so its duration is not a measurement of app latency.
The rare stem index and the spelling, case and vowel models occupy
250,755 bytes of generated Dart source before compilation. The pinned
case model regenerates byte for byte from the archive.

The following baseline results use six UD Latin r2.14 test files. Each match
requires the first lemma after Latin folding and all supplied values for
case, gender, number, person, mood, voice and tense. The denominator
includes only words with at least one such feature. Each column uses the
same expanded lexical inventory. The last column also maps explicit
past plus perfective or imperfective aspect to the corresponding WORDS
tense. A bare past stays unchanged.

| Corpus | Tagged | Lexical | Previous phrase rules | General rules added | Learned case added | With tense mapping |
|---|---:|---:|---:|---:|---:|---:|
| PROIEL | 9,834 | 4,383 | 4,407 | 4,473 | 4,486 | 5,501 |
| ITTB | 16,537 | 9,119 | 9,139 | 9,301 | 9,304 | 9,505 |
| Perseus | 6,889 | 2,953 | 3,007 | 3,058 | 3,065 | 3,712 |
| LLCT | 15,689 | 3,568 | 3,568 | 3,678 | 3,681 | 4,330 |
| UDante | 7,308 | 3,409 | 3,422 | 3,493 | 3,495 | 3,566 |
| CIRCSE | 15,004 | 7,129 | 7,228 | 7,280 | 7,281 | 7,675 |
| Total | 71,261 | 30,561 | 30,771 | 31,283 | 31,312 | 34,289 |

The general rules and trained case preferences gained 556 matches and
lost 15. The extra 2,977 matches from mapping reflect scoring conventions.
The rare index supplied candidates for 388 previously uncovered tokens.
135 contained a strict match. Separately, spelling hypotheses included
the reference lemma for 656 of 1,129 proposed tokens and all selected
features with the lemma for 545. In LLCT only 314 of 677 proposed tokens
included the expected lemma. A plausible ending is weak evidence.

The [case audit](LATIN_CASE_AUDIT.md) accounts for all 15 losses.
The [expanded spelling search](LATIN_HYPOTHESES.md) now recovers 960
lemmas and 744 strict matches across 1,456 proposals, with lower lemma
precision on four corpora. The [additional evaluation](LATIN_HOLDOUT.md)
covers two more Seneca plays and four sixth-century prose samples.

The syntax comparison below starts with the new offline order. It retains
only sentences with exactly matching tokenization and uses strict labels.
The PROIEL run used the pinned WebAssembly model. The ITTB and Perseus
runs replayed local prediction files after verifying the sentence text.

| Corpus | Aligned tagged words | Offline | With syntax | First lemma with syntax, all aligned words |
|---|---:|---:|---:|---:|
| PROIEL | 9,775 | 4,463 | 4,845 | 12,761 / 13,992 |
| ITTB | 16,177 | 9,082 | 9,933 | 22,651 / 24,919 |
| Perseus | 6,889 | 3,065 | 3,354 | 7,856 / 9,120 |

These are development comparisons. The new trainers do not take UD
labels. Several treebanks have informed reader development and the
upstream CrispNLP training exclusions have not been independently
verified. Keep future author and work holdouts outside these sources,
recording author, work, edition, licence, digest and any parallel text
overlap before opening their labels. Independent sense selection and
coverage of patristic and Neo-Latin works remain unverified.

The [two-work transfer test](LATIN_AUTHORS.md) checks all 87 source
entries listed in the distilled Latin expansion receipt. Strict agreement
rose from 6,540 to 6,895 of 13,910 tagged words with syntax. The screen
does not establish the training history of every upstream component.

## Vowels and interoperability

The original text always stays visible. **Show long vowels** adds a
preview containing only marks shared by the readings. **Include predicted
lengths** uses the first contextual reading plus lexical evidence from
the verse scanner and a model of repeated words and endings trained on
D’Ooge before the evaluation lessons. Three agreeing occurrences are
required for a word and 20 for an ending. A disagreement vetoes the
corresponding mark. Metrical weight alone never establishes a long
vowel. A manual selection uses only that reading. The model skips names,
unknown words and letters, and preserves existing marks.

Across the four [quantity samples](LATIN_WORDS.md#checking-the-preview),
the shared preview matched 7,145 of 7,208 marks. Predicted mode matched
9,059 of 9,237. Agreement fell from 99.1% to 98.1%, with 1,914 more
matching marks. The prose material shares an editor and vocabulary with
training. These samples evaluate isolated words, without sentence context.

The [paired macron evaluation](LATIN_MACRONS.md) measures the additional
marks separately. On a different textbook, contextual predictions with
CrispNLP matched 1,058 of 1,083 extra marks. Three new verse books yielded
975 matches among 1,060 extra marks with isolated word readings.

Editors using crisp-diacritics can call the generic adapter with its
`TextChange` constructor. The token offset is a UTF-16 string index.
CrispNLP byte offsets must be converted before using this interface.

```dart
final changes = latinQuantityChanges(
  word, readings, TextChange.new, offset: tokenStart, predict: true,
);
final preview = applyChanges(original, changes);
```

## Reproduction

Use the [pinned dictionaries and samples](LATIN_WORDS.md) and a local
checkout of the test corpora. The training commands and the diagnostic
accept different inputs. Keep the text and model prediction files local.

```sh
python3 tool/latin_names.py --check
python3 tool/latin_verbs.py "$DICTLINE" "$INFLECTS" --rare
python3 tool/train_latin_analogy.py > /tmp/analogy.dart
python3 tool/train_latin_quantity.py "$DOOGE" > /tmp/quantity.dart
dart tool/train_latin_context.dart "$VULGATE" > /tmp/context.dart
cmp /tmp/analogy.dart packages/folio_core/lib/src/latin_analogy.g.dart
cmp /tmp/quantity.dart packages/folio_core/lib/src/latin_quantity_patterns.g.dart
cmp /tmp/context.dart packages/folio_core/lib/src/latin_case_model.g.dart
dart tool/latin_diagnostic.dart "$UD"/*-test.conllu
node tool/latin_predict.mjs "$CORPUS" "$MODEL" > "$PREDICTIONS"
dart tool/latin_ranking.dart "$CORPUS" "$PREDICTIONS" --context
dart tool/latin_quantity_eval.dart --predict "$VERSE2" "$DOOGE" "$VERSE3" "$LETTERS"
```
