# Latin word study

Tapping *creavit* in Genesis 1:1 suggests *creāvit* from *creo*, perfect
indicative active, third person singular. The browser and native reader use
the same offline stem index. A suggestion can also supply a fallback key
for the installed dictionaries. The reader keeps the edition, search text,
learning data and supplied grammatical analyses intact.

## Coverage and sources

The offline index combines stem records with reusable inflection tables from
[Whitaker’s WORDS](https://github.com/mk270/whitakers-words/tree/e958a5bbc17327884dacfcfe8ec5df789a30eaa4).
The upstream permission for program and data is in [NOTICE](../NOTICE).
Rebuild with `python3 tool/latin_verbs.py /path/to/DICTLINE.GEN /path/to/INFLECTS.LAT`.
The generator checks both file digests. It selects frequency classes
A through E for supported paradigms, common inflections in A and B, and
a small supplement of biblical forms. The generated index has 42,779
stem records, 157 inflection tables and 480 grammatical labels. The
reader loads stem groups by initial letter on demand.

Open **Latin dictionary** in word study or Lookup to download Whitaker’s
WORDS. For a previous installation, choose **Update Whitaker's WORDS**
in the same menu. This rebuilds articles from the same pinned source,
including ordinal and adverbial entries and *uterque*. The importer also
corrects the transposed definitions for *thronus* and *Threnus*.
Reproduce the 16-headword article check with the pinned file on disk.

```sh
FOLIO_DICTLINE=/path/to/DICTLINE.GEN dart test packages/folio_import/test/words_lexicon_test.dart
```

The inspector offers noun, adjective, pronoun, numeral and verb analyses.
These include participles, active and passive forms, indicative and subjunctive
moods, imperatives, infinitives and irregular verbs such as *sum*, *fero* and
*fio*. It can split off *-que* in *dixitque* or *-cum* in *tecum* when a
direct reading is unavailable. It preserves compatible readings, e.g.
*legimus*, and ranks these by frequency class and grammatical form.
The list describes possible forms in isolation. Context, rare spellings
and forms outside the selected paradigms still require interpretation.
The Genesis 1:1–3 tests check coverage as well as specific readings,
including *ferebatur*, *fiat* and *facta*.

Set `CRISPNLP_EXECUTABLE` to an absolute path ending in `crispnlp`
(`crispnlp.exe` on Windows) to use the full CLI and see its returned
lemmas and features. The standalone `crisp-ar` helper remains supported.
On systems with the native helper, the reader offers the same optional
CrispNLP v3 models as passage study. A prediction runs on the complete
passage and uses UTF-8 byte ranges to show the selected occurrence.
If token boundaries disagree, the full passage prediction stays visible.
The MIT models registered in the app supply contextual word classes and
dependencies. The optional [Latin charter layers](https://github.com/CrispStrobe/CrispNLP#use-corpus-specific-pos-lemma-and-morphology)
use share-alike data and are outside the store build.

## Vowel length

The suggested spelling marks known inflectional quantities. An unmarked
stem vowel can have unknown length. The current [crisp-diacritics](https://github.com/CrispStrobe/crisp-diacritics)
fonts supply Hebrew, Greek and Arabic marks. A Latin font would still
need independent evidence for stem lengths and contextual decisions such
as *legimus* versus *lēgimus*. Keep partial marks in the inspector until
a permissive quantity lexicon and independent tests on prose and verse
support an optional display layer. Verify copy, search and token offsets
against the original before exporting any contextual substitutions.

## Sentence study

Open **Study this sentence** from the passage or selected word. Sentence
navigation follows punctuation within the passage. Choose **Predict syntax**
to download a Latin model and run it locally. The arrows point to governing
words. Edition tags, offline candidates and predictions remain distinct.
For local Flutter web development, run
`python3 tool/web_crispnlp.py app/web/crispnlp` before starting Flutter.
Release builds stage the pinned runtime automatically. The browser fetches
the runtime on first use and runs inference in a separate worker.

## Measuring coverage

Run these commands from the repository root with local copies of the inputs.

```sh
dart tool/latin_coverage.dart /path/to/latVUC_usfm.zip
dart tool/latin_coverage.dart /path/to/la_proiel-ud-test.conllu
```

The Vulgate archive (SHA-256 `ae12bacfab45884bde5a5583a6da07d2403b85d5d5ae22277150e332003af907`)
yielded candidates for 597,081 of 612,221 tokens (97.5%) and 41,285 of
46,396 distinct forms. Of all tokens, 301,766 had multiple candidates.
The initial verb index in 326994ab covered 81,229 tokens (13.3%).
Expanding the vocabulary, ordinals and irregular verbs added 6,413
covered tokens since a5581b06. Remaining misses include proper names,
variant spellings and irregular plurals.

On the [Latin PROIEL r2.14 test file](https://github.com/UniversalDependencies/UD_Latin-PROIEL/blob/r2.14/la_proiel-ud-test.conllu)
(SHA-256 `9d028d664480263b5de5c123f4a6f35600ca1b42baa3ecab25e8ba187ef9ee1d`),
the offline lookup used the supplied token boundaries, skipping punctuation,
missing lemmas and non-integer IDs.

| Measure | Count | Rate |
|---|---:|---:|
| At least one candidate | 13,773 / 14,091 | 97.7% |
| First lemma matches | 12,513 / 14,091 | 88.8% |
| Any lemma matches | 13,311 / 14,091 | 94.5% |
| One candidate matches lemma and every selected annotation | 6,292 / 9,834 | 64.0% |

Lemma comparison uses Latin folding. The final row requires at least one
annotation for case, gender, number, person, mood, voice or tense. Values
must match literally, so differences in annotation conventions count as
misses. These figures measure lexical candidates only. PROIEL includes
biblical material. Contextual ranking, dependency parsing and performance
on other genres each need separate evaluation.

## Contextual ranking in sentence study

After **Predict syntax**, the reader ranks the offline readings of each
ambiguous word that exactly matches the model’s text and UTF-8 byte range.
Part of speech gets the most weight, followed by case from grammatical
role or a governing preposition. Agreement with the head can break ties
when its compatible readings share a feature. For example, *cælum* as a
direct object moves the accusative above the nominative. All choices remain
available. Hiding predictions restores the original order. Edition
annotations and dictionary entries remain unchanged.

To reproduce the comparison with the distilled Latin v3 model, supply the
same PROIEL file as above and the downloaded GGUF model. Run from the
repository root with Node 20 or later. Keep the temporary predictions local
because they include corpus text.

```sh
python3 tool/web_crispnlp.py build/crispnlp
predictions=$(mktemp)
node tool/latin_predict.mjs "$corpus" "$model" > "$predictions"
dart tool/latin_ranking.dart "$corpus" "$predictions"
```

The benchmark joins the annotated word forms with spaces. It excludes
six of 1,260 sentences (99 rows) where the model split words differently.
The reader checks individual words, so a mismatch does not disable ranking
for the rest of the sentence.

| First reading on aligned sentences | Lexical order | With syntax |
|---|---:|---:|
| Lemma | 12,437 / 13,992 (88.9%) | 12,704 / 13,992 (90.8%) |
| Lemma and selected features | 4,345 / 9,775 (44.5%) | 4,801 / 9,775 (49.1%) |
| Vulgate lemma | 6,388 / 6,922 | 6,474 / 6,922 |
| Other PROIEL lemma | 6,049 / 7,070 | 6,230 / 7,070 |

The model matched 11,397 part-of-speech tags, 8,585 heads and 4,909
head–relation pairs out of 13,992 tokens. This uses exact UD labels,
including subtypes, without harmonizing annotation conventions. These
are exploratory results on a known dataset. Training overlap has not
been ruled out. Treat syntax as a suggestion, especially outside biblical
prose. A test set with documented training exclusions is still needed.

### Medieval Latin

The same commands with the [Index Thomisticus r2.14 test file](https://github.com/UniversalDependencies/UD_Latin-ITTB/blob/r2.14/la_ittb-ud-test.conllu)
(SHA-256 `a8ec8ea0c25dfcf5695875e435a92da8624203e96758ce673a27c0acda9e83e8`)
excluded 78 of 2,101 sentences (872 rows) for tokenization differences.

| First reading on aligned sentences | Lexical order | With syntax |
|---|---:|---:|
| Lemma | 20,655 / 24,919 (82.9%) | 22,441 / 24,919 (90.1%) |
| Lemma and selected features | 8,837 / 16,177 (54.6%) | 9,845 / 16,177 (60.9%) |

Of 24,919 scored words, the model matched 23,833 part-of-speech tags,
16,390 heads and 8,369 head–relation pairs. The low agreement on exact
dependency labels merits a review of label conventions and parsing errors
before relying on individual arrows. The sample covers a single corpus
and may overlap model training.
