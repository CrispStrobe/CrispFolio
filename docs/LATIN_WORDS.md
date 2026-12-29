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
yielded candidates for 599,574 of 612,221 tokens (97.9%) and 41,440 of
46,396 distinct forms. Of all tokens, 302,551 had multiple candidates.
The initial verb index in 326994ab covered 81,229 tokens (13.3%).
More names and readings for forms such as *vigesimo*, *boum*, *dæmonia*,
*unicuique* and *ejusdem* added 2,493 covered tokens since a42f98df. Remaining misses include proper names,
variant spellings and irregular plurals.

On the [Latin PROIEL r2.14 test file](https://github.com/UniversalDependencies/UD_Latin-PROIEL/blob/r2.14/la_proiel-ud-test.conllu)
(SHA-256 `9d028d664480263b5de5c123f4a6f35600ca1b42baa3ecab25e8ba187ef9ee1d`),
the offline lookup used the supplied token boundaries, skipping punctuation,
missing lemmas and non-integer IDs.

| Measure | Count | Rate |
|---|---:|---:|
| At least one candidate | 13,791 / 14,091 | 97.9% |
| First lemma matches | 12,534 / 14,091 | 89.0% |
| Any lemma matches | 13,334 / 14,091 | 94.6% |
| One candidate matches lemma and every selected annotation | 6,304 / 9,834 | 64.1% |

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
| Lemma | 12,458 / 13,992 (89.0%) | 12,725 / 13,992 (90.9%) |
| Lemma and selected features | 4,334 / 9,775 (44.3%) | 4,796 / 9,775 (49.1%) |
| Vulgate lemma | 6,402 / 6,922 | 6,488 / 6,922 |
| Other PROIEL lemma | 6,056 / 7,070 | 6,237 / 7,070 |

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
| Lemma | 20,726 / 24,919 (83.2%) | 22,512 / 24,919 (90.3%) |
| Lemma and selected features | 8,860 / 16,177 (54.8%) | 9,874 / 16,177 (61.0%) |

Of 24,919 scored words, the model matched 23,833 part-of-speech tags,
16,390 heads and 8,369 head–relation pairs. The low agreement on exact
dependency labels merits a review of label conventions and parsing errors
before relying on individual arrows. The sample covers a single corpus
and may overlap model training.


## Reading uncertain dependencies

The [CrispEmbed training label map](https://github.com/CrispStrobe/CrispEmbed/blob/6efa82776b68839f06cd112fe733bac978c4fdeb/tools/nlp/prepare_ud.py#L20)
keeps 11 specific relations. It strips subtypes and assigns other roles to
`other`. This accounts for many missing labels even when the predicted
head is right.

For Latin, the reader displays **Possible role** when a local rule can
suggest a determiner, numeral, copula, clause marker or discourse particle.
For example, *est* tagged as an auxiliary with a predicate adjective
can be a copula. With a verb as its head, the same word may instead be
part of a passive construction, so the rule abstains. **Role unspecified**
means there is insufficient evidence. No rule alters the governor,
raw JSON, edition tags or ordering of readings.

The table evaluates only the cases where a rule made a suggestion. The
last column requires the predicted arrow to be correct too. PROIEL and
Index Thomisticus informed rule selection. The rules were fixed before
running the Latin Perseus comparison. These measurements do not establish
whether the underlying model saw the texts during training.

| Corpus | Unspecified by model | Suggestions | Correct role | Correct role and head |
|---|---:|---:|---:|---:|
| PROIEL | 4,306 | 1,325 | 1,117 (84.3%) | 849 (64.1%) |
| Index Thomisticus | 9,200 | 3,611 | 3,293 (91.2%) | 2,344 (64.9%) |
| Latin Perseus | 2,514 | 592 | 521 (88.0%) | 413 (69.8%) |

For [Latin Perseus r2.14](https://github.com/UniversalDependencies/UD_Latin-Perseus/blob/r2.14/la_perseus-ud-test.conllu)
(SHA-256 `f3ab16b8ab74e0a66906dcdba2047ea97f7622453dc9b19556e4cd843d5d58f2`),
all 939 sentences aligned. Of 9,120 scored words, the lexical order
gave the right first lemma for 7,741 and the contextual order for 7,820.
The corresponding counts for lemma plus selected features were 2,934
and 3,317 out of 6,889. The model matched 7,710 part-of-speech tags,
5,252 heads and 2,960 head–relation pairs before any suggestions.

### Sentence boundaries

The PROIEL alignment exclusions included abbreviations such as *Kal.*
and *Decembr.*. The Index Thomisticus exclusions included *ethic.*,
*eccli.* and *ioan.*. In sentence study a short list of reference
abbreviations followed by a number, including a Roman numeral, now
stays with the surrounding clause. This affects the reader’s sentence
navigation. Model evaluation still uses the supplied sentence boundaries
and excludes tokenization mismatches.
