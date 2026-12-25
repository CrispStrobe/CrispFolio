# Design

## Rules

- The printed text is never normalised. Joining the `text` and `after` layers
  gives back the source; folded forms are extra layers.
- Nothing is dropped silently. Importers report what they could not read.
- Every answer names edition and licence.
- Code we use is MIT, BSD, Apache or MPL. LGPL needs a decision, because a
  store build links statically. `tool/licence_check.dart` enforces the list.
- Only public domain and CC0 texts may ship inside the app. Everything else is
  a pack that the user downloads (`Licence.distribution`).

## Pack format

One read-only file, little-endian:

1. `FOLIO1`, two line feeds, then the length of the header as 32-bit number.
2. Header in JSON: description, number of tokens, layer names, and for each
   section its offset and length.
3. Sections, aligned to four bytes.

A layer `x` has distinct values in sorted order (`x.o` offsets, `x.s` UTF-8),
the value of each token (`x.c`, 16 or 32 bits), and for searching the number
and positions of each value (`x.n`, `x.p`, `x.d`; variable-length differences).
Only 32-bit numbers are used, so the same code runs in browsers.

Layers: `text`, `after`, `form` (folded text), `word` (whole written words,
where tokens are parts of words, as in Hebrew), and from the source `lemma`,
`morph`, `pos`, `strong`, `gloss`. `lemma~` and `gloss~` are folded. `sense` and `domain`
are in English and indexed only folded. `refers`, `subject`, `frame` and `head` hold the
numbers of other words of the text (`wordLayers`), `relation` says what a word is to its head.

In dictionaries made from Wiktionary and the wordnets a token is a line, not a word, and
lines are not folded. That halves their size.

## Search

The rarest part of a query is read first, and the others are tested only where
it was found. Measured with `tool/benchmark.dart` on the Septuagint repeated
ten times (5.6 million words), 4-core cloud machine, median of 15 runs: phrases
and lemma distances take 1 to 31 ms, a frequent word with a rare one about
36 ms, `κυρι*` (65,560 verses) about 145 ms. The slowest tested query, all verses with καί but without κύριος
(205,490 of them), takes 0.8 s. The Septuagint itself is ten times smaller.

`word~` compares keys instead of forms: each language has a short list of spelling
habits (`similar.dart`) that turn `iusticia` and `iustitia` into the same key.
`~1` and `~2` also allow that many wrong letters. The keys are worked out from the
list of distinct forms at the first such search, so packs stay as they are.

`byRelevance` sorts by BM25: short passages with many of the rarer words first.
Word statistics use the log-likelihood ratio (Dunning 1993) and leave out what
chance explains once in a hundred cases or more.

**Parallels** (`parallels.dart`): clusters of shared uncommon words, weighted by rarity
and closeness, an idea of Tesserae. Of 30 well-known quotations of the Septuagint in
the New Testament all were found, 28 among the first 500 of the list.

**Dictionary forms** (`lemmatizer.dart`) are learnt from analysed texts: a form gets the
word it was seen for most often, unknown forms are taken apart by learnt endings, Latin
`-que` and Arabic prefixes split off. Words right on texts that were not used for learning:
Latin 91 % (Dante's treatises 87 %), Greek 84 %, Arabic 94 %, German 95 %, Persian 96 %.
The test texts are mostly of the same kind as those learnt from, so expect less elsewhere.

The inflection tables of Wiktionary (`inflection-…`) add more forms. A form from a table
counts a hundredth of one seen in a text, and only the forms that a text needs are read. Words right with the lists of
word forms alone and with the tables, on the test parts of treebanks (Universal Dependencies 2.16):

| | alone | with tables |
|---|---|---|
| Greek: PROIEL, Perseus, PTNK (Septuagint) | 94.1, 83.6, 88.2 % | 96.3, 89.5, 92.2 % |
| Latin: ITTB, PROIEL, Dante, Perseus, LLCT (charters) | 96.6, 91.4, 86.6, 80.2, 82.5 % | 96.8, 93.5, 89.1, 88.0, 85.6 % |
| Arabic: PADT | 93.8 % | 95.6 % |
| Persian: Seraji, PerDT | 96.2, 90.3 % | 96.6, 90.9 % |
| German: GSD | 95.2 % | 96.8 % |

**Search by meaning** (`meaning.dart`): an encoder turns passages into directions. All
passages of a language point much the same way, so the average of the text is subtracted.
That matters: of 200 verses of the Qur'an, the small model put the right one of 200
German verses first for 15 % without it and for 73 % with it; Vulgate to Luther 83 %,
Hebrew 72 %, Greek New Testament 73 %, Septuagint 62 %. `multilingual-e5-base` reaches
86 to 92 %.
What the user types has no text whose average could be subtracted. `withoutStyle` therefore takes
away what words, everyday sentences and verses in several languages have in common; 18 directions
at right angles to each other (`tool/meaning_styles.dart`) hold that. With it, the small model puts
the right verse first, of all verses of the other text:

| Typed verse, searched in | Before | Now |
|---|---|---|
| Luther in the King James Bible, and back | 80, 59 % | 89, 83 % |
| Vulgate in Luther | 32 % | 57 % |
| Van Dyck (Arabic) in Luther, and back | 6, 41 % | 56, 59 % |
| Hebrew Bible in Luther, and back | 0, 22 % | 24, 26 % |
| Qur'an: English (Pickthall) in German, and back | 53, 60 % | 74, 75 % |
| Qur'an: Arabic in German | 6 % | 35 % |

The larger model gains as much: 71 to 86 % from Pickthall and 5 to 61 % from Arabic, both in the
German Qur'an. Arabic and Hebrew gained also because the vowel signs are now left out of what is typed, as they are
from the texts. Neither Luther, the King James Bible nor the Qur'an took part in the 18 directions;
the Vulgate and Van Dyck did.

One to three words tell the model little. `Meaning.directionIn` therefore looks for passages that
have them, in the text itself and in other texts of the same work, two for each language, and adds the
average direction of the same passages in the text to search. In other works, it takes the average of the passages found.
The language whose passages fit the model's idea of the words best counts, for `Gift` is poison
in German. Of the first ten verses, so many were right for things and ideas whose verses ACAI
lists (every eighth of its topics, 47 in English and 51 in French, fewer for the Hebrew Bible):

| Topic typed in | English, before | now | French, before | now |
|---|---|---|---|---|
| King James Bible | 32 % | 36 % | 17 % | 44 % |
| Luther | 12 % | 32 % | 9 % | 38 % |
| Segond | 23 % | 38 % | 40 % | 54 % |
| Vulgate | 13 % | 26 % | 15 % | 41 % |
| Hebrew Bible | 4 % | 36 % | 6 % | 47 % |
| Van Dyck | 6 % | 24 % | 4 % | 34 % |

This works as far as a translation with the word is installed. ACAI starts from the words of the
original texts, so verses that have the word are often right by definition.
MiqraBERT, a model for the Hebrew Bible alone, can be chosen for Hebrew texts, with
`--model=meaning-hebrew`. It is not the default: for 724 verses with
a known parallel (such as 2 Kings 18 and Isaiah 36) it put the right verse of the other book
first for 95 %, the small model for 97 %, and where fewer than 40 % of the words are shared, 74 %
against 82 %. It gives other hints, though, and knows no other language.
For nine large Bibles (`finishedMeanings`) the site has the directions already, 3 to 14 MB each, made
by `tool/meanings.dart`. `beginMeaning` fetches them. They name a digest of the words as the model
reads them, and serve only for a text with the same one; otherwise the device computes them. To look
for passages like one in such a text, no model is needed then; for words of one's own it is.

## Translations

- A translation is a pack of its own. The layer `link:<source>` holds, for each word, the
  numbers of the words in the source passage, with `?` where a program was unsure.
  Editions with Strong's numbers on both sides need no stored links.
- `TranslationLinks` learns word pairs from the two texts and from other linked
  translations. If the texts are divided differently, `TextMatcher` first matches
  sentences by length, names and learnt words. With the verse numbers of a Bible hidden,
  86 to 98 % of the words came back into the right verse; where parts are missing it gets
  worse, and the result says whether it can be relied on.
- **Generic passage alignment** is deliberately one engine for any source/translation
  pair, not a recipe for one author. `TextMatcher` works on sentence pieces cut inside
  the source's reference units (verses, sections, lines) and inside the translation's
  passages, aligns them monotonically by length, cognate names/numbers and a dictionary
  learnt from the pair and helper texts, and writes a copy of the translation with the
  source's references. Three layers make it useful for large and noisy tasks:
  - **Anchors**: `MatchAnchor(sourceToken, translationToken)` forces the monotonic path
    through known token pairs. Anchors should come from reliable metadata (page/chapter
    markers, contents, reference numbers, manually checked headings), not guesses; out-of-order
    pairs are dropped. They split long books into independent windows, stop drift, and make
    a single-work source align inside a multi-work volume. `sourcePieces` and
    `translationPieces` expose the sentence segmentation.
  - **Semantic scorer**: an optional `similarity(sourcePiece, translationPiece)` callback
    adds cosine similarity of multilingual sentence embeddings to the score, for pairs
    with little shared orthography or heavy OCR noise. The alignment remains monotonic and
    still reports `matched` and `reliable`; the callback is cached per piece pair.
    `alignmentSemantics` builds one from an installed meaning model (such as MIT
    `multilingual-e5-small`), and `folio align` accepts `--semantic=meaning`. Without a
    model, the lexical and length evidence remains the fallback.
  - **Suggested anchors**: `suggestAnchors` proposes standalone numerals matching numeric
    source refs (e.g. `227` → `227a`) and unique shared names after transliteration.
    `folio align --anchors=auto` uses these suggestions. They remain reviewable
    suggestions, not automatic truth.
  - **Hierarchy**: the source pack decides the granularity. A pack with Stephanus sections
    yields section references; to project finer lines, build a source pack at line refs
    (e.g. Burnet line numbers) or run a word aligner inside aligned sections afterward.
    Sentence/line boundaries in a translation are not inherently exact, so finer than
    the reference unit should be treated as an estimate.
  A batch procedure for hundreds of pairs is: normalize/import both sides; select or
  detect reliable anchors and the target reference unit; align; check `reliable`,
  `matched`, and a sample of anchors; only then store the aligned copy.
  `tool/alignment_benchmark.dart` is a synthetic regression benchmark that adds unequal
  passage divisions, a different invented lexicon, reversed word order, missing and
  extra passages, OCR-like typos, and optional anchors; it prints token accuracy,
  boundary accuracy, coverage and reliability so changes to the scorer can be compared. For Schleiermacher's
  German Plato the raw volume-level OCR currently has neither dialogue splitting nor reliable
  section anchors, which is why it is stored unaligned; the generic improvement is dialogue
  splitting/anchor extraction plus this engine, not a separate Schleiermacher-specific aligner.
- Where passages are pages or chapters, as in Plato, `TextAligner` matches the sentences
  within them first. It also learns from other installed works that have a translation, those
  of the same author first, and from the lemmas of the source, such as those of GLAUx.
  `folio_tools/tool/word_links.dart` compares the links with those people made for Ugarit.
  Its error rate (0 % is perfect) with sentences and lemmas is 31 % for the Iliad (146
  sentences) and 38 % for the Cyropaedia (39), and with other dialogues as well 41 % for the
  Crito (22). For fragments of historians with Latin it is 23 % (26 sentences of four works).
  Frequent small words such as δέ used to draw rare words to them. Two things help: the last
  round of learning distrusts pairs that were seen once, and fewer words are expected to have
  no counterpart. Other ways of choosing links from what was learnt (grow-diag and its like),
  and rules for phrases that keep standing together, changed less than one point and are not in.
- Two models to download (`linkModels`) do better for Greek and Latin: PhilBerta-WordAlignment
  for English and Latin translations, and Ugarit's aligner for other languages. Each word is
  compared with all of the other sentence, as awesome-align does it, with the vectors of the
  eighth layer; the layers above are not kept. A link counts if its score is over 0.001. A link
  that was learnt from the texts stays if the score is over 0.00000001: that is better than
  either alone. Error rates with `word_links.dart`:

  | | learnt from the texts | with PhilBerta | with Ugarit |
  | --- | --- | --- | --- |
  | Iliad, English | 31 % | 18 % | |
  | Cyropaedia, English | 38 % | 19 % | |
  | Crito, English | 41 % | 21 % | 25 % |
  | Historians, Latin (26 sentences) | 23 % | 13 % | 12 % |

  Ugarit's model has seen parts of these texts in its training, and it is not documented what
  PhilBerta has seen, so other texts may do worse. For 183 verses of the New Testament, judged
  by the links of Strong's numbers, PhilBerta helps with English (26 to 22 %), and neither
  model with Luther (29 %; Ugarit 29 %), where a whole Bible has taught the words already. Those
  numbers leave out most small words, so the true rates are probably lower, as for Hebrew below.
  Latin with English was only judged by eye. The whole Iliad takes 15 minutes on four cores, a
  dialogue half a minute; a worker in a browser does about 180 words of both texts in a second.
  With CrispEmbed (`NativeMatcher`) it is over four times as fast: the 9,900 words of the Crito
  and its translation take 6 s and not 26 s on four cores, with two threads. It must not get a
  thread for each core: with four, one other busy program makes it 30 times slower, because
  the threads wait for each other. The error rate is the same (21.8 % without other texts
  to learn from).
- Both models come as finished files, made by `folio_tools/tool/convert_links.dart` from what the
  authors have published. CrispEmbed reads the same files.
- The app links the words without asking (`_linkAlone` in `reader/body.dart`) when a translation
  is put beside a text and `isSoonLinked` says yes: up to 200,000 words of both, or 50,000 if a
  model has to do it with the engine in Dart. It takes the model that is there and never
  downloads one. Translations by a machine are left out, since more may be added to them at any
  time. If something else was added to the translation meanwhile, `withLinksOf` keeps both.
- For Hebrew, `folio_tools/tool/bible_links.dart` compares the links with those people made for
  all of Young's Literal Translation (github.com/Clear-Bible/Alignments, CC BY 4.0). The Hebrew
  there has the same words as `wlc`, prefixes apart. Written words are judged, without the English
  *of*, which people link now to one noun and now to the other. Error rates:

  | | alone | with King James | with the Berean Bible |
  | --- | --- | --- | --- |
  | Whole Old Testament | 9.2 % | 9.1 % | |
  | Ruth and Jonah | 16.5 % | 9.0 % | 11.7 % |
  | Ecclesiastes | 13.2 % | 7.8 % | 8.7 % |
  | Haggai and Malachi | 13.3 % | 9.1 % | 9.6 % |

  So a translation of a few books learns from another Bible in its language, best from one whose
  words people have linked: with Strong's numbers, or with the tables of the Berean Bible. Their
  links are followed in learning (`WordAligner.given`), but only from the translation to the
  source. If a Hebrew word is also kept from any other word than its own, `hath` finds no place
  beside `come`, and King James teaches less than without its numbers (11.1 % for Ruth and Jonah).
  Judged by Strong's numbers alone, as we did first, the rate seemed to be 47 %.
- No model is offered for Hebrew. PhilBerta does not know it. Ugarit's needs the text without
  points (Ruth alone, *of* included: 17 % instead of 36 %, and 21 % without a model). Beside King James it makes
  Ruth worse if used as for Greek (8.8 to 14.4 %), and a little better if it only fills the gaps
  (7.3 %).
- The links people made for the Berean Bible in the same collection are coarser, whole phrases, and
  in about one verse of a hundred they are shifted (as in Ruth 1:1), so they are not the measure.
- Reading views: `alignedLines` divides a passage and its translation into sentences that belong
  together, when they are shown and without preparation. It goes by linked words, else by names,
  numbers and lengths. With whole chapters as passages and the verse numbers hidden (Mark, John,
  Acts, Romans 1–16), 99 % of the words stand beside their verse for the Greek New Testament with
  Luther and King James, whose words are linked, and 92 % for the Vulgate, whose words are not.
  `folio_tools/tool/sentence_lines.dart` does the same for prose with numbered sections. In eleven
  pairs (Xenophon, Thucydides, Plato, Plutarch, Caesar, Cicero, Tacitus and Augustine with English,
  Thucydides also with German and French), 97 to 100 % of the words stand beside their section
  without links, half of them in lines of up to 17 to 36 words. With Livy it is 89 %, because the two
  editions often number a sentence apart: most lines counted as wrong there are right. Of 60 lines
  picked at random from all twelve and read, 57 were right and three a sentence off. Linking the
  words first hardly changes this; it serves to show what only one text has. With every 40th section
  taken out of the source, 59 to 95 % of its translation stands alone, and 0.1 to 0.9 % of the rest
  does so wrongly (six pairs).
  Many translations are divided less finely than their source (Caesar 5.47 for 5.47.1 to 5.47.4).
  `alongside` then gives the larger passage; the parts are divided together, and each shows only what
  renders it.
  `onlyBeside` finds passages that only the translation has, so that none is left out silently. The
  app, `folio read --with`, `read_passage` in MCP and the export use the same two functions.
- `fillDocx` puts a translation into the Word document that a text was imported from. It finds
  the paragraphs as the import does, and changes only those whose text is still the same.
  Runs of bold or coloured words, links and the marks of notes go with the words that render
  theirs, by the links between the words, or else to the same place in proportion.
  Notes are translated on their own (`TextTranslation.runNotes`), and only when wanted, since they
  are often in another language than the text. The translation holds them as annotations; `of` is
  the number of the note in the passage of the source, by which `fillDocx` finds it in the file.
- Verse numbers: `PackInfo.numbering` names the way of counting, and `alongside` finds
  the same verse in an edition that counts differently.
- Machine translation runs on the device. A model gets one sentence at a time. Models that
  know a language only from Bibles are offered for Bibles alone: given Plato, they make up
  verses.

## Analysis

`folio_analysis` opens the packages of spaCy pipelines (`.whl`) as they are published and
computes what spaCy computes; there is no conversion and no server.

```dart
final pipeline = await SpacyPipeline.open(wheel);
final words = await pipeline.analyseGently(['Arma', 'virumque', 'cano', '.'],
    [true, true, false, false]);
words[1].lemma;           // uir
words[1].attached?.lemma; // que
```

- It covers MultiHashEmbed, floret vectors and MaxoutWindowEncoder, and transformers of the
  kind BERT; tagger, morphologizer, senter, parser, entity recognizer; edit trees, word
  lists and rules for lemmas; the attribute ruler; the additions of odyCy and LatinCy.
  Parts that change nothing we show are listed in `skipped`, and anything unknown is refused.
- `TextAnalysis` in `folio_tools` writes the results into a text. It keeps dictionary forms
  that people have checked, and notes the program in the description of the text.
- The words are ours, so spaCy's tokenizer is not needed. Accents are joined with their
  letters before a model sees a word. For Latin, words are spelled without length marks and
  with u and i, as LatinCy does, and -que is cut off; what the pipeline says of it is in
  `attached`. Lemmas keep the spelling of the pipeline.
- Compared with spaCy 3.8 on the test sets of Universal Dependencies, in passages of five
  sentences, all outputs were the same for each word. The tiny pipeline in the tests was
  made with spaCy for this purpose.
- The `_trf` pipelines of greCy hold their transformer as PyTorch saves it.
  `tool/grecy.sh` takes it out once and makes a package with 8 bits for each number, 168 MB
  in place of 497. All lemmas, classes and forms were the same as with spaCy (6,491 words),
  and 99.8 % of the heads. On one core they read about 25 words in a second.
- On test sentences of the two Greek treebanks (2,856 and 3,635 words), in per cent:

  | | PROIEL: lemma, class, form | Perseus: lemma, class, form |
  |---|---|---|
  | odyCy, small | 90, 88, 77 | 82, 87, 81 |
  | greCy `proiel_sm` | 96, 89, 82 | 89, 80, 57 |
  | greCy `proiel_trf` | 96, 94, 91 | |
  | greCy `perseus_sm` | 96, 83, 60 | 89, 81, 82 |
  | greCy `perseus_trf` | | 89, 91, 94 |

- The files of a GitHub release cannot be loaded by web pages, so the site has its own copies
  of greCy, in parts of less than 100 MB. The part `senter` of `perseus_trf` needs vectors that
  the package lacks: spaCy 3.8 stops there, we leave it out.
- How often the analysis is right depends on the text. On Greek of the treebank it was
  trained on (PROIEL), the small greCy pipeline has 95 % of the lemmas and 86 % of the
  forms; on that of the other one (Perseus) 86 % and 56 %, partly because the treebanks
  name forms differently. Relations are far less reliable than lemmas.
- odyCy is offered first: it is small and quick, is right in 81 to 94 % of the lemmas and knows
  both treebanks. The large models of greCy are more precise.
  LatinCy reaches 97 % on Thomas Aquinas, whom it was trained on, and 93 % on PROIEL.
- greCy knows elided words with the sign U+02BC (`δʼ`). With other apostrophes it gets
  many of them wrong, so `TextAnalysis` converts them. odyCy does best without that.
- Numbers of strings have 64 bits and are kept as two halves, since browsers have no such
  integers.
- Words depend on their neighbours, so give whole sentences, some hundred words at a time.

### Names

- `NameTagger` in `folio_translate` reads a model of the kind XLM-RoBERTa that puts each word
  into a class: `UGARIT/grc-ner-xlmr` for Ancient Greek. The layer `name` says `person`, `place`,
  `people` or `other`, and can be searched: `name:place`,
  `lemma:Ζεύς&name:person`. `folio names` lists them, with their forms together where the text has
  dictionary forms.
- It was trained on Athenaeus, Pausanias, the Odyssey and others. The authors report F1 of 93 % for persons, 82 % for places and 90 % for peoples.
  On 859 words of Acts and the Republic with 83 names, our engine with 8 bits gave each word the
  same class as PyTorch.
- The model knows a hundred languages. Only the pieces with Greek letters, and signs, are kept,
  9,700 of 250,000. That makes the file 100 MB in place of 302, small enough for the site.
  Latin words in a Greek text, such as notes of an editor, are then unknown to it.
- In editions that write names with a capital, a sentence without any is not read, and a small
  word is never a name. That spares nearly three quarters of the Republic, and of 16 such words that the
  model took for names in 14,000 of Acts and the Republic, most were none (`ἐγώ`, `ἱερόν`). Where
  people have checked the dictionary forms, these must have a capital too: that sorts out the
  first words of sentences.
- The Republic took eight minutes with four processors.

In Latin, German, English and French, the pipelines for the words find the names as well, so
nothing more is downloaded.

- `NameFinder` in `folio_analysis` is the entity recognizer of spaCy. It shares its scorer
  (`MoveScorer`) with the parser. On test sentences of four languages, every word had the same
  label as with spaCy 3.8 (40,000 words, 19,000 of them Latin).
- An analysis of the words writes both. Where people have analysed the words, or a program did
  before it knew names, the same model adds the names alone. `isOffered` says which of the two
  a text still needs.
- Labels differ by language; `nameKindOf` brings them to the same four kinds. Dates and numbers
  are no names.
- Compared with words that people marked as proper nouns in Universal Dependencies, in per cent:

  | | found | right |
  |---|---|---|
  | Latin (PROIEL) | 92 | 79 |
  | French (GSD) | 92 | 74 |
  | German (GSD) | 80 | 63 |
  | English (EWT) | 69 | 75 |

  The two do not mean the same: `Pharisaei` is a people to us, but no proper noun there, and
  `Freitag` is one. Apart from the Latin, these are news and web pages, not literature.
- The Latin of the treebank of Thomas Aquinas has no capitals, and there LatinCy found not one
  of 49 names.
- The kind is less certain than the name. `TextAnalysis` gives a name the kind that it has in
  more than two thirds of its places. In the Aeneid that changed 152 of 4,161 words, by our
  own reading about 135 of them for the better: Aeneas was a town 17 times. Names that are
  spread more evenly stay as they are, such as Latinus and the Latins.
- Names that were found elsewhere in a text are not filled in where the model missed them: of
  the words this added, between a third and three fifths were wrong.

### Hebrew

`HebrewModel` in `folio_translate` runs DictaBERT-tiny-joint. `TextAnalysis` takes it when the
file is GGUF.

```dart
await convertBert(config: json, tokenizer: json2, weights: stream, write: sink); // once
final model = HebrewModel(GgufFile(bytes));
final words = model.analyse(['ובבית', 'הגדול', 'ישבו', 'ילדים', '.']);
words[0].segments; // ו CCONJ, ב ADP, בית NOUN
words[0].lemma;    // בית
```

- The published weights (181 MB) are converted while they arrive: 52 MB remain, in 8 bits, with
  about 60 MB of memory besides, so browsers can do it too.
- Points and accents do not matter. The model wants whole sentences and the words we have; a word
  keeps one entry, its prefixes are in `segments`.
- Compared with Dicta's Python code on 11,600 biblical words, all outputs are the same with 32
  bits, apart from a few heads: a word that would depend on itself gets the next one here. With 8
  bits, 99 % of 16,900 words of Modern and 97 % of the biblical ones have everything the same.
- On the test sets of Universal Dependencies, for written words without punctuation marks:

  | | HTB (news) | IAHLT (Wikipedia) | PTNK (Bible) |
  |---|---|---|---|
  | word class | 93 % | 97 % | 81 % |
  | dictionary form | 82 % | 83 % | 61 % |
  | prefixes | 97 % | 99 % | 96 % |
  | head | 87 % | 98 % | 64 % |
  | tense | 97 % | 96 % | 6 % |

  Part of the difference in dictionary forms is a matter of convention. IAHLT may have been
  used for training. In the Bible the narrative forms are taken for the future. So it is a first guess
  for old texts, and `wlc`, which people have analysed, is never touched.
- About 12 ms a word on one core, 16 ms in Chromium. Most of it goes into comparing each word with
  128,000 dictionary forms.
- `dictabert-joint` runs with the same code. It is four times as large, takes five times as long
  and gets up to 6 points more, so it is not offered.
- Abbreviations written with `"` or `״` inside are two words in our texts, so the model does not
  recognise them.

## Points and accents

`Marker` in `folio_core` learns from passages with marks which readings a bare word has, and how
often each stands after and before which word. From that it chooses.

- Only marks that belong to a word are added. Hebrew accents, meteg and the signs of recitation
  follow a tradition, so only an edition can give them. In a text they are left alone.
- Four words or more that stand in an installed text with the same letters take their marks from
  there, and the answer names the place (`quotedIn`). The longest stretch wins. Words so common
  that they could stand together by chance do not count, and a word that is marked differently at
  several such places is left to the readings. Only from an edition, and only when asked for,
  come Hebrew accents and signs of recitation (`--accents=yes`).
- Letters stay as they are: without the added marks, the text is what it was. Marks that are
  there stay too, and only readings that agree with them count.
- A passage teaches only if it is marked throughout. A word without points in a pointed Hebrew
  text teaches nothing: it is one that is not read as written.
- The share of a reading leaves something for one that was never seen: half a time of all the
  times the word was seen. Below 90 % it is called doubtful.
- A Greek acute on the last syllable turns grave before another word. Whether it does not, as
  before enclitics, is learnt too.
- Arabic readings that differ only in signs for "no vowel" are one.
- A Hebrew word that was seen only without the letter for "and", "the", "in", "as", "to", "from" or
  "that" before it, or only with one, is marked by the rules of grammar for that letter and the one
  after it (`marks_prefixes.dart`). What was learnt decides only between "in a" and "in the", or
  "and" and "then". How often that is right is tried on rare words that are known, for each prefix
  alone; that is the share the reader sees. Below 25 % the word stays bare. On the books in the
  table, 50 % of these words are right as a whole, and none is called sure.
- In Arabic the same is learnt from the words that were seen both ways (`marks_learnt_prefixes.dart`).

Measured with `folio_tools/tool/marks.dart` on works or books that were not learnt from. A word
is right if all its marks are:

| Learnt from | Tested on | Right | Never seen | Sure | of these right |
|---|---|---|---|---|---|
| `wlc` without the books tested | Ruth, Jonah, Malachi, Ecclesiastes, Isaiah (22,950 words) | 71.8 % | 8.6 % | 43 % | 96.6 % |
| `vandyck` without Luke | Luke (14,827 words) | 83.2 % | 3.7 % | 59 % | 98.2 % |
| 17 works, 970,000 words | Plato, Gorgias (27,371 words) | 92.2 % | 5.8 % | 79 % | 98.4 % |
| the same | Lysias 1 and 12, an author not among them (7,258 words) | 92.4 % | 5.4 % | 82 % | 99.1 % |

- The Arabic figure is for a Bible translation learnt from itself. Other prose will be worse. With
  `vandyck` alone, only 46 % of the words of the Qur'an come out right, and 74 % of those called
  sure, partly because it is spelled and marked in another way. So "sure" holds for texts like
  those that were learnt from.
- Learning a million words takes 5 seconds, and the program then takes 600 MB. One that stays open
  learns only once. It stops at three million words and says how many texts were not used.
- A model (`folio get marks-arabic`, `marks-hebrew`, `marks-older-hebrew` or `marks-greek`) marks
  the words whose likeliest reading has a share below 90 %, and those that were never seen:

| Learnt from | Tested on | Texts alone | With the model |
|---|---|---|---|
| `vandyck` without the books tested | Ruth, Jonah, Mark, Ephesians (12,593 words) | 84.4 % | 90.6 % |
| `vandyck` | seven surahs of the Qur'an (7,145 words) | 47.2 % | 75.7 % |
| `wlc` without the books tested | Ruth, Jonah, Malachi, Ecclesiastes, Isaiah (22,950 words) | 71.8 % | 76.2 % |
| `wlc` | six tractates of the Mishnah (14,134 words) | 56.5 % | 79.4 % |
| `wlc` and the rest of `mishnah` | four other tractates (6,350 words) | 86.6 % | 88.9 % |
| 16 Greek works, 710,000 words | Antiphon 1 and 2 (4,279 words) | 88.0 % | 97.3 % |
| the same | Xenophon, Anabasis (56,525 words) | 88.4 % | 98.0 % |
| the same | Philostratus, `tlg0638.tlg001` (83,864 words) | 83.9 % | 96.9 % |
| the same | Euripides, Medea (8,229 words) | 68.6 % | 89.3 % |

- On the Qur'an the model alone is better (77.2 %). The Greek authors are not among those that the
  model learnt from. Words that an edition itself leaves without points are not counted.
- `marks-older-hebrew` and `marks-greek` decide a doubtful word only where they are surer than the
  texts (`MarkModel.surer`). On the books for tuning, that gave 81.1 % of the Hebrew words right,
  and 78.6 % if the model always decided. For Ichkil it is the other way round.
- The Greek model writes a grave as an acute. `Marker` turns it by the words around it.
- `marks-hebrew` is for modern Hebrew only: on the Bible it has 58 % of the words right, and the
  texts more. For texts in modern Hebrew (`he`), `marks-older-hebrew` is still asked first, since the
  texts with that code in the collections are rabbinic.
- The native library of CrispEmbed runs the model if it is there and new enough, some hundreds of
  words in a second in one thread. More threads wait busily for each other, and on a computer with
  other work they took up to fifty times as long.
- Otherwise `DartMarker` does it, also in browsers: 80 to 190 words in a second for each isolate or
  worker. On 5,900 words of Hebrew and Arabic its marks were those of the native library, with
  models of 16 or 32 bits. With 8 bits, 5 words differed, since it rounds only the weights.

The marks of a whole text are stored with it in two layers (`marks_layer.dart`), made once, in
the background. The words themselves stay as printed: they are what is searched, copied and
compared.

- `marked` has each word with its marks, and nothing where that is how it stands in the text.
- `marks` says where they come from: `=<id> <ref>` for an edition that has the same words, the
  share of the reading in per cent and then the other readings for one that a program chose, with
  a `*` before it if that was a model, `?` for a word that was never seen.
- If words were copied from an edition, the text gets its attribution, and its licence if that is
  the stricter one. What is only learnt from an edition does not change them.
- The app shows such words in the place of the bare ones, doubtful ones in grey: a line
  below would run through the points. A tap
  tells the origin and the other readings. A switch goes back to the text as printed.
- Files are written with or without them. With them, the credits say that a program added them. The
  transliteration uses them where they are shown.
- It is offered only for texts that `lacksMarks` calls bare: fewer than 30 % of the words have a
  mark.
- Measured on Isaiah, Jonah and Ruth without their points (28,374 tokens), learnt from the rest of
  `wlc`: 7 to 13 seconds, 600 MB.

## Aids for a text

`aidsFor` lists what the catalogue and the models have for the language of a text and the
languages of the reader. The app shows it beside the text, `folio aids` prints it.

Dictionaries whose sources are too large for phones and browsers (German Wiktionary:
3.4 GB) are made beforehand with `folio_tools/tool/dictionaries.dart` and lie on the site
under `packs/`. `CatalogueEntry.made` names them. So do four texts with large sources (`alsoMade`:
`wlc`, `lxx-swete`, `bsb`, `edh`). For them, `download` goes back to the sources where the site has
no pack, or with `fresh`.

## Import

`CorpusImport` takes files one after the other, so a corpus may be larger than memory. Each
importer gives a pack and what the file says of itself (`describe.dart`). A licence is taken only
if it is on our list; anything else is reported, and the text is for the user's own use.

- Word, EPUB, HTML and Markdown become `Block`s first: headings divide the text into parts
  (`2.7` is the seventh paragraph below the second heading), notes stand on the word before.
- Tables and TMX give one pack for each language. The passages have the same names, so they
  stand beside each other at once.
- `revision` holds the SHA-256 of the file. That is how unchanged files are recognised.
- `exportText` writes credits and licences into every format.
- The files of Vetera Novis count what is beside a division, so question 2 of the Summa is `20`
  there. `importVeteraNovis` takes the numbers from the headings, and divides the text by
  paragraphs (`2.3.1`) or at marks for sections and verses (`17a`, `1.2`).
- Lines of ALTO and PAGE files are counted through a column of the page, not through a region.

## Machine translation

`Machine` is either a model on this device (`LocalMachine`) or a `TranslationService`. The
providers and their addresses are a list in `services.dart`. Keys come from the environment, or
in the app from the settings. `services.json` in the folder of the packs holds what
`folio services add` has set up, without keys; `FOLIO_SERVICE`, `FOLIO_SERVICE_ADDRESS`,
`FOLIO_SERVICE_KEY` and `FOLIO_SERVICE_MODEL` still work. Assistants can only name what is set
up there, so they cannot send texts elsewhere.

`TextTranslation` does the work for the command line, MCP and the app:

- Language models get several passages at once, each after a number such as `[[3]]`. If the
  numbers in the answer do not match, the passages are asked for again in halves. They also
  get the passages before, the words of the glossary that occur, and the wishes.
- Requests are repeated when a service is busy or fails for a moment, up to five times and
  with growing pauses, or as long as it asks. A wrong key ends the use of that service.
- After three failures in a row the work stops, since something is wrong in general.
- `Doubt` lists the signs of a wrong translation. They are stored with it as annotations, so
  readers see them, and `redo=doubtful` can try those passages again. The new translation
  only replaces the old one if it raises fewer doubts.
- Everything goes into the same translation of the text (`<text>-<language>-machine`), which
  names each machine that worked on it.

## Native engines

`native/build.sh` makes one library each of CrispASR and CrispEmbed. Both bring a ggml of
their own, so `library.cmake` hides all symbols but the few functions we call.
`nativeLibrary` finds what came with the program. Without them everything but MADLAD works.

- CrispEmbed is used wherever it is there. It is also in the app for Android. It links words
  in versions newer than 0.17.21; with an older one, the engine in Dart does that (`matchingLibrary`).
- Of CrispASR only the two translators are built (`native/crispasr`), without its speech part.
  It only runs models that the engine in Dart cannot (MADLAD, 1.7 GB, so not on phones).
  Marian models stay with the engine in Dart, since it also links the words.
- The libraries need AVX2 on Intel and AMD, which computers have had since about 2013. On ARM
  they use the basic instructions of 64-bit processors.

## Browsers

- Long work is done by workers (`app/lib/worker.dart`, which becomes `worker.js`): `Jobs`
  does the work, `Desk` gives it to a worker. If there is none, as with `flutter run`, the
  page does it in small steps. Several workers share the analysis of a text and the
  directions for the search by meaning, up to four on computers and one on phones.
- The engines are those in Dart. Nearly all of their arithmetic is in `tool/kernel.c` of
  `folio_translate`, a WebAssembly module of 6 KB with SIMD: products of matrices with eight
  bits, eight rows at a time, attention and activations. It takes a quarter of the memory
  that 32 bits would. `dart test -p chrome` checks it.
- Measured in Chromium with one thread on the same machine, models as in the app:

  | | 36 verses to directions | 8 sentences Arabic to German | Download |
  |---|---|---|---|
  | This engine, 32 bits (before) | 8.5 s | 6.1 s | |
  | This engine, 8 bits | 2.8 s | 2.6 s | 6 KB |
  | CrispEmbed and CrispASR (ggml) | 5.5 s | 5.2 s | 1.2 to 1.6 MB each |
  | The same with our kernel for ggml | 3.3 s | 4.3 s | 1.2 to 1.6 MB each |
  | ONNX Runtime Web 1.31 | 2.6 s | | 15 MB |

  So neither of the others is built in. They also would not tell which words belong together.
- Threads with shared memory made CrispASR at most 1.4 times as fast, and with as many
  threads as processors slower or stuck, since they wait busily for each other. They would
  need headers that GitHub Pages does not send. Several workers need nothing of the kind.
- Chromium stores at most 133 MB as one value, so large files are kept in parts. A write
  counts only when its transaction is complete: a worker that ends earlier takes it along.
- "Relaxed SIMD" was no faster on an Intel processor without AVX-VNNI. On ARM and newer
  Intel processors it may be; WebGPU has not been tried either.

## References

`bible` (USFM codes; English and German names are understood), `lexicon`
(entries), `commentary` (verse ranges), `plain` (whatever numbers the edition
has). Marks inside the text can be cited too: Plato `514a`.

### Citations

`findCitations` finds references in running text: verses of the Bible, the two Summae, and works
of a few authors who are named with them. Aristotle and Plato can be cited by the pages of Bekker
and Stephanus, and everything in Migne by volume and column (`PG 3, 585 B`, `PL XXXII, 661`). It
rather misses one than invents one.

- `canBeCited` knows from author and title alone whether citations can lead to a text. For most
  texts they cannot, and nothing is read to find out.
- What part of Migne a text is, its edition says: `PG 3, 585–998`. Its passages are named by column
  (`patrologia-graeca-works`), or the columns are marks with the volume (`migne-latin`).
- A commentary names its subject in the title, so if the author of a text is known, only the
  author decides whose work it is.
- Verses are counted differently: Ps 50 of a Latin author is Ps 51 in an English Bible. A text
  that does not say how it counts is taken to follow the Bible of its language.
- Editions of one part of the Summa (`Prima Secundae`) have `90.4` for `I-II, q. 90, a. 4`.
- The app works through a library in slices of a few milliseconds (`Slices`), opens one text
  after the other, and keeps only what it found.

### Witnesses

`collateWitnesses` compares two witnesses chapter by chapter if both have the same chapters
(`collationParts`), and book by book for Bibles that count verses differently. Texts that are not
cited alike are compared as a whole; `sharesText` tells first whether they are the same work,
since comparing two different works takes very long and tells nothing. The app only offers texts
in the same language.

## App

- A pack is built on the device from the original source, beside the interface, and
  kept in the app's own folder or the browser's database.
- `Shelf` is a `Library`, so the pages run the same commands as the command line
  and assistants.
- A text is one list that grows both ways from an anchor passage. Jumping means
  choosing another anchor; no heights are measured or guessed.
- The library shows each text by its opening words, in its own script.
- Red marks references and nothing else.
- Fonts come with the app. The web build must not load any from elsewhere, since
  that would reveal what is being read (`web/flutter_bootstrap.js`).
- `tool/icon.py` draws the icon in all sizes.

The code has all words of the app in English, inside `tr('…')`, and `words/german.dart` has
them in German. What the packages say (errors, names of formats and models, grammar) stays
English there, for the command line and for other programs; `trMessage` and `trGrammar` look it
up in `words/german_messages.dart` when the app shows it. A test fails if a text has no German,
or if a translation belongs to a text that no longer exists.
