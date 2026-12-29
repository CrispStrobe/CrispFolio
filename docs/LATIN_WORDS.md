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
The generator checks both file digests. It selects verb entries in frequency
classes A through E, other entries in A through D and common inflections
in A and B. The reader loads stem groups by initial letter on demand.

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
yielded candidates for 583,209 of 612,221 tokens (95.3%) and 39,137 of
46,396 distinct forms. The verb index in 326994ab covered 81,229 tokens
(13.3%). Of all tokens, 290,008 had multiple candidates.

On the [Latin PROIEL r2.14 test file](https://github.com/UniversalDependencies/UD_Latin-PROIEL/blob/r2.14/la_proiel-ud-test.conllu)
(SHA-256 `9d028d664480263b5de5c123f4a6f35600ca1b42baa3ecab25e8ba187ef9ee1d`),
the offline lookup used the supplied token boundaries, skipping punctuation,
missing lemmas and non-integer IDs.

| Measure | Count | Rate |
|---|---:|---:|
| At least one candidate | 13,354 / 14,091 | 94.8% |
| First lemma matches | 12,084 / 14,091 | 85.8% |
| Any lemma matches | 12,868 / 14,091 | 91.3% |
| One candidate matches lemma and every selected annotation | 6,105 / 9,834 | 62.1% |

Lemma comparison uses Latin folding. The final row requires at least one
annotation for case, gender, number, person, mood, voice or tense. Values
must match literally, so differences in annotation conventions count as
misses. These figures measure lexical candidates only. PROIEL includes
biblical material. Contextual ranking, dependency parsing and performance
on other genres each need separate evaluation.
