# Latin word study

See [Latin analysis across editions](LATIN_PIPELINE.md) for the current model, spelling hypotheses, predicted macrons and six-corpus evaluation.

Tapping *creavit* in Genesis 1:1 suggests *creāvit* from *creo*, perfect
indicative active, third person singular. The browser and native reader use
the same offline stem index. A suggestion can also supply a fallback key
for the installed dictionaries. The reader keeps the edition, search text,
learning data and supplied grammatical analyses intact.

## Choosing a definition in a sentence

Open **Study this sentence** and turn on **Glosses**. With an installed Latin
lexicon, open **Default glosses**, choose the dictionary and tap the book
beside a word. For *creavit*, the Georges 1843 excerpts show the four senses
of *crĕo* separately from the article for *Crĕo od. Crĕon*. Tap a definition
to use it for that occurrence. Undo returns it to automatic suggestions.
Switching dictionaries keeps your choices while the passage stays open.
Changing the grammatical reading clears that word’s choice.

When a word could belong to different dictionary entries, use **Reading**
to choose the analysis before asking for a contextual meaning. For example,
*legi* can belong to the verb *lego* or the noun *lex*. If you run **Syntax**,
Folio can use a matching word class to narrow the request to a single lemma.
Hiding syntax removes that evidence. An explicit reading takes priority.

If Georges reports no clear meaning, **Choose a dictionary** opens the
installed Latin lexicons. Choose one and tap the book beside the word
to read its article. This does not send the sentence again.

Lookup works offline. The optional model skips manually glossed targets.
It can still receive the surrounding sentence when you request analysis.
Edition glosses stay read-only. Reimport a private TEI dictionary to enable
selection of marked definitions and translations. Older imports and plain
text dictionaries still show articles. The bundled Georges excerpts cover
selected entries only.

## Coverage and sources

The offline index combines stem records with reusable inflection tables from
[Whitaker’s WORDS](https://github.com/mk270/whitakers-words/tree/e958a5bbc17327884dacfcfe8ec5df789a30eaa4).
The upstream permission for program and data is in [NOTICE](../NOTICE).
Rebuild with `python3 tool/latin_verbs.py /path/to/DICTLINE.GEN /path/to/INFLECTS.LAT`.
The generator checks both file digests. It selects frequency classes
A through E for supported paradigms, common inflections in A and B, and
a small supplement of biblical forms. The supplement includes 23 reviewed
class F headwords, the class N verb *pertranseo* and the assimilated
stems of *adsumo*. The regular index has 42,842
stem records, 158 inflection tables and 481 grammatical labels. The
reader loads stem groups by initial letter on demand. The additional
class F index supplies 10,283 stem records for previously unknown forms.
See the [name lexicon](LATIN_NAME_LEXICON.md) for the generated name tables.

Open **Latin dictionary** in word study or Lookup to download Whitaker’s
WORDS. For a previous installation, choose **Update Whitaker's WORDS**
in the same menu. This rebuilds articles from the same pinned source,
including ordinal and adverbial entries and *uterque*. The importer also
corrects the transposed definitions for *thronus* and *Threnus*.
Reproduce the 55-headword article check with the pinned file on disk.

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

### Homographs in word study

For texts without complete lemma annotations, Word study separates spellings
with one candidate lemma from spellings with several. The selected word
determines which group opens. Change the lemma with the dropdown and use
the same group for counts, examples and the full concordance. A supplied
lemma resolves that occurrence only. Guesses leave the alternatives open.
Two tenses of *legimus* still count once under *lego*.

The Clementine Vulgate has 136 candidates for *creo*. The index finds a
single lemma for 64 and multiple lemmas for 72. The latter include all 40
candidates for *creatura*, which could also be future active participles.
These counts measure dictionary ambiguity, not contextual accuracy.

In passage study, *creatura*, *creaturae* (also *creaturæ*) and
*creaturam* open on the noun. The participle remains available and a
model can put it first. A supplied lemma takes precedence. The glosses
link to separate Georges entries for [*creatura*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_013163),
[*creator*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_013161)
and [*creo*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_013203).

The development sample uses all 14 CoNLL-U files from UD Latin r2.14
[ITTB](https://github.com/UniversalDependencies/UD_Latin-ITTB/tree/r2.14),
[PROIEL](https://github.com/UniversalDependencies/UD_Latin-PROIEL/tree/r2.14),
[Perseus](https://github.com/UniversalDependencies/UD_Latin-Perseus/tree/r2.14),
[LLCT](https://github.com/UniversalDependencies/UD_Latin-LLCT/tree/r2.14)
and [UDante](https://github.com/UniversalDependencies/UD_Latin-UDante/tree/r2.14).
All 378 examples of the three spellings are nouns. Isolated lookup
returned *creo* first throughout. Passage lookup chose *creatura* first
378 times and matched case, gender and number 290 times. For example,
*omnes creaturæ* favours nominative plural, *omni creaturæ* dative
singular and *a creatura* ablative singular. Without a local cue,
*creaturæ* defaults to genitive singular, as in Revelation 3:14.
This sample informed the ranking and cannot measure how often a real
participle would be missed. The participle regression test is synthetic.

To compare the same tokens, put the 14 files in one directory and run
the following command. The reader receives the sentence tokens, including punctuation, and
the distinct spellings from the same file. Each file is evaluated as
a separate edition. The tool uses the annotations only for scoring.

```sh
dart tool/latin_phrase_eval.dart creatura,creaturae,creaturam /path/to/ud-latin/*.conllu
```

### Optional analysis models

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

## Reading hints and German articles

Word study and **All dictionaries** offer hints for 267 headwords in
English, German and French. The interface language determines the gloss.
A supplied gloss takes precedence. If the edition identifies a lemma,
the reader restricts the hint to that lemma. For an unannotated word it
tries the spelling and then the candidate lemmas in order. A match can
be ambiguous. For example, *dico* alone does not distinguish *dīcere*
from *dicāre*. The reader shows both when it cannot decide.

The generator retains 319 links between stems and inflection tables
for 58 lemmas with more than one active infinitive. It uses the same
WORDS rules for full forms, enclitics and contracted perfects. For
example, *dixitque* leads to *dīcere* (say) and *dicavit* to *dicāre*
(dedicate). In *dicat*, an edition’s indicative or subjunctive tag can
distinguish the two. The two tenses of *legimus* both lead to *legere*
(read, gather), while *legaverunt* leads to *lēgāre* (bequeath, entrust).
*Appellāre* and *appellere* also have separate hints. Matching German
infinitives and WORDS articles use these distinctions. WORDS keeps
other articles accessible.

*Voluit* and *vult* lead to [*velle*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_054510)
(want), while *volavit* leads to [*volāre*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_054509)
(fly). The spelling *volent* fits both the future indicative of *velle*
and the present subjunctive of *volāre*. An edition mood tag distinguishes
them. Without it, word study offers both and sentence study pairs each
meaning with its grammatical reading.

For *populus*, the reader uses an explicit gender or marked first vowel
to distinguish people from a poplar tree. In sentence study each gloss
stays with the corresponding grammatical reading. Unmarked words can
still have several interpretations.

In the Clementine Vulgate, *Setim* occurs 27 times after forms of
*lignum* for acacia wood (see [Exodus 25](https://bible.usccb.org/bible/exodus/25))
and three times after *de* for the place Shittim ([Joshua 2](https://bible.usccb.org/bible/joshua/2),
Joshua 3 and Micah 6). Word and sentence study use the preceding word
within a passage, stopping at punctuation. Standalone lookup keeps both
meanings. These 30 occurrences informed the rule and are not an independent test.

The reader recognizes *ephi* and *gomor* as dry measures and *hin*
and masculine *batus* as liquid measures (see [Ezekiel 45](https://bible.usccb.org/bible/ezekiel/45)
and Exodus 16:36). Feminine *batus* means bramble. When gender is
unknown, the reader offers both meanings.

The offline index also reads seven WORDS entries that supply only
a comparative or superlative stem. For example, *interiora* leads to
*interior* and *pessimis* to *pessimus*. The adverb *interius* belongs
to *intra*. Without an edition lemma, word study offers both the adverb
and the adjective for *interius*. Likewise, *prius* can be an adverb
or the neuter of *prior*. When their dictionary frequencies tie, the
exact adverb entry comes first before syntax ranking.

Vulgate *thuribula* and *hæreditabunt* retain their original spelling
while pointing to *turibulum* and *heredito*. The reader checks both
halves of intensive pronouns for case and number. For example,
*vosmetipsos* is accusative plural and *temetipsum* accusative singular.

In John 20:1 the reader ranks *Magdalene* as nominative after *Maria*.
In Mark 16:9 it ranks the dative first after *Mariæ*. Both readings
remain available under *Magdalena*. The preference uses only the
adjacent word within the same passage and stops at punctuation.

*Superhumeralis* in Exodus 28:12 leads to the WORDS entry *superumerale*
and the [Georges entry with h](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_049299).
The index also recognizes *rugiet* as future indicative of *rugio* and
both *pertransivit* and *pertransiit* as perfect forms of *pertranseo*.

In 1 Chronicles 24:13, *tertiadecima* and *decimaquarta* mean
“thirteenth” and “fourteenth”. The reader recognizes joined ordinals
from thirteenth to nineteenth with both parts inflected in either order.
It also preserves the fixed stems in WORDS. When an article for the
regular compound is missing, *decimoquinto* can find *quintadecimus*
and *octavadecima* can find *octavodecimus*. These are inferred matches.

*Repererunt* in Genesis 26:19 has the same perfect analysis as
*reppererunt*. The shorter perfect stem also makes *reperit* ambiguous
between present and perfect. Word study keeps both [*heres*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_023041)
and [*haereo*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_022637)
for *hæres* in Genesis 15:3. The spelling alone does not distinguish them.

For *zelatus sum* the reader includes the deponent
[*zelor*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_054747)
alongside [*zelo*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_054746).
Both share a participle. Only *zelo* supplies the active perfect *zelavi*.
The noun *zelus* also has an oblique form *zelo*.

Ten impersonal citation forms, including *decet*, *licet* and *oportet*,
now have infinitive lookup keys and perfect-system readings. For instance,
*decuerit* can be future perfect indicative or perfect subjunctive.
*Titus* 2:1 also has the plural *quæ decent*. The active perfect stems
of [*piget*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_038320)
and [*pudet*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_041434)
follow Georges where WORDS lacks a stem.

The generator accepts *mistum* alongside *mixtum* for
[*misceo*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_031740).
It uses the neuter paradigm for
[*stercus*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_047847)
so that *stercora* reaches the same dictionary article. The reader also
recognizes *Cyri*, *Menelaum* and *Jasonis*. The last two have name
hints without links to articles about Greek mythology.

The **Georges (de)** button uses 283 distinct article identifiers in the external German
dictionary. Opening the link loads the dictionary site, including
its four data files. No request goes to the site during word analysis.
The URL carries a numeric fragment, with no passage or reader state.
The [online edition](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_013203)
and its [article index](https://github.com/Poliorcetes/Georges-Lateinisch-Deutsch/tree/12133d2db3984d951fa40942a836130cb64469fe)
were checked for the headwords. CrispFolio includes independently written
glosses and link identifiers only. The site can change its identifiers.

All nine missed German Wiktionary lookups in the sample below have
reading hints and Georges links. For instance, *assumpsit* has the WORDS
lemma *adsumo* and links to [*assumo*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_004963).
These links do not change the German Wiktionary pack or its score.

On the Vulgate archive below the previous 47 hints matched 167,918
tokens (27.4%). The expanded set matched 393,158 (64.2%), including
347,603 (56.8%) with a Georges link. The expanded set uses the
unannotated lookup order. These are availability
counts, with no assessment of contextual senses.

### Biblical names

Word and sentence study have 160 biblical and four classical name hints in English,
German and French. The name hints follow a supplied lemma and word
class, or the first reading when the edition supplies neither.
For example, *Danieli* in Daniel 1:9 leads to the dative of
[*Daniel*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_014054).
*Samuelis* leads to the genitive of
[*Samuel*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_044726).
The bare names do not acquire a case from the spelling alone.

*Emath* can denote the city or the surrounding region. *Esther*,
*Helcias*, *Merari* and *Nun* receive personal name hints. In the
Clementine Vulgate, *Nun* occurs 30 times as a name and seven times
as the letter נ. For example, Joshua 1:1 names Joshua's father, while
Psalm 118:105 starts a stanza.

Word and sentence study check the verse reference, position and
spelling for all 22 Hebrew letters in Psalm 118 (119) and Lamentations
1–4. The check allows the introductions before *Aleph*, the reversed
order of *Phe* and *Ain* in Lamentations 2–4 and the three verses per
letter in chapter 3. The coverage tool found all 154 headings and reports them separately.
Isolated lookup still treats *Res* as a Latin word.

The Vulgate uses bare *Satan* as a name in Job 1:6 and lowercase
*satan* for an adversary in 1 Kings 5:4. Both readings remain available.
In *Vade Satana* and *Vade retro me Satana*, direct address puts the
vocative first. In *tentabatur a Satana* the ablative stays first.
PROIEL splits Matthew 16:23 before *Satana scandalum es mihi*. A
second-person *es* after the intervening word also signals direct
address at the start of a passage.

The city [*Antiochia*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_003468)
takes the ablative in *ab Antiochia* and *in oppido Antiochia*.
For *demorabantur Antiochiæ* the reader suggests the locative
(“at Antioch”) first. PROIEL labels this form genitive in Acts 15:35.
The reader retains the genitive and dative alternatives. The name
[*Machabæus*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_030075)
also links to Georges. The place *Silo* has no link to the unrelated
lowercase entry.

[Philip](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_038089)
and [Philippi](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_038085)
share a spelling in Latin. *Philippi* can mean “of Philip” or name the
Macedonian city. In John 14:9, *Philippe* addresses Philip directly.
Acts 16:12 uses the accusative *Philippos* for the city. *Philippis*
can be locative, as in Philippians 1:1, or ablative after *a* in Acts 20:6.

When an edition supplies case or number but no lemma, word and sentence
study narrow the suggested names to compatible forms. A genitive singular
tag on *Philippi* selects *Philippus*. A nominative plural tag selects
the city. Without those tags, both hints remain available. A supplied
lemma takes precedence, and a name with no known case stays possible.

*Manasse* names a son in Genesis 48:1 and a tribe in Revelation 7:6.
*Manassen* in Matthew 1:10 leads to the same entry with an accusative
reading. *Philisthiim* and *Philisthinorum* both lead to the Philistines.
*Philisthæa* in Isaiah 14:29 names their region. The hints for *Joab*
and *Ammon* have no external article link. The Georges entry for Ammon
describes an Egyptian and Libyan deity.

*Eliam* can be the uninflected name in *filia Eliam* (2 Samuel 11:3)
or the accusative of [*Elias*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_017549)
in Luke 9:19. The reader offers both unless the edition supplies a lemma.
Only the *Elias* reading links to the article for Elijah.

The hints give conventional names and short descriptions. They cannot
identify a particular person in a passage. *Judæ* keeps both *Juda* and
*Judas* unless the edition resolves the lemma. When the edition marks
*maria* as a common noun, the reader suppresses the hint for Mary.
The capitalized *Maria* of Genesis 1:10 is the accusative plural of
[*mare*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_030587).
Word study puts “seas” first after *aquarum appellavit* and retains the
personal name. The reader also looks for nearby evidence such as *inter
maria* and *maria et flumina*. In Nehemiah 9:6, *maria, et omnia quæ
in eis sunt* means “the seas and everything in them”. The plural *eis*
helps distinguish the seas from one person. The reader allows a comma
before a coordinating conjunction in this pattern. A comma followed
by *et* alone leaves the original order intact, as in *Maria, et
fratres ejus*. The rule never crosses a passage boundary. Coordination
alone changes the preferred lemma while preserving the case alternatives.

The coverage tool reports 54 occurrences of *Maria* or *maria* in
the Vulgate. The local rule puts *mare* first in all seven reviewed
sea passages and keeps the personal name first in the other 47.
The pinned distilled Latin v3 model labeled all 54 occurrences `PROPN`
when run on the reader sentences in WebAssembly. The reader keeps the
phrase ranking when this label conflicts with *mare*, while displaying
the original syntax prediction. These examples informed the rule. They measure its behavior on this
edition and cannot establish accuracy on unseen texts.

In the [five UD treebanks](#homographs-in-word-study), the first
lemma matched 50 of 53 spellings of *maria* in isolation and 53 of 53
in passage study. The reader now supplies feminine gender for the
personal name. The first reading matched lemma, case, number and gender
37 times in isolation and 50 times in context. *Cum Maria* favours
the ablative and *ne timeas, Maria* the vocative. The words *nautæ et
qui maria operantur* in PROIEL and *maria navigatis* in UDante suggest
an accusative plural. *Vasta maria* in UDante favours seas but does
not settle the case. The latter remains a case error, alongside a
standalone vocative and a name tagged accusative. These examples
informed the rules.

### Seas in poetry

The [CIRCSE r2.14 poetry sample](https://github.com/UniversalDependencies/UD_Latin-CIRCSE/blob/r2.14/la_circse-ud-test.conllu)
contains nine instances of *maria*, all tagged as accusative plural
of *mare*. Local phrase rules missed all nine. The pinned Latin v3
distilled model predicted a proper name for all nine when the sentences
were passed through `tool/latin_predict.mjs`.

For lowercase *maria*, word and sentence study now check the edition's
vocabulary when the phrase leaves the lemma open. The reader looks for
both *mare* and *maris* and at least two of *pelagus*, *fretum*, *puppis*,
*litora*, *portus* and *fluctus*. It skips this fallback if the text
contains *Mariam*, *Mariae* or *Mariæ*, including lowercase spellings.
Nearby names, titles and direct address can favour the person. A maritime
setting alone cannot rule out a personal name. Use the
[sentence menu](#sentence-study) to change a suggestion.

All nine CIRCSE tokens now rank *mare* first. The [neuter plural
case check](#neuter-plural-case) puts accusative first twice, in
*regentem maria* and *maria superauit*. The other seven still open
on nominative. Both cases remain available. These
examples informed the fallback. Run `dart tool/latin_phrase_eval.dart maria`
with the 14 development files and the CIRCSE test file. Across the 15
files the first lemma matches 62 of 62 times and the first lemma with
case, gender and number matches 52 of 62 times.

In a separate check using the reader's TEI importer, *mare* came first
for 14 of 15 spellings in [Virgil's Aeneid](https://github.com/PerseusDL/canonical-latinLit/blob/64c1f4f9bd0e152c178c4bb5903b9f7a2beae3c9/data/phi0690/phi003/phi0690.phi003.perseus-lat2.xml)
and the single instance in [Lucan's Civil War](https://github.com/PerseusDL/canonical-latinLit/blob/64c1f4f9bd0e152c178c4bb5903b9f7a2beae3c9/data/phi0917/phi001/phi0917.phi001.perseus-lat2.xml).
The capitalized *Maria* in Aeneid 6.351 still opens on the name.
These are manually reviewed lemma checks. The first readings of all
54 Vulgate occurrences stayed unchanged.

### Neuter plural case

In *verba dedit*, the singular verb makes an accusative plural object
more likely. In *verba manent*, the plural verb allows a nominative
subject. Sentence and word study can now order the same spelling
differently within one passage. The case rule only reorders two
readings of the same neuter plural noun. It preserves the other
analyses, the written text and the shared vowel preview.

The reader checks for prepositions that take the accusative, including
when one agreeing modifier intervenes. It also checks nearby active
verbs, infinitives and singular present participles. A third-person
plural verb within three words can cancel the verb cue. For instance,
in *fata subire volunt*, the subject of *volunt* can be *fata*.
The check stops at punctuation and passage boundaries. A token-aligned
CrispNLP prediction can still change the order.

Run the following command on local UD Latin r2.14 files. The annotation
selects nominative and accusative neuter plural nouns for scoring. Only
the written tokens enter the reader. Each match requires the first
reading to agree on lemma, case, number and gender. The comparison
is between isolated lookup and passage study without a syntax model.

```sh
dart tool/latin_phrase_eval.dart --neuter-plurals --show-regressions /path/to/ud-latin/*-test.conllu
```

| UD files | Nominative before → after | Accusative before → after | Combined before → after |
|---|---:|---:|---:|
| CIRCSE test | 102 → 102 / 136 | 0 → 99 / 372 | 102 → 201 / 508 |
| Perseus test | 28 → 28 / 41 | 0 → 53 / 136 | 28 → 81 / 177 |
| Other four tests | 62 → 62 / 100 | 0 → 45 / 256 | 62 → 107 / 356 |
| Four development files and Perseus train | 135 → 135 / 158 | 0 → 77 / 403 | 135 → 212 / 561 |
| Four remaining training files | 1,205 → 1,205 / 1,566 | 0 → 510 / 2,191 | 1,205 → 1,715 / 3,757 |

The other four treebanks are ITTB, LLCT, PROIEL and UDante.
All five rows informed the rules. The last row exposed three lost
nominatives. A plural form of *sum* before *ultra* now allows the
adverbial reading in *non essent ultra remedia*. An agreeing adjective
also extends the search up to five words forward for a plural passive
(*podia … alta … fabricentur*) or *esse* with plural *debeo* or *possum*
(*spatia altiora … esse debebunt*). Rechecking the same 5,359 nouns
restored those three matches and preserved all 784 accusative matches.
These figures describe the development examples for this ambiguity.
They do not estimate overall Latin grammar accuracy.

### Checking name hints

The CoNLL-U mode of `tool/latin_coverage.dart` reports how often
name hints appear in lexical order. The counts below use the r2.14 test
files linked in the benchmark sections. The labels are used for scoring
only. A lemma matches if any candidate name agrees after Latin folding.

| Corpus | Hints shown | Tagged as proper names | Proper names with matching lemma |
|---|---:|---:|---:|
| PROIEL | 161 | 161 | 156 |
| Index Thomisticus | 16 | 14 | 11 |
| Perseus | 4 | 4 | 4 |

PROIEL cites *Iacobi* and *Iacobum* under *Iacob* four times in
Mark 6:3 and Luke 6:14–16. The reader analyzes these forms under
*Jacobus*. When the edition supplies *Iacob*, the gloss keeps that
lemma and offers “James or Jacob”. The fifth difference is *Antiochia* under
*Antiochea*. Both spellings now lead to the same city article, while
the benchmark still counts all five differences. The genitive *Satanae*
in Revelation 3:9 now matches all selected features.

In Mark 6:22 the genitive *Herodiadis* refers to
Herodias and the dative *Herodi* to Herod. The three forms of Herodias
in the test file now match the lemma, case, number and gender.

The five remaining Index Thomisticus occurrences are citations of
*Isaiae*. Three carry the proper-name tag and two carry the noun tag.
All five have the lemma *Isaia*. The reader accepts that supplied lemma
for both tags and links to the [*Isaias* entry](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_027754).
The benchmark still compares the original candidate *Isaias* to *Isaia*.
The alias does not count as an exact lemma match.

Previously, 11 extra hints came from treating *Iudaeus* as a proper
name. PROIEL labels five of these forms as nouns and four as adjectives.
Index Thomisticus labels two as adjectives. The reader now uses the
separate WORDS noun and adjective paradigms. It accepts *Iudaei* as
an edition-supplied noun lemma, while *Iudaea* retains its place-name
reading. These examples informed the change. The counts measure which
tokens receive name hints, not whether the reader always chooses the
correct noun or adjective. Perseus has no examples for this list.

### Peoples, regions and ambiguous names

In Exodus 2:11, *virum ægyptium* means “an Egyptian man”. The adjective
agrees with *virum*. In Exodus 2:12, *Ægyptium* stands alone for “an
Egyptian”. Both analyses remain available. The reader uses the noun and
adjective paradigms in WORDS for *Aegyptius* and *Chaldaeus*. For
*Assyrius* it adds the regular adjective alongside the WORDS noun.
*Assyria* and *Chaldæa* have separate place entries. PROIEL tags three
forms of *Aegyptius* as nouns, while Perseus tags one as a proper name.
These labels illustrate the limits of a single default analysis.

*Levi* can name a person or tribe. Lowercase *levi* and *leui* favor
the adjective. *Tribu Levi* favors the name regardless of capitalization,
and *levi motu* in 2 Samuel 20:8 favors an ablative adjective. Word study
distinguishes [*lĕvis*, light](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_029057)
from [*lēvis*, smooth](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_029056)
when the text marks the first vowel. Otherwise it offers both meanings.
The lexical first lemma improved by one in PROIEL (*leui imbre*) and
one in Perseus (*aura illa levi*, now 7,746 of 9,120). These two examples
informed the rule. The contextual benchmarks below predate this change.

The [five-treebank comparison](#homographs-in-word-study) with the
argument `levi` includes *leui* through spelling normalization. Both
orders matched all 18 lemmas, including ten names and eight adjectives.
All eight adjectives were ablative singular. Seven annotations include
gender, which the adjective ending alone leaves open. Only one of eight
matched every annotated feature. The sample includes the two development
examples and does not distinguish the two adjective senses.

### Lebanon and frankincense

The Vulgate capitalizes *Libanus* in both senses. Word study offers
separate Georges articles for [Lebanon](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_029084)
and [frankincense](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_029085).
The second article cites Sirach 24:21 and 39:18. The reader puts the
incense first in *quasi Libanus non incisus* and *quasi Libanus odorem
suavitatis*. A passage boundary or punctuation breaks the phrase.

On the 75 occurrences of these forms in the archive, the pinned Latin v3
model returned 56 NOUN, 16 ADJ, two VERB and one PROPN. Both incense
examples received ADJ. Syntax can refine the case in *de Libano* while
preserving the sense order. Replaying all 75 predictions kept the
incense first in the two Sirach phrases and Lebanon first elsewhere.
These figures describe the rule on this edition. Other passages may
admit more than one interpretation.

*Baal* occurs as a personal name in 1 Chronicles 5:5 and a place in
1 Chronicles 4:33. The general name hint keeps those possibilities open.
Only the deity reading links to the corresponding Georges article.

## Sentence glosses

Open **Study this sentence** and select **Glosses**. A supplied edition
gloss takes precedence. Otherwise the reader uses the edition lemma or
the first suggested reading, including any reordering by CrispNLP.
Built-in hints use the interface language. For additional English
meanings, select **Latin dictionary** and install **Whitaker’s WORDS**.
The reader opens the installed pack only on request. Selecting a word
still opens its full analysis and dictionary articles.

The fallback searches the local lemma index and matches the word class
when available. It skips suggested proper names and continuation lines.
For matching headwords, a book icon appears when **WORDS (EN)** has
multiple distinct short meanings. Open it to choose a meaning for this
occurrence. **Automatic suggestion** restores the default. Changing the
grammatical reading clears that occurrence’s choice. Choices last for the
open passage and leave the edition untouched.

Each option uses the first short definition from one dictionary entry.
The menu skips duplicate definitions and continuation lines. For nouns
with a known gender, conflicting dictionary entries follow the other
entries. The reader uses explicit morphology when present. Otherwise it
requires agreement across all readings of that noun or an explicit
selection. Frequency orders entries within each group. This cannot
resolve two senses with identical grammar.

The Vulgate scan found multiple short WORDS definitions at 14,035 of
612,221 occurrences. Gender changed the order of 11. Seven were forms
of *palus* where the marsh entry moved ahead of the stake entry. Three
were *pecudibus*, where the feminine entry is grammatically compatible
but its short gloss “sheep” can be too narrow for the passage.

One was *Cos* in 1 Chronicles 4:8, a personal name. Neither “consul” nor
“flint-stone” is appropriate there. For ambiguous nouns that are
capitalized or tagged as proper names by aligned syntax, sentence study
waits for a choice unless the edition or reader has identified the form.
This also affects some sentence-initial common nouns. The book icon
still opens the list.

The scan counts standalone spelling lookups weighted by occurrence.
Of 600,679 tokens with a gloss available, 415 meet the capitalization
guard, leaving 600,264 automatic glosses. These figures do not measure
semantic accuracy, actual reader selections or the effect of syntax,
manual choices and supplied annotations.

In Genesis 2:17, *quocumque* leads to
[*quicumque*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_042157)
even without downloading WORDS. The reader also provides short English,
German and French meanings for forms such as *unicuique* and *septimo*.
For higher ordinals such as *vicesimo*, an adjective reading marked
`NumType=Ord` can retrieve the numeral entry *vicesimus* from WORDS.
An edition that identifies *Quintus* as a personal name suppresses
the ordinal gloss “fifth”.

To reproduce the first-reading count, supply the pinned WORDS source
and the Vulgate archive used below.

```sh
FOLIO_DICTLINE=/path/to/DICTLINE.GEN dart tool/latin_coverage.dart /path/to/latVUC_usfm.zip
```

| Gloss source | Tokens | Share of 612,221 |
|---|---:|---:|
| Built-in, first reading | 381,714 | 62.3% |
| Additional WORDS glosses | 218,965 | 35.8% |
| Combined | 600,679 | 98.1% |

The built-in total includes 18,803 occurrences with a hint from the
biblical name list. Pronoun and ordinal hints plus the WORDS ordinal
lookup added 2,125 glossed occurrences overall. The expanded name list
added another 2,246. The people, region and *levi* changes added 408.
The next group of names and the two group nouns *pharisaeus* and
*sadducaeus* added another 801 glosses. The latter borrows the regular
inflections of the former, covering all 14 occurrences across four
distinct forms in this edition. The next 31 names and joined compounds
of *modī* added 1,566 glossed occurrences. The next 35 name entries
and their inflections added 1,314 more. *Sichem* can refer to a city
(Genesis 12:6) or a person (Genesis 34:2). The hint preserves both.
For *Adama*, the city in Hosea 11:8, the reader also offers the imperative
of [*adamo*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_000757).
The verb comes first for lowercase *adama*. The five entries from
*Emath* through *Nun* add 185 matches in isolated lookup. That count
includes seven instances where passage study replaces the name hint
with the Hebrew letter.

The next 13 name entries and the common noun *satan* supply 425 more
built-in glosses. Of these, 16 previously needed WORDS, giving a net
gain of 409 tokens with a gloss when the dictionary is installed.

The coverage tool ranks the original capitalization and counts distinct
forms case-insensitively. It groups analyzed words that lack a gloss by the first lemma and word
class. The separate list of missing forms counts words with no analysis.

This measures availability using unannotated lexical order, before
context ranking. Word study can match a hint on a later reading, which
explains its higher built-in count. Percentages are rounded independently.

## Checking dictionary articles

On a word without a supplied lemma, the reader looks for the surface
spelling and available dictionary headwords. It keeps exact hits first
and labels inferred matches. *Assumpsit* links to *adsumo* in WORDS
and can reach *assumo* when a dictionary uses that spelling. German
Wiktionary often cites verbs by infinitive. The lookup derives *creare*
from the conjugation tables while the grammar panel keeps *creo*.
An explicit list of fallback keys still takes precedence.

The following 24-form check uses the reader’s `define` command with
one installed pack at a time. It compares folded headwords, allowing
listed spelling and citation variants. It does not evaluate definitions
or choose the correct sense in context. The sample targets known gaps
and Genesis vocabulary. It cannot estimate whole-dictionary coverage.

| Dictionary | Expected headword first | Anywhere in results |
|---|---:|---:|
| Whitaker’s WORDS | 22/24 | 24/24 |
| Lewis and Short | 22/24 | 24/24 |
| English Wiktionary | 23/24 | 24/24 |
| German Wiktionary | 15/24 | 15/24 |

For example, *principio* is itself a headword in some dictionaries.
Its exact article can precede *principium*. Before the spelling and
infinitive lookups, English Wiktionary found 23 expected headwords and
German Wiktionary found 11 with the expanded morphology index.

Place the verified `DICTLINE.GEN` and the three original compressed
catalogue downloads in one local directory. Run
`dart tool/latin_articles.dart /path/to/directory`. The tool verifies
the inputs and prints unexpected headwords. It separately checks which
WORDS article comes first for nine inflections of *dico*, *lego*,
*appello* and *volo*, and checks that the alternative remains accessible. These optional downloads
are separate from the store build.

- [Lewis and Short](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/b50996a73ef3451db3fa59fe619ed6ab05d25beb/packs/lewis-short.folio.gz)
- [English Wiktionary](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/b19dc9ccff504b28c79f89829f382187a2774fc9/packs/wikt-la.folio.gz)
- [German Wiktionary](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/b19dc9ccff504b28c79f89829f382187a2774fc9/packs/wikt-la-de.folio.gz)

## Vowel length

Open **Study this sentence** and turn on **Show long vowels**. The second
line adds only macrons shared by all available readings at the same
character position. Tap a word to compare individual readings. For
example, *legimus* stays unmarked in the preview when present *legimus*
and perfect *lēgimus* both fit. An ablative *terrā* can also appear beside
nominative *terra*. The order of the suggestions does not resolve a
difference in quantity.

The display uses inflectional quantities, selected case endings, personal
pronouns and lemma-specific stems. A generated table adds 628 marked
prefixes from the Latin–English vocabulary of Benjamin L. D’Ooge’s
*Latin for Beginners*. It separates present and perfect stems, checks
the part of speech and excludes known ambiguous headwords. A prefix
must match the spelling of the inflected form. For genitive plurals the
inflection table distinguishes *serv-ōrum* from *nemor-um*. See Allen and Greenough on
[perfect stems](https://dcc.dickinson.edu/grammar/latin/perfect-stem) and
[final syllables](https://dcc.dickinson.edu/grammar/latin/quantity-final-syllables).
The reader retains existing marks and letter case and skips incompatible
spellings. The source, search index and UTF-8 input to CrispNLP stay
unchanged. A syllable that is heavy by position gives no automatic evidence
for a macron. Unmarked vowels can still be long.

The preview also marks six joined compounds of *modī*. It keeps the
edition’s choice of *i* or *j*, so *hujuscemodi* displays as *hūjuscemodī*
and *huiuscemodi* as *hūiuscemodī*. Both spellings open the same
[Georges entry](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_023577).
The shorter [*huiusmodi*](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_023578)
has its own entry. The other four compounds are *ēiusmodī*, *istīusmodī*,
*cūiusmodī* and *cūiuscemodī*.

The preview uses Unicode text. The same spelling can admit several
quantities, so the reader keeps that choice with the grammatical analysis.
No Latin font or additional model download is required. The experimental
verse scanner and its separate learned hints are unchanged.

### Checking the preview

The tables below record earlier versions of the shared preview.
The [new comparison](LATIN_PIPELINE.md#vowels-and-interoperability)
also tests **Include predicted lengths**.

Use local copies of the [Hypotactic books](HEXAMETER.md#latin-quantity-review)
by David Chamberlain (CC BY 4.0) and the [Gutenberg edition of D’Ooge’s
Latin for Beginners](https://www.gutenberg.org/ebooks/18251).
The scripts check the input hashes. Keep the samples outside the repository.

```sh
python3 tool/latin_quantity_sample.py silius2.html thebaid2.html juvenal2.html > /tmp/quantity.jsonl
python3 tool/latin_quantity_sample.py silius3.html thebaid3.html juvenal3.html vflaccus3.html > /tmp/verse3.jsonl
python3 tool/latin_prose_sample.py pg18251.txt > /tmp/lentulus.jsonl
python3 tool/latin_stem_lengths.py pg18251.txt
dart tool/latin_quantity_eval.dart /tmp/quantity.jsonl pg18251.txt /tmp/verse3.jsonl /tmp/lentulus.jsonl
```

The verse sample counts explicit long vowels and single-vowel short
syllables, excluding elisions, ambiguous nuclei and line-final short
syllables. The prose sample covers the Latin paragraphs of lessons
LIII–LX, excluding headings and indented notes. The evaluator strips
macrons before analysis and compares only the shared preview. Missing
marks in the prose edition can reflect editorial practice. Neither
sample measures the accuracy of choosing one grammatical reading.

The second verse set uses book 3 of each author listed above. The
second prose set uses the narrative and letters in lessons LXI–LXVIII,
excluding the school dialogue. Neither passage set supplied the stem
table. Both prose sets share an editor and vocabulary with that table,
so their scores may overstate performance on other authors.

The baseline uses the preview from `086bc130`. The first run with the
vocabulary and pronoun changes preceded review of the second samples.
After review we corrected the handling of genitive plurals. The final
column therefore represents a development rerun. Each cell gives
matching marks over marks added, then agreement and the percentage
of source macrons recovered.

| Sample | Positions | Long | Baseline | First run | After review |
|---|---:|---:|---:|---:|---:|
| Verse 2 | 14,985 | 6,453 | 2,007/2,016 (99.6%, 31.1%) | 2,444/2,454 (99.6%, 37.9%) | 2,438/2,448 (99.6%, 37.8%) |
| Prose LIII–LX | 3,151 | 746 | 239/247 (96.8%, 32.0%) | 375/386 (97.2%, 50.3%) | 375/386 (97.2%, 50.3%) |
| Verse 3 | 23,493 | 9,868 | 3,116/3,144 (99.1%, 31.6%) | 3,718/3,746 (99.3%, 37.7%) | 3,703/3,725 (99.4%, 37.5%) |
| Prose LXI–LXVIII | 4,313 | 1,182 | 415/427 (97.2%, 35.1%) | 623/643 (96.9%, 52.7%) | 622/641 (97.0%, 52.6%) |

Some disagreements involve Greek names treated as Latin accusatives
and variable final *-ō* in verse. The preview still misses many long
vowels, particularly when analyses disagree.

## Sentence study

Open **Study this sentence** from the passage or selected word. Sentence
navigation follows punctuation within the passage. Choose **Predict syntax**
to download a Latin model and run it locally. The arrows point to governing
words. Edition tags, offline candidates and predictions remain distinct.

When multiple analyses are available, open the arrow beside a word
and choose a reading. **Glosses** follows that choice for this occurrence.
**Automatic suggestion** restores the original ranking, including any
available CrispNLP prediction. The choice lasts while the passage stays
open. It leaves the text, edition annotations and shared vowel preview
unchanged. Supplied grammar takes precedence and supplied glosses remain
visible.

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

The Vulgate archive (SHA-256 `9be91c7f2adb3e3d82ded5aaf4d2b6f3f410645f743ea26610c71f531a476606`)
yielded candidates for 605,079 of 612,221 tokens (98.8%) and 42,529 of
46,396 distinct forms. Of all tokens, 304,483 had multiple candidates.
The initial verb index in 326994ab covered 81,229 tokens (13.3%).
More names and readings for forms such as *vigesimo*, *boum*, *dæmonia*,
*unicuique* and *ejusdem* added 2,493 covered tokens after a42f98df.
The new entries for *afflictio*, *habitaculum* and other class F words,
together with *assumpsit* and related forms, added another 562 tokens
across 103 forms. *Hujusmodi* and the paradigm of *gazophylacium*
added 66 more occurrences across five forms. The latter can find the
WORDS spelling *gazophylachium*. The next group of biblical names,
peoples and measures added 2,364 tokens across 229 forms. The intensive pronouns,
adjective degrees and spelling variants added another 214 occurrences
across 38 forms. The next name review, *superhumerale*, *rugio* and
*pertranseo* added 489 occurrences across 79 forms. The next group of names,
including *Cæsaream*, *Sidonem* and *Ptolemaidam*, added 404 occurrences
across 62 forms. The impersonal verbs, *mistum*, *stercora* and the
next group of names added 320 occurrences across 46 forms. We reran
9f4dee5d and the expanded index on the same archive. The first-reading
gloss count rose by 87. Compared with ebf003af, joined ordinals and
the revisions for *heres*, *reperio* and *zelo* added 107 occurrences
across 48 forms and 145 first-reading glosses. The latter include words
that already had a reading. Adding inflected forms such as *Samuelis*,
*Racheli* and *Liæ* and other biblical names covered a further 310
occurrences across 43 forms. The recorded PROIEL, Index Thomisticus
and Perseus comparison totals stayed unchanged.
Remaining misses include proper names,
variant spellings and irregular plurals.

On the [Latin PROIEL r2.14 test file](https://github.com/UniversalDependencies/UD_Latin-PROIEL/blob/r2.14/la_proiel-ud-test.conllu)
(SHA-256 `9d028d664480263b5de5c123f4a6f35600ca1b42baa3ecab25e8ba187ef9ee1d`),
the offline lookup used the supplied token boundaries, skipping punctuation,
missing lemmas and non-integer IDs.

| Measure | Count | Rate |
|---|---:|---:|
| At least one candidate | 13,822 / 14,091 | 98.1% |
| First lemma matches | 12,561 / 14,091 | 89.1% |
| Any lemma matches | 13,369 / 14,091 | 94.9% |
| One candidate matches lemma and every selected annotation | 6,330 / 9,834 | 64.4% |

Lemma comparison uses Latin folding. The final row requires at least one
annotation for case, gender, number, person, mood, voice or tense. Values
must match literally, so differences in annotation conventions count as
misses. These figures measure lexical candidates only. PROIEL includes
biblical material. Contextual ranking, dependency parsing and performance
on other genres each need separate evaluation.

## Contextual ranking in sentence study

The comparison below records the earlier lexical baseline. See the
[current context-first measurement](LATIN_PIPELINE.md#measurements) for
the expanded index and the combined syntax and context results.

After **Predict syntax**, the reader ranks the offline readings of each
ambiguous word that exactly matches the model’s text and UTF-8 byte range.
Part of speech gets the most weight, followed by case from grammatical
role or a governing preposition. Agreement with the head can break ties
when its compatible readings share a feature. For example, *cælum* as a
direct object moves the accusative above the nominative. All choices remain
available. Hiding predictions restores the original order. Edition
annotations and dictionary entries remain unchanged.

A noun can also receive evidence from a predicted adjective modifier.
The case, number and gender must occur together in one reading of that
adjective. For example, *populus alta* favors the feminine tree reading
and *populus altus* the masculine people reading. Conflicting modifiers
leave the previous order intact. No predicted relation forces a macron.

With the same stored model predictions and lexical index, adding this
rule changed first-lemma matches by +5 on PROIEL, +3 on Index Thomisticus
and +1 on Latin Perseus. First-lemma matches including all selected
features changed by +3, +1 and +2 respectively. These small differences
measure grammatical ranking. The corpora do not label dictionary senses.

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
| Lemma | 12,473 / 13,992 (89.1%) | 12,750 / 13,992 (91.1%) |
| Lemma and selected features | 4,342 / 9,775 (44.4%) | 4,804 / 9,775 (49.1%) |
| Vulgate lemma | 6,413 / 6,922 | 6,499 / 6,922 |
| Other PROIEL lemma | 6,060 / 7,070 | 6,251 / 7,070 |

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
| Lemma | 20,781 / 24,919 (83.4%) | 22,584 / 24,919 (90.6%) |
| Lemma and selected features | 8,866 / 16,177 (54.8%) | 9,886 / 16,177 (61.1%) |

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
gave the right first lemma for 7,745 and the contextual order for 7,828.
The corresponding counts for lemma plus selected features were 2,935
and 3,318 out of 6,889. The model matched 7,710 part-of-speech tags,
5,252 heads and 2,960 head–relation pairs before any suggestions.

Between 25fb26d1 and 642a954d, additional readings improved contextual
first-lemma matches by thirteen on PROIEL and 20 on Index Thomisticus.
Perseus lost one contextual lemma match and four matches requiring
all selected features. The corpora also disagree on lemma conventions.
For instance, PROIEL labels adverbial *prius* as *prius* and Perseus
uses *prior*. These runs reuse the same parser predictions.

### Clause markers and ambiguous verbs

When the model attaches one preceding subordinating conjunction to a verb,
the reader can break a tie between two finite readings. *Ne* favors a
subjunctive, except when the tokenizer splits *nec* or *neque* after
*ne*. In *ne volent* this favors *volāre* over *velle*. For *cum*, *si*
and *nisi*, the preference is restricted to an imperfect subjunctive
competing with a future indicative, as in *si vellet*. A *cum* marked
as a preposition supplies no mood evidence.

The compact model can also attach *vis* to an infinitive as its subject
noun. In *procurare vis* and *conflare vis*, the words ending in *-are*
could also be second-person passive verbs. A third-person noun cannot
be their subject. When the governor admits an infinitive and any finite
readings are second person, the reader favors both the infinitive and
*vis* from *velle* (you want). An attached adjective, determiner or
nominal modifier blocks the preference. The noun (force) remains available.

In *Legesne?* (Will you read?), the model can mistake the predicate
for *leges* (laws). For a sentence-initial noun predicted as the root
of a question, the reader checks for a second-person verb with the
same lemma and features after removing *-ne*. A case marker or nominal
modifier blocks this preference. All alternatives remain available.
These adjustments change the display order only while predictions are visible.

With the stored predictions, these changes preserved the PROIEL lemma
and feature totals from 642a954d. They added one contextual lemma match
on Index Thomisticus and four on Latin Perseus, where one additional
reading matched both lemma and selected features.

### Checking homographs in Perseus

The [Latin Perseus r2.14 test file](https://github.com/UniversalDependencies/UD_Latin-Perseus/blob/r2.14/la_perseus-ud-test.conllu)
contains 91 aligned verb occurrences with a numbered lexical identifier
for *dico*, *lego*, *appello* or *volo*. We mapped these identifiers to
infinitives, checking forms against the [training file](https://github.com/UniversalDependencies/UD_Latin-Perseus/blob/r2.14/la_perseus-ud-train.conllu).
The tool uses the identifiers only for scoring. The syntax model and
lexical lookup receive no treebank tags. To repeat the check with the
same predictions as above, run

```sh
dart tool/latin_ranking.dart la_perseus-ud-test.conllu predictions.jsonl --perseus-homographs
```

| Readings examined | Target alone | Target and alternatives | Other infinitive only | No infinitive |
|---|---:|---:|---:|---:|
| All readings | 74 | 17 | 0 | 0 |
| First in lexical order | 79 | 7 | 1 | 4 |
| First with syntax at 642a954d | 78 | 7 | 1 | 5 |
| First with syntax and clause markers | 83 | 7 | 0 | 1 |

The five newly resolved cases were one *volent* and four *vellet*.
We also ran the same comparison on the training file as a diagnostic.
There, lexical order yielded 143 unique matches out of 149 and syntax
yielded 137 at c3de5f30. The paired infinitive preference and the
question rule recovered three more, giving 140 unique matches, three
ambiguous and six unavailable. Across this file, first readings matching
both lemma and features increased from 5,513 to 5,518 of 11,588. We
inspected these examples during development. The test totals for
Perseus, PROIEL and Index Thomisticus stayed unchanged.

This measures the distinction between dictionary entries. It cannot
determine which meaning within one entry is intended. The sample is
small and uneven, with 61 occurrences of *dico*. We inspected examples
during development, and training overlap is unknown. Keeping the full
set of readings matters even when one reading ranks first.

### Sentence boundaries

The PROIEL alignment exclusions included abbreviations such as *Kal.*
and *Decembr.*. The Index Thomisticus exclusions included *ethic.*,
*eccli.* and *ioan.*. In sentence study a short list of reference
abbreviations followed by a number, including a Roman numeral, now
stays with the surrounding clause. This affects the reader’s sentence
navigation. Model evaluation still uses the supplied sentence boundaries
and excludes tokenization mismatches.
