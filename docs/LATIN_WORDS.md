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
