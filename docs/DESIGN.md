# Design

## Rules

- The printed text is never normalised. Joining the `text` and `after` layers
  gives back the source; folded forms are extra layers.
- Nothing is dropped silently. Importers report what they could not read.
- Every answer names edition and licence.
- First-party code uses [AGPLv3 with the marketplace permission](../LICENSE).
- External software dependencies use MIT, BSD, Apache or MPL. LGPL needs a decision, because a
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
`speaker` names the author of an extract, at the words that name them in the text, and in plays and
dialogues the speaker at each word of a turn: a word without one belongs to all whom its passage names.
In Athenaeus and Gellius it names whom they quote, and `Athenaeus` or `Gellius` at everything else, quotations without a certain author included. In the narrated dialogue of Macrobius' *Saturnalia* the speakers are the guests, and `Macrobius` is at what he says himself.
GLAUx analyses every word but leaves the speakers out. `carrySpeakers` takes them from the edition of the same work in
Perseus (`_spoken` in `collections.dart`): `sameWords` finds the words that both have, and one that only GLAUx has
gets the speaker around it. Under 80 % in common, it says nothing.

In dictionaries made from Wiktionary and the wordnets a token is a line, not a word, and
lines are not folded. That halves their size. `places` has the citations of such a line.

## States of a text

A manuscript, the corrector of a manuscript, a draft, an edition and a scholar with a conjecture have in
common that each has a text of its own, which is that of the others except at some places. So they are one
thing here (`states.dart`). `TextStates.of(pack)` gives:

- `TextState`: a witness, a hand, a stage or an editor, with its name and sign. `base` is the state that it
  changes: the scribe for a corrector, the first draft for the second. Where nothing is said about a state, it has the
  text of its `base`.
- `VariationPlace`: a stretch of the text with its `VariantReading`s. Each says which states have it, whether it stands
  in the text, and what else is known: its kind, the cause, who judged so, and from which reading it arose.
- `textOf(pack, passage, state)`: the text of one state in pieces. Each says how we know it (`StateBasis`): all have it as
  far as the edition tells, the state is named, the state it goes back to is named, nothing is said, or there is a gap.
  **Nothing said is never taken as an omission or as agreement.**

What is stored stays simple. `reading` marks have the words and the names of those that have them; `app` holds
together the readings of one place. `deleted` and `added` marks have the `hand` or the `change` (the stage). `from`, `to`
and `at` count characters after the beginning of the first word, where a place does not begin or end with a word. The section
`states` has what the header of the edition says about the states; older versions ignore it. The text itself is never
changed, so search, citations and links go on as before.

TEI has all this in several forms, and `importTei` reads them into one:

| In TEI | Here |
| --- | --- |
| `listWit`, `handNotes`, `listPerson`, `listBibl` | witnesses, their hands, and who proposes readings |
| `app` in the text with `lem`, `rdg`, `rdgGrp`, `wit`, `source`, `hand` | places and readings |
| `app` with `from`, `to` or `loc`, in `listApp` or `standOff` | the same, looked up in the text |
| `witDetail` and `rdg` of the types `lac` and `ambiguous`, a `gap` as reading | gaps and doubtful witnesses, which are not omissions |
| `note` in `app`, `graph` with `arc` | remarks on a reading, and which arose from which |
| `del`, `add`, `subst`, `restore`, `hand`, `change`, `listChange` | the text before all changes (`first`), after each stage or hand, and at the end (`last`) |
| `surplus` | words that all witnesses have and the editor strikes out |
| `witStart`, `witEnd`, `lacunaStart`, `lacunaEnd` in `rdg` | where an excerpt or a damaged witness has no text |
| `delSpan`, `addSpan` | the same as `del` and `add`, over several lines |
| `transpose` with `ptr` | a reading with the words in the new order |

Hands that are only named by their sign go back to their witness: `01C2` to `01C1` and `01`, `Mc` to `M`. If the edition
names only `Mac` and `Mc`, `M` has what `Mac` has.

**Our own changes** are a state, too. Where we mend a damaged digital text, `addDamage` (`mended.dart`) takes the list of the changes
and adds what the page had as readings of the kind `damaged`, whose witness is the site. The words are found by the words
around them, so it does not matter how the importer divides the text. If the list does not fit the page, the import stops.

**Witnesses that have only a part.** From `lacunaStart` or `witEnd` to the next `lacunaEnd` or `witStart` a witness has no text, and
neither has it before its first `witStart` or after its last `witEnd`. The other end is never guessed: a `lacunaEnd` alone is
reported at the import. Where the edition names the witness for some words within such a gap, it has these.

**Verses that an editor strikes out.** Prints mark with `delSpan` what the editor holds to be spurious, sometimes a whole scene with its
numbers. These words stay in the text, are shown in a lighter colour, and the details of the passage say so (`isStruckOut`). Only if
the mark names a hand, a stage or how the words were crossed out, or if the file is a transcript (`sourceDoc`), was it done in the source. Then
the words are no longer in the last text, as with `del`.

The order in which hands without a list of stages wrote is not known, so each has only its own changes on the text of the writer.

`folio states <text>` lists the states, with `--state=` and `--ref=` shows one, and with `--ref=` alone all texts of a passage.

**Readers write readings of their own** (`own_readings.dart`): what witnesses have instead of some words, between two of them, or that they leave
them out or have a gap. These are `reading` marks like all others, with the time in `own`. What the edition says about a witness
stays in the pack, but the reader's reading stands above it. `readingsOf` compares a transcript that is here as a text with the
edition, and makes a reading of each difference. Such a witness is `collated`: where nothing is said, we know that it has the words of the edition.
Its text, put together from the apparatus, was equal to the transcript word for word: Matthew after Robinson and Pierpont and after Westcott and Hort,
and Nestle's whole New Testament, each as a witness of the SBL edition. Only at some verse divisions do the words stand in the neighbouring verse. When a
text is downloaded anew, `keepOwnReadings` takes the readings along if their passage has not changed, and says how many are lost.

**The states in TEI.** The export writes them in the forms above (`tei_apparatus.dart`). Places that lie within one another stand in the text
(`app`), those that overlap or go beyond a passage in `standOff`, with `from` and `to`. A witness that was compared as a whole has a `note` of the type
`collated`, and is named at the `lem` wherever it has these words. We read what we wrote, and compared the text of every state in every
passage: no difference in the test texts above, in the SBL edition with a witness of our own, and in the Greek New Testament of STEP (218,003 words,
10,616 places). The files are valid after the schema of the TEI.

**A state can be read like any text.** `packOfState` (`state_pack.dart`) makes a pack of its text in memory, with the same passages. It is not
stored. Its id has the text and the state (`sblgnt.state-RP`), `Shelf.open` makes it when it is asked for, and it goes when the text goes. So
the columns, the search and the collation need no code of their own for it. Words that the state shares with the edition keep their lemma and
grammar; its own have none. `state` marks say where it differs, where nobody knows, and where it has a gap, and the page shows
that in colour, grey, and as `[…]`. For the whole New Testament this takes 0.8 s.

**More than two at once.** `versionsOf` gives the texts that a passage has in all its states, each with those that have it. In the
details they stand below one another, and what is not as in the edition is coloured. The answer from Münster for a
verse goes the same way (`manuscriptVerse`), so one sees the whole verse of each manuscript there and not only its readings. *All
others* of its apparatus are Greek manuscripts, not Fathers and versions.

**Checks.** For each state of the test texts, a separate program made its text from the TEI, and both had to be equal: a collation of
3 John with 137 witnesses, one of Ephesians with 73, a critical edition of the *Bellum Alexandrinum* with 26 witnesses and
hands and 80 scholars, Mark 1 in Codex Sinaiticus with five correctors, Codex Bezae and Codex Ephraemi, 12 pages of the
manuscript of *Frankenstein*, 107 papyri, and six scholastic works. Only one deletion in the print of Aldus differs, in the *Bellum*,
where our reading is the right one. For editions there is a harder test: the text that the apparatus of
the SBL gives for Robinson and Pierpont, against the text that they published, in Matthew, Mark, Romans and Revelation.
2,187 of 2,575 verses are equal. In 125 more only the spelling or the order of the words differs. The rest shows the limit of the
apparatus: it leaves out differences in spelling, and does not say which of several equal words it means.

The live apparatus from Münster was tested against Münster's own transcripts, which it does not use: 52 texts of nine manuscripts in eight verses of Mark,
Acts and Jude. 48 are equal as far as the apparatus tells, apart from spelling. One more has οὐκ for οὐχ. In Acts 2:38 the
apparatus and the transcripts of 33 and P74 contradict each other, and in Mark 2:5 the apparatus does not mention a slip of the pen in 02.

**How the witnesses are related** (`genealogy.dart`). Scribes used several copies, so a tree with lost ancestors rarely fits. The Coherence-Based
Genealogical Method of Münster asks for each text which other ones explain it:

- At each place the edition says which reading arose from which (`graph` and `arc` in TEI). Slips and spelling count as agreement. Where an editor left the order
  open, it stays open.
- `kinOf`: two witnesses agree at so many places, and at others one of them has the older reading. Who has more older ones has the older *text*. That
  says nothing about the age of the manuscript.
- `descentOf`: the fewest changes from older texts by which every reading of a witness is explained. The search is exact, but stops after 400,000 steps
  and then says so. The tree puts each witness below the one of them with which it agrees most, and names the others.
- `originsAt`: who has a reading though the nearest ancestors have another one. Three such witnesses mean that the change was made three times, or that
  copies were mixed, or that the order of the readings is wrong.

Witnesses with words at less than a third of the places are left out and named, since a small fragment agrees with everybody. A witness that is named for two readings of a
place does not count there. Most editions do not say in which order the readings arose. Then we only count agreements, unless the reader decides that the text of the edition
is the oldest. We never decide that ourselves: for a printed manuscript it would be wrong.

**Readers judge themselves** which reading arose from which: `withDescent` puts one `descent` mark at a place, with pairs of a reading and the older one. It counts instead
of what the edition says there, which stays in the pack, and `TextStates` gives it as the `parent` of each reading. So the family, the export to TEI and a new
download (`keepOwnReadings`) need nothing more. An empty `parent` means that the order is open, which is something else than that nobody has said anything.
A circle is refused.

`folio family <text>` shows the tree, `--witness=` one of them, `--ref=` a passage, and `--within=` counts one book only. In the app it is behind
*Manuscripts, hands and stages…*. The numbers were tested in three ways: with the example of open-cbgm and what its tests expect; with a second program, written from the
rules in another language, on 3 John (137 witnesses, 95 places, all pairs, ancestors and smallest explanations equal, but for 1505, which that
edition names for two readings of one place); and with random families, in which all possible explanations were tried. We have not compared our numbers with those that open-cbgm
itself gives for 3 John.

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
For 18 Bibles (`finishedMeanings`) the directions are made already, 3 to 14 MB each, by
`tool/meanings.dart`. `beginMeaning` fetches them. They name a digest of the words as the model
reads them, and serve only for a text with the same one; otherwise the device computes them. To look
for passages like one in such a text, no model is needed then; for words of one's own it is.

## Translations

- A translation is a pack of its own. The layer `link:<source>` holds, for each word, the
  numbers of the words in the source passage, with `?` where a program was unsure.
  Editions with Strong's numbers on both sides need no stored links.
- `TranslationLinks` learns word pairs from the two texts and from other linked
  translations. If the texts are divided differently, `TextMatcher` first matches
  sentences by length, names and learnt words. With the verse numbers of a Bible hidden,
  86 to 98 % of the words came back into the right verse.
- The translation may be a part of a volume, or have a preface. `TextMatcher` first looks for the
  straight line through both texts along which names and known words meet more often than chance
  has it, and matches there. What stands before and after is left out of the copy, which says so.
- A model for the search by meaning can say which sentences mean the same (`alignmentSemantics`,
  `folio align --semantic=meaning`; by itself if one is installed). Each sentence is read once. It
  counts beside length, names and learnt words, not instead of them (the app offers it with the
  question whether to match): of multilingual-e5-small's
  nearest English sentences to Plato's Greek, only 12 to 22 % are in the right section.
- Whether a result can be relied on is tried out: words learnt from every other pair of sentences
  must tell the remaining pairs from sentences nearby (`TextMatcher.proof`). Chance gives 0.5.
  `reliable` needs 0.75, `approximate` 0.65, and no stretch of about 50 sentences below 0.6;
  `doubtful` names those.
  How many sentences found a partner says nothing: with another work it can be 99 %.
- Known places (`--anchors=227a=12,230b=15`) guide the matching. Numbers of passages that are
  printed in the translation are suggested by `suggestAnchors`; since page numbers look the same,
  they are only used if `proof` is better with them, and only tried if no model helps.
- `tool/schleiermacher.sh` divides the scanned volumes of Schleiermacher's Plato so. In the first five
  volumes all 30 works were found where they are, none on the words of another, and all are called
  `reliable` (without a model five of the 26 that were tried were not, and the Parmenides was lost).
  Of some 35 places that were read beside the Greek, one was a few sentences off. The Republic
  comes from an edition of 1870, whose notes `tool/platos_staat.py` leaves out by where the lines stand
  on the page. That edition prints the numbers of Stephanus in the margin: of 209 that could be
  read, all fit, not counting that the scan often reads 3 for 2.
- Misread words are corrected first (`Misreadings` in folio_core). A word that no reference text has is
  replaced by a known one if changes of similar letters lead there and that is far more likely than a rare
  word; how likely each change is, is learnt from the scan in four rounds. Only beginnings of known words
  are followed, so that a volume of 500,000 words takes seconds. The reference for Schleiermacher is the
  idealism edition (3.1 million words, Fichte to Hegel). Of 628,000 words of its own clean text, tried on
  authors or volumes left out, its first version changed 72, nearly all of them real misprints or words that a line had
  broken; of 483,000 words of clean Latin and French, 19. It cannot see a wrong word that also exists, such as `hatte` for `hätte`.
  The reference is respelled as the print is: `æ`, `vnum` and `siue`, `eius`. A letter that the reference never
  has, such as `ı` or a Latin `í`, is misread in any case. So is a word with three letters that never stand
  together there: `flnis` occurs 89 times in one volume of Bonaventure and would else pass for an old spelling. Latin letters with a stroke that were read as `é`, `ü`
  or `ã` stay, since they are short for `em`, `um`, `an`: that is for `writeOutAbbreviations`, below.
  A word that the reference has at most once in 100,000 counts as a misprint there if the scan has it far more
  often (`hoe` for `hoc`). A word that is frequent in the scan would pass for an old spelling, unless as many of
  a look-alike are missing and the same letters are misread in a dozen other words: so `sie`, 762 times in one volume,
  is `sic`, and Schleiermacher's `sieh` stays. It is enough that
  the letters are misread so in a dozen words if no other text has the word and nothing else comes near: so 79 `vidc`
  are `vide`. But a word that the other texts have themselves is only a misprint there if a look-alike is a hundred times
  as frequent: `papa` in a volume on the popes, `basilica` and `cepit` stay, and so does `Willelmus`. A digit between letters is misread, a number is not.
- `folio_tools/tool/correction_benchmark.dart` compares a corrected scan with the same work as people have
  typed it. The texts compared with were not among the reference, nor were others of their author, except for
  Augustine:

  | scan | words compared | right before | right after | corrections that are right |
  | --- | --- | --- | --- | --- |
  | Migne 122, Eriugena | 164,596 | 89.7 % | 96.5 % | 98.2 % |
  | Migne 25, Jerome | 129,244 | 85.5 % | 94.4 % | 96.6 % |
  | Migne 42, Augustine | 122,116 | 89.5 % | 96.3 % | 97.4 % |
  | Migne 82, Isidore | 96,064 | 84.5 % | 93.9 % | 96.9 % |
  | Migne 76, Gregory | 62,092 | 88.3 % | 94.9 % | 95.7 % |
  | Migne 64, Boethius | 27,808 | 81.4 % | 93.4 % | 96.6 % |
  | Quaracchi V, Bonaventure | 44,035 | 79.1 % | 94.0 % | 98.4 % |

  Of 646,000 words, 93 that had been read rightly were spoilt. The share before is lower the more can be
  compared, since a word that is put right joins two stretches. Stretches that are quite illegible cannot be
  compared, so whole volumes are worse than this.
- `importColumns` (`scanned_columns.dart`) reads a scan in two columns from the DjVu XML of the Internet
  Archive, which has the place of each word. The gap between the columns is the emptiest strip in the middle (of a stretch of the page, if wide text hides it on the whole), and
  may lean. Lines that run across it, headings and notes, divide the page into zones, and each column of a zone is read by
  itself. Heads of pages, the letters A to D and slivers of the next page are left out. Notes below the text wait
  for the end of the paragraph. The numbers of the columns, a third of them misread, go up by two from page to
  page; the way through the book on which the most of them fit gives them all. They begin again only where the
  next of the volumes that the scan has begins (42 and 43, 75 and 76); `$01` is 501. They become marks like those
  of the typed editions, so that “PL 122, 441” opens there. Words of the typed edition that are found in the
  scan in the right order, before (read across the page) and after, both before misread words are corrected
  (Migne 25 has 73.9 % after that, where it had 58.8 %):

  | scan | compared with | in order before | in order after | anywhere |
  | --- | --- | --- | --- | --- |
  | Migne 122 | Eriugena, De divisione naturae | 62.0 % | 75.5 % | 76.8 % |
  | Migne 25 | Jerome on Ezekiel | 48.5 % | 61.0 % | 62.6 % |
  | Migne 76 | Gregory on Ezekiel | 45.4 % | 58.6 % | 61.8 % |
  | Migne 64 | Boethius on Porphyry | 49.9 % | 57.5 % | 60.4 % |
  | Migne 42 | Augustine, Contra Faustum | 76.9 % | 76.9 % | 78.1 % |

  The shares are low because only runs of three words read without a mistake count. Of 588 columns that
  the typed Eriugena marks, 576 begin at the same word, 11 within sixty words, and one is a page without columns.
- `writeOutAbbreviations` (`abbreviations.dart`, `folio expand --from=…`) writes out what old Latin prints
  abbreviate, in the layer `edition`; `text` keeps the print, and a search looks into both. A sign can stand for
  many things (`ã` for `am`, `an` or, misread, for `ct` and `cū`), so it takes all the words that it allows and
  that other Latin texts have, and of these the likeliest way through the text by pairs of words. How often a
  sign stands for what, it learns from the print in three rounds: `qå` comes out as `quod` 580 times, `ĝ` as `quam`
  or `quod`. A word stays as printed if another one comes near, as with `formā` and `forma`. With 83 texts
  of 8.8 million words as the reference, the Cusanus of 1514 takes 11 seconds. Of its 314,656 words 58,638 have a
  sign, and 39,150 are written out. Compared with the proofread text, at words whose two neighbours are clear:

  | | words with a sign compared | right as printed | written out | right of these |
  | --- | --- | --- | --- | --- |
  | De docta ignorantia | 709 | 7 % | 95 % | 96 % |
  | De visione Dei | 341 | 10 % | 92 % | 95 % |

  Where the scan is worse, fewer can be written out: 67 % of all. Of all words of the two works, 45 and 51 %
  are found in the right order instead of 34 and 42 %; the others are misread otherwise, or cut apart (`reperíun tur`).
  Prints before 1500 that a better program read, such as those from Reichenau, have the signs themselves: `ꝑ`, `ꝓ`, `ꝰ`, `ꝫ`, `ꝝ`,
  `ꝯ`, `ꝙ`, `⁊`, a hook for `ur` (`dicit̉`), letters over letters (`qͥ`). Where at least one word in 500 has one of these, a stroke is
  never a misread letter, words that no other text has are written out by the rules of the signs, and stems such as `ep̄` and `xp̄` take any
  ending. If the print has `que` for `quae`, so do the words written out. Measured on four prints with 96,000 such words, against the editions in Migne:

  | | words with a sign compared | written out | right of these | pairs of neighbouring words that a search finds |
  | --- | --- | --- | --- | --- |
  | Gregory, *In Ezechielem* | 16,953 | 100 % | 94 % | 40 → 79 % |
  | Gregory, *Dialogi* | 8,589 | 100 % | 90 % | 38 → 77 % |
  | Cassiodorus, *Historia tripartita* | 17,222 | 99 % | 85 % | 37 → 63 % |
  | Gregory, *Regula pastoralis* | 6,869 | 100 % | 92 % | 39 → 74 % |

  Many of the others are only spelled otherwise (`nanque`, `eundem` for `eumdem`), or the edition itself is misread, as is that of Cassiodorus.
  The Cusanus stays as it was.
- `folio_tools/tool/corrected.dart` makes finished packs of scans corrected so, as `tool/corrected_works.json`
  lists them with the texts whose words it goes by; `generate_works.py` then offers them in place of the raw scan.
- `folio_tools/tool/alignment_benchmark.dart` measures this. Words in the right Stephanus section,
  for six dialogues of Plato (Burnet's Greek, Loeb's English, cut into pages of 400 words):

  | | before | now | with the model |
  | --- | --- | --- | --- |
  | complete | 89–93 % | 89–93 % | 91–94 % |
  | one letter in 25 misread | 87–93 % | 87–93 % | 91–94 % |
  | every tenth section missing on both sides | 51–63 % | 51–63 % | 85–90 % |
  | in a volume between two others | 1–4 % | 57–94 % | 91–95 % |

  With Jowett's freer translation, 77 to 86 % of the words of five complete works are in the right
  section and practically all others in the one beside it. Two of the five are called `reliable`,
  one `approximate`, and two `doubtful`, each for one stretch: with a free translation the trial
  is stricter than it need be. No work beside the wrong translation got past `doubtful`.

  The 57 % is the Parmenides, which has few names; it is called doubtful, and so are all six
  pairs of works that do not belong together. The weight of the model was chosen on four of the
  dialogues; the two others gained as much. The Greek New Testament finds its verses in the whole
  Luther Bible with 97 % (before: 0 %).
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
  The same holds for a passage that has several numbers: `19.2.38-47` of FitzGerald's Attar stands
  beside each of these ten couplets (`Pack.spanning`), whatever order the two texts have. The numbers
  may also be those of sections: `19.2-4` stands beside `19.3.1`.
- Lines beside groups of lines (`LineGroups`). A prose translation of Homer or of a Greek play has a
  number only every five lines or so, as the reference of a paragraph or as a mark within it. What
  stands from 35 to 40 renders the lines 35 to 39. The numbers that both texts have, in the longest
  row with the same order in both, divide them into groups; a line belongs to the last such number
  before it. `alongside` and `alignedLines` go by the groups wherever they tell more than the
  references. Groups must cover most of a text, and what stands beside them must have the length of
  the whole group and not of its first line; so a translation that leaves out sections has none.
  With the marks within the paragraphs hidden, the comparison of sentences puts 83 to 85 % of the
  words of the *Iliad* and the *Odyssey* into their own five lines, and nearly all others into the
  next ones; with the marks, all stand there. Links between words count the words of the passage with
  the same number first and then the rest of the group (`linkPlaces`), so older links stay right.
- Paragraphs within sections (`LineGroups` too). Prose is often cited by sections, and only the import
  numbers the paragraphs in them. If a section has seven in one text and eight in the other, the third
  need not render the third. Then the section is one group, and the comparison of sentences divides it;
  it may cut at the end of a paragraph more easily than within one. Headings and names of speakers that
  only one text has do not count as paragraphs. With the paragraphs of a section put together in one
  text, 98.3 % of the words of works that were not used for tuning stand beside their own paragraph,
  and 51.3 % by the numbers alone.
- Numbers that are off. An edition may leave out a number, so that all sections from 40 to 60 are one
  too high. The lengths show it: a neighbour fits clearly better than what has the same number, or a
  row of twelve fits hardly better than if it were shuffled. Such a stretch becomes one group as well.
  Of the words in stretches that were shifted for a test, 94.4 % stand beside their translation, and
  5.4 % by number; around them it is 99.4 %. Texts whose sections all have much the same length keep
  their numbers, as do those where one text lacks many of them.
- `dividedAlike` holds if such groups cover more than 70 % of both texts. Otherwise a text is matched
  anew, sentence by sentence.
- `onlyBeside` finds passages that only the translation has, so that none is left out silently. The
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

### Who speaks in a scanned translation

`tool/src/who_speaks.dart` gives a translation the layer `speaker` by the original's. In Schleiermacher's Plato the
names before what is said are in spaced small capitals, which the scan read in hundreds of ways, and some it left out.

- What could be a name is set beside the turns of the original, so that as many as possible fit in the same order, and
  in the same section or up to three away. How alike two names are is told by the letters that this scan confuses.
  A word that also occurs in small letters (`Also.`, `Freilich.`) is no name.
- From one name to the next is one turn only if the two follow each other in the original. If one
  between them is missing, only the first sentence is sure, and where the original has one speaker in this section and in
  those beside it, the whole of it (a funeral speech goes on for 13 pages). The rest has no
  speaker, which counts as anybody's: a wrong name would be worse.
- A misread name is put right in the text, and `misread` keeps what was read.

A check that does not depend on the names: nobody calls to himself. Of 523 times that someone is called by name (`o
Sokrates`) in the 20 dialogues without a narrator, 484 are said by another, 30 have no speaker, and 9 are in the mouth of
the one called: all of them quote what somebody else says or might say.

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

- The files of a GitHub release cannot be loaded by web pages, so we have our own copies of
  greCy (see [Finished files](#finished-files)), in parts of less than 100 MB. The part `senter`
  of `perseus_trf` needs vectors that the package lacks: spaCy 3.8 stops there, we leave it out.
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
  9,700 of 250,000. That makes the file 100 MB in place of 302, small enough for phones.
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
- What a model says of itself is not how often it is right. Ichkil never gives a letter more than
  about 0.9, so that the product over a word fell below 90 % for 998 of 1,000 words, and all of them
  were grey. For `marks-arabic` and `marks-hebrew` the share is now that of the least certain
  letter, turned into the share of the words that were right there (`MarkModel.measured`, on WikiNews
  and on the test texts of Nakdimon). In Arabic news 27 % of the words are then doubtful, and 80 % of
  the wrong ones are among them. In Luke, learnt from the rest of `vandyck`, 80 % of all words are
  sure instead of 59 %, and 97.2 % of them right instead of 98.2 %. Which words are chosen is the same.
- The two models that are compared with the texts keep the share of the whole word. With the other
  one, Greek lost 0.2 % of its words, since the texts are too sure of themselves as well.
- For a doubtful word that a model decides, its next two readings are named as well: the marks of one
  letter changed, or a Greek accent moved (`Reading.others`, without a share, since it would not
  compare with those of the texts). The right reading is then among those named for 98.2 % of the
  words of Luke instead of 97.3 %, for 89.8 % of Ruth, Jonah, Malachi and Ecclesiastes instead of
  88.7 %, and for 80.3 % of seven suras instead of 78.4 %. `DartMarker` finds them itself; the native
  library has them since `crispembed_diacritizer_read_words`, and without it there are none.
- The Greek model writes a grave as an acute. `Marker` turns it by the words around it.
- The rules for Greek are not offered. On Euripides and Xenophon (15,562 words) they have 90.8 % of the
  words right alone and 90.9 % with the texts, `marks-greek` with the texts 92.6 %. Asked only where
  that is still in doubt, they would make it 92.9 %.
- `marks-hebrew` is for modern Hebrew only: on the Bible it has 58 % of the words right, and the
  texts more. For texts in modern Hebrew (`he`), those for older Hebrew are still asked first, since
  the texts with that code in the collections are rabbinic.
- `marks-older-hebrew-rules` is no model but the substitution rules of the font Niqqud Noto, which
  `RuleMarker` applies to the text (2.7 MB, 0.4 s to read, then 4,000 words in a second or more). Rules
  do not say how sure they are, so `restore` compares them with the texts (`rules: true`). Where both
  agree, the word is that of the texts. Learnt from `wlc` and `mishnah`, words right:

| Tested on | Texts alone | With `marks-older-hebrew` | With the rules |
|---|---|---|---|
| Rashi on Genesis and Leviticus (6,033 words) | 75.0 % | 77.7 % | 82.7 % |
| Jerusalem Talmud, Berakhot and Peah (6,007 words) | 60.7 % | 62.4 % | 68.5 % |
| six tractates of the Mishnah, not learnt from (14,134 words) | 84.1 % | 86.5 % | 85.2 % |

- The Mishnah is pointed after the Kaufmann manuscript, in its own way, which the model has learnt.
  Other rabbinic texts are not, so the rules come first. The Bible is no test: the rules contain it.
- Where the rules contradicted the likeliest reading of the texts, they were right for 62 and 47 % of
  the words if the texts had theirs too, and for 50 and 34 % if not (Rashi, Talmud). They are shown
  with 55 and 45 %, and all of these words count as doubtful.
- Rules decide only where the texts are not sure enough, and how sure is enough depends on the text:
  50 % if they know all of its words, 90 % if a tenth of them is missing (`Marker.sureAgainstRules`,
  from 5,000 words of the text). Fitted on 40 pairs of what was learnt and what was tested: 0.25
  points below the best limit for each on average, where a fixed one of 90 % is 0.97 below.
- Where `marks-rabbinic-hebrew` is installed beside the rules, it reads in `he` the words whose
  least certain letter has 0.8 or more (`MarkModel.overRules`, `helperOf`), and the rules the others. It is
  not asked for the Bible, which the rules contain. Naming one in `--model=` uses that alone. The
  limit was chosen on other texts than these. With the first version of the model, after `wlc`, `mishnah` and
  Shabbat of the Jerusalem Talmud:

| Tested on | Rules | Model alone | Both |
|---|---|---|---|
| Rashi on Genesis and Leviticus (6,033 words) | 82.9 % | 78.2 % | 84.0 % |
| Jerusalem Talmud, Berakhot and Peah (6,007 words) | 75.6 % | 78.1 % | 79.1 % |
| the same, all of it, with its quotations of the Mishnah (60,504 words) | 75.8 % | | 79.3 % |
| six tractates of the Mishnah, not learnt from (14,085 words) | 86.4 % | 82.3 % | 86.9 % |

- With 0.9 or more (`Marker.overTexts`) for its least certain letter, such a model overrules texts, too, that
  are sure. These may follow another tradition: the Mishnah of the Kaufmann manuscript has רְבִּי and אֵינוּ where
  other editions have רִבִּי or רַבִּי and אֵינוֹ. The limit was chosen on the texts for tuning. The words stay doubtful:

| Learnt from | Tested on | Before | With it |
|---|---|---|---|
| `wlc`, `mishnah` | Jerusalem Talmud, Berakhot and Peah (6,007 words) | 74.8 % | 79.7 % |
| `wlc`, `mishnah` | Rashi on Genesis and Leviticus (6,033 words) | 83.7 % | 84.3 % |
| and Shabbat | the two tractates, all of them (60,504 words) | 79.3 % | 80.3 % |
| and Shabbat | Rashi on Leviticus, all of it (21,730 words) | 82.9 % | 83.8 % |
| `wlc`, 57 tractates of `mishnah` | the other six tractates (14,085 words) | 87.3 % | 86.0 % |

  The last row hardly happens in practice: a Mishnah is recognized as a quotation of `mishnah`, which has all tractates.
- On pointed texts from Wikisource, which came later and are of kinds not tested before. "Agreeing" also counts words where the printed text only
  leaves marks out, such as the sukun in الْ. The Hebrew was tested after `wlc` and `mishnah`, with rules and third model, the Arabic after `vandyck` with
  `marks-arabic`. None of the Hebrew is in what the third model learnt from; Ichkil may have seen the Arabic books:

| Tested on | Right | Agreeing | Sure | of these right |
|---|---|---|---|---|
| Hebrew poems of the Middle Ages (6,671 words) | 73.1 % | 76.4 % | 46 % | 88.3 % |
| Aboab, *Menorat HaMaor*, every 40th part (7,499 words) | 80.6 % | 82.9 % | 52 % | 93.6 % |
| al-Ġazālī, *al-Mustaṣfā*, samples (8,475 words) | 88.2 % | 92.1 % | 80 % | 93.5 % |
| Abū l-ʿArab, *al-Miḥan*, samples (7,558 words) | 83.6 % | 92.1 % | 76 % | 89.2 % |
| al-Rāzī, *Muḫtār al-Ṣiḥāḥ*, samples (5,699 words) | 83.6 % | 84.1 % | 61 % | 97.0 % |
| al-Fayyūmī, *al-Miṣbāḥ*, samples (5,891 words) | 80.2 % | 83.6 % | 61 % | 91.9 % |

  Verse is the weak point: rare forms, and endings that only the sense decides. The poems have 63.3 % with the model alone, and 58.6 % with
  `marks-hebrew`, so the rules matter most here. More context hardly helps: four lines read together instead of one give 65.0 % with the model alone, but 0.2 points with the rules.
  *Kinnot* to learn from gains nothing, and the prayer book gains 1.1 points, mostly because it has some of these poems.
- Without the rules it does so as well (`MarkModel.overrules`). Words right on samples, after `wlc` and
  `mishnah` or, for the Mishnah, `wlc` and `rashi`; in brackets with Sefer HaChinukh as well:

| Tested on | Before | With it |
|---|---|---|
| Jerusalem Talmud, Berakhot | 76.4 (77.5) % | 82.1 (81.6) % |
| Rashi on Leviticus | 81.5 (84.8) % | 82.0 (84.6) % |
| Mishnah | 80.6 (81.7) % | 80.9 (81.9) % |

- For `he`, Sefer HaChinukh (`moreMarksFor`, CC0, 4 MB) is offered to learn from beside the Mishnah. It was
  the best of six pointed editions of Sefaria on every sixth passage of Rashi on Genesis. On half of Leviticus
  (10,787 words) it gains 81.6 → 84.7 % with the rules, and 83.4 → 85.4 % with rules and model. The
  Jerusalem Talmud gains nothing (79.4 and 79.3 %). Nobody says who pointed it, so nothing is measured against it.
- The app and `folio aids` say what each of these gains beside what is installed (`marksGain`), for `he` by a
  wider test below. For `he` on half of Rashi on Leviticus (10,785 words), after `wlc` and `mishnah`; for `arc` on parts of
  Berakhot and Peah of the Jerusalem Talmud (16,168 words), after Shabbat as well. Words right:

| | Texts | and rules | and model | and both |
|---|---|---|---|---|
| `he` | 76.7 % | 81.7 % | 83.7 % | 83.8 % |
| `he`, with Sefer HaChinukh | 82.8 % | 84.7 % | 85.8 % | 85.7 % |
| `arc` | 74.8 % | 76.3 % | 82.0 % | 81.1 % |

  These are for the second version of the model, which has also learnt from legends of Project Ben-Yehuda.
  The first had 82.4, 85.0 and 81.8 %, and 83.4, 85.4 and 80.8 % with the rules. The rules gain nothing for Aramaic
  beside it, so it reads that without them (`markModelsFor`). On a quarter of Rashi on Genesis
  they still gain 83.5 → 84.6 %, and lose 85.0 → 84.7 % with Sefer HaChinukh, so Hebrew keeps them.

  The figures for the Bible, Arabic and Greek are those of the table above: five books of `wlc`, four of
  `vandyck`, and the Anabasis.

  *Sefer HaAggadah* (`ben-yehuda-pointed`, public domain, its editors are known) is about as good to learn from. On
  an eighth of Rashi on Leviticus and of Berakhot (6,874 words), words right:

| | Texts | and rules | and model | and both |
|---|---|---|---|---|
| `wlc` and `mishnah` | 66.9 % | 73.7 % | 81.1 % | 81.3 % |
| with Sefer HaChinukh | 71.0 % | 74.9 % | 81.8 % | 82.0 % |
| with Sefer HaAggadah | 71.5 % | 74.6 % | 82.0 % | 81.5 % |
| with both | 73.1 % | 75.2 % | 82.4 % | 81.8 % |
| with Rashi on the Prophets and Writings | 72.0 % | 74.9 % | 81.7 % | 81.7 % |
| with that, Ramban, Sforno, Kli Yakar, Or HaChaim and Bahya | 75.4 % | 76.6 % | 82.6 % | 82.4 % |
| with Onkelos and Jonathan | 67.9 % | 73.9 % | 81.1 % | 81.4 % |

  The model has learnt from Sefer HaAggadah itself, so its gain there is small. The six commentaries
  (`bible-commentaries`) help Rashi most: 76.5 → 87.8 % from the texts, 83.5 → 88.3 % with the model. Some of that is because
  they quote him on the same verses; for Berakhot, texts alone gain 62.2 → 69.3 %. With so much to learn from, the rules add
  nothing. The Targums add little for the Talmud, whose Aramaic is another.
- The Babylonian Talmud has no free pointed edition, but Ein Yaakov (`sefaria-pointed`) has its narrative parts. On an
  eighth of those from Berakhot and a twelfth of those from Sanhedrin (6,142 words), after `wlc` and `mishnah`, 70.9 % come out
  right from the texts, 80.5 % with the rules, 79.9 % with the model and 81.6 % with both. Nobody says who pointed it.
- The six commentaries also help with other works. On samples of the Kuzari, Kav HaYashar and Ein Yaakov on Berakhot (6,288
  words, `sefaria-pointed`):

  | Learnt from | texts | rules | model | both |
  | --- | --- | --- | --- | --- |
  | `wlc`, `mishnah` | 67.0 % | 81.1 % | 77.9 % | 81.9 % |
  | and the six commentaries | 83.9 % | 84.8 % | 84.3 % | 84.3 % |

  With them, the rules alone are as good as the model here.
- Most of that comes from their number. Means of seven samples (12,145 words: Rashi on Leviticus, Berakhot of the Jerusalem
  Talmud, Kuzari, Orchot Tzadikim, Kav HaYashar, Ein Yaakov on Shabbat, and tales of Nachman of Breslov), after `wlc` and
  `mishnah`:

  | Learnt from as well | texts | rules | model | both |
  | --- | --- | --- | --- | --- |
  | nothing | 69.0 % | 80.4 % | 79.5 % | 82.4 % |
  | Sefer HaChinukh | 76.3 % | 81.8 % | 81.8 % | 83.2 % |
  | Or HaChaim | 78.2 % | 82.0 % | 82.5 % | 83.2 % |
  | Sefer HaChinukh and Or HaChaim | 79.9 % | 82.6 % | 83.2 % | 83.7 % |
  | and Ramban | 81.2 % | 83.4 % | 83.7 % | 84.1 % |
  | Sefer HaChinukh and all six | 83.3 % | 84.0 % | 84.6 % | 84.6 % |
  | and six parts of Sefer HaAggadah | 83.2 % | 84.2 % | 84.7 % | 84.7 % |

  So Or HaChaim is the second further text that the app offers (`moreMarksFor`), except in browsers, which may not download it.
  It was the best of Rashi, Ramban, Sforno, Kli Yakar and Or HaChaim.
  To learn from all six took 8 seconds and 370 MB in all; those left to the guide gain less than a point beside the models.
- All these figures are for the second version of the model. The third (27 December 2026) has also learnt from *Kav HaYashar*,
  other editions of Metsudah Publications and more prose of Project Ben-Yehuda. So it is measured without *Kav HaYashar*: two
  samples of each of the other six works (18,999 words; for Or HaChaim alone the same samples), means of words right,
  second version → third. `marksGain` has these figures for `he`:

  | Learnt from as well | texts | rules | model | both |
  | --- | --- | --- | --- | --- |
  | nothing | 68.9 % | 79.8 % | 79.3 → 80.5 % | 82.1 → 82.5 % |
  | Sefer HaChinukh | 76.1 % | 81.2 % | 81.7 → 82.5 % | 82.9 → 83.3 % |
  | Or HaChaim | 77.6 % | 81.1 % | 82.8 % (third) | 83.2 % (third) |
  | Sefer HaChinukh and Or HaChaim | 79.3 % | 81.7 % | 82.8 → 83.4 % | 83.1 → 83.5 % |

  Berakhot and Peah of the Jerusalem Talmud, after Shabbat as well (15,684 words): 81.8 → 82.3 % for the model alone.
- One model is enough for all older Hebrew. On Ruth, Jonah, Malachi, Ecclesiastes and Isaiah (22,950 words), which no model
  has learnt from, after the rest of `wlc` and `mishnah`: 72.5 % from the texts, 76.5 % with `marks-older-hebrew` and
  77.8 % with the third version of `marks-rabbinic-hebrew`. So that is offered for the Bible, too, and the older one no more
  (`MarkModel.outdated`). Where the older one is here alone, it is used as before.
- More texts will hardly help. Of 1,877 words that are wrong with Sefer HaChinukh and all six (rules and model), the texts know
  the right form of 1,032, such as `לְךָ` for `לָךְ`; of 450 they know only other forms, and 395 are not in them. A better choice
  between known forms could thus bring up to 8.5 points. In 177 words only the dagesh of the first letter is wrong, as some
  editions leave it out after a vowel. To set it always, or by that rule, gave 84.1 and 81.4 instead of 84.6 %, so it
  stays as learnt.
- To weigh texts, rules and model by a formula (log-linear, over the known forms and what the two read) does not help. Its
  weights were fitted on other passages of the seven works (10,736 words). On the samples it gains 83.2 → 83.6 % with
  Sefer HaChinukh and 83.7 → 84.5 % with Or HaChaim as well. But if each work is judged with weights fitted on the other six,
  it has 83.0 and 83.8 %: it learns how these editions point, not how to choose. The score of the model for each known form
  added nothing to that. Its certainty is also too high: of words with 0.98 or more, 95.9 % are right.
- Sifrei Devarim is pointed, too (Sefaria, CC0), but only its punctuation is ascribed to someone, Dan
  Be'eri. As with the other "Vocalized Editions", nobody says who or what pointed it, so no model is
  trained on it.
- What the texts found likeliest without being sure, and rules and model both read, is right for 91.5 %
  of the words, and for 95.7 % if the model gives its least certain letter 0.95 or more (90.8 and 95.7 % on
  the texts on which this was chosen). Such words now have the shares 0.91 and 0.95
  (`Marker.agreedShare`) and are no longer doubtful. Of the words, 57.6 instead of 41.7 % are then sure in
  Rashi on Leviticus (21,730 words) and 54.4 instead of 42.5 % in the two tractates, and as many of
  them right as before: 95.5 and 90.8 %. Where both contradict the texts, 86 % are right. These stay doubtful.
- Hebrew and the Aramaic of the Talmuds (`arc`) learn from each other. Of the Talmuds only that of
  Jerusalem is pointed (Guggenheimer, CC BY 4.0, 37 tractates). Words right with the rules, tested
  on texts that were not learnt from:

| Learnt from | Rashi | Jerusalem Talmud, Berakhot and Peah | Mishnah, six tractates |
|---|---|---|---|
| `wlc`, `mishnah`, limit of 90 % | 82.7 % | 68.5 % | 84.6 % |
| `wlc`, `mishnah` | 82.6 % | 68.5 % | 86.6 % |
| and Shabbat of the Jerusalem Talmud | 82.9 % | 75.6 % | 86.5 % |
| and all of its tractates but the two | 83.4 % | 81.9 % | 85.3 % |

- The tractates of the Jerusalem Talmud share many passages. In lines that have no three words in a
  row in common with the others (1,552 words), it is 70.6 → 76.6 %. The Babylonian Talmud has no pointed
  edition to measure with. The Bible gains, too: 72.2 → 73.2 % of five books, by the texts alone.
- The native library of CrispEmbed runs the model if it is there and new enough, some hundreds of
  words in a second in one thread. More threads wait busily for each other, and on a computer with
  other work they took up to fifty times as long. So several isolates each open the model and share the
  passages: 13,138 words took 28.3 s with one and 10.4 s with three, with the same result.
- `quotedIn` keeps what it worked out of an edition's words for the next passage. A third of the passages
  of Rashi on Leviticus and of two tractates took 5 instead of 59 seconds against `wlc` and `mishnah`,
  with the same quotations.
- Otherwise `DartMarker` does it, also in browsers: 80 to 190 words in a second for each isolate or
  worker. On 5,900 words of Hebrew and Arabic its marks were those of the native library, with
  models of 16 or 32 bits. With 8 bits, 5 words differed, since it rounds only the weights.

The marks of a whole text are stored with it in two layers (`marks_layer.dart`), made once, in
the background. The words themselves stay as printed: they are what is searched, copied and
compared.

- `marked` has each word with its marks, and nothing where that is how it stands in the text.
- `marks` says where they come from: `=<id> <ref>` for an edition that has the same words, the
  share of the reading in per cent and then the other readings for one that a program chose, with
  a `*` before it if that was a model, whose own other readings have the share 0, `?` for a word that was never seen.
- `!` in `marks` says that a reader chose the reading, with what was shown before among the others
  (`withReading`). `placesLikeChosen` finds where else the word was read so. `addMarks` keeps these words, and
  `teachChosen` learns from them. The app keeps them in `choices.json`, too, by place, letters and marks
  (`chosenReadings`), and puts them back into a text that was downloaded anew (`withChosenReadings`). The whole file is written anew, which takes 0.6 to
  1.8 seconds for a Bible, so the app does it in the background.
- If words were copied from an edition, the text gets its attribution, and its licence if that is
  the stricter one. What is only learnt from an edition does not change them.
- The app shows such words in the place of the bare ones, doubtful ones in grey: a line
  below would run through the points. A tap
  tells the origin and the other readings, and a tap on one of these chooses it. A switch goes back to the text as printed.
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
3.4 GB) are made beforehand with `folio_tools/tool/dictionaries.dart`. `CatalogueEntry.made` names them. So do four texts with large sources (`alsoMade`:
`wlc`, `lxx-swete`, `bsb`, `edh`). For them, `download` goes back to the sources if the pack
is not to be had, or with `fresh`.

### Points for the Hebrew of the Haskalah

The collections of Project Ben-Yehuda are not rabbinic. So we took the points away from 20 pointed works, 14 of `ben-yehuda-pointed`
(prose, fables, plays; about 1,000 words each) and 6 of `ben-yehuda-classics` (Milton, Shakespeare, Almanzi, Yavetz; up to 5,000 each),
and added them again after the Bible and the Mishnah. Words right with all points:

| Reads the words in doubt | 14 works, 15,289 words | 6 works, 29,047 words |
| --- | ---: | ---: |
| nothing | 68.3 % | 67.1 % |
| model for modern Hebrew (Nakdimon) | 65.9 % | 63.9 % |
| rabbinic Hebrew model | 77.6 % | 74.1 % |
| rules | 80.5 % | 78.4 % |
| rules, and the rabbinic model where it is sure | **80.6 %** | **78.4 %** |

The last one is what the app does if both are installed, so nothing changes. The model for modern Hebrew was the worst
for 15 of the 20 works, and for the others only better than no model. The rules and the rabbinic model have learnt from Project
Ben-Yehuda, too, so that they may know some of the 14 works.

To have a pointed work of the time to learn from hardly helps. On eight works, *Paradise Lost*, legends by Levner and *Wilhelm Tell*
together raise 68.3 to 71.3 % without a model, but only 81.2 to 81.4 % with the rules.

### Commentaries on the lines of the Talmud

The files of Sefaria do not say whether the second number of a comment is a line of the tractate or only counts the
comments on the page. But a comment begins with words of the Talmud. So we looked for the first three words of each comment
in the line with its number, and, as a check against chance, five lines further on:

| Commentary | In its line | Five lines further on |
| --- | ---: | ---: |
| Tosafot | 82.5 % | 3.6 % |
| Ran on Nedarim | 77.2 % | 1.9 % |
| Rashbam | 70.2 % | 2.3 % |
| Rashi | 69.9 % | 3.0 % |
| Mefaresh on Tamid | 69.5 % | 1.7 % |
| Ritva, Tosafot Rid, Rashba, Ramban | 10 to 12 % | 10 to 12 % |

The first five have line numbers; the missing words are mostly spelled differently or abbreviated. The last ones count
comments. Ran on the other tractates does, too.

For those, `TalmudLines` finds the lines (`talmud_lines.dart`). It takes the first words of a comment, up to a dash, a stop or
"etc.", without headings such as "Gemara", weighs rare words more, and gives each line of the page a share from 0 to 1. Of all ways
to put the comments on lines in their order, it takes the best one. A comment with less than 0.3 stands with the one before it.
We hid the line numbers of the commentaries that have them, and let the program find them again:

| Commentary | Comments | Found | The same line | At most one off |
| --- | ---: | ---: | ---: | ---: |
| Rashi | 115,560 | 94.6 % | 95.9 % | 99.2 % |
| Tosafot | 25,287 | 96.9 % | 94.8 % | 97.6 % |
| Rashbam | 7,100 | 94.2 % | 95.9 % | 99.4 % |
| Mefaresh on Tamid | 391 | 92.1 % | 94.6 % | 99.0 % |

The two rules for where the quoted words end were chosen on Berakhot and Pesachim, the rest was not looked at before. Of the
commentaries without lines, it finds:

| Commentary | Found | Commentary | Found |
| --- | ---: | --- | ---: |
| Maharsha on the legends | 95.4 % | Tosafot Rid | 85.2 % |
| Ramban | 88.3 % | Rabbeinu Chananel | 84.4 % |
| Rabbeinu Gershom | 86.8 % | Rosh on Nedarim, Nazir and Tamid | 82.0 % |
| Ritva | 86.3 % | Yad Ramah | 81.6 % |
| | | Ri Migash | 69.8 % |

On a page twenty pages further on, 2 to 4 % are "found". Nobody has checked the lines of these commentaries; they quote less
strictly than Rashi, so some more will be wrong. Meiri reaches only 36 % and is not offered.

Later commentaries (`talmud-acharonim`) also explain Rashi and the Tosafists, whose words do not stand in the Talmud. For them
`TalmudLines` gets these texts, too, whose lines are known. "רש"י", "רשב"ם", "תוס'" or "גמ'" at the beginning of a comment says which
text it is on, until another one does; a line then has the share of the best comment of that text on it. Where the text changes, a
comment may go back on the page, at a cost of 0.3. "בא"ד" (in the same comment) keeps the line.

Sefaria publishes places for two thirds of these comments (`links/` in its export), often found by programs as well. We only
compare with them. The rules were made on Shabbat, Bava Kamma, Gittin and Chullin. On the other tractates:

| Commentary | Places | At most one line off, by the Talmud only | With Rashi and Tosafot | The same line |
| --- | ---: | ---: | ---: | ---: |
| Rashash | 12,096 | 73.9 % | 91.9 % | 88.9 % |
| Maharsha, *Chidushei Halachot* | 7,455 | 79.3 % | 90.9 % | 87.4 % |
| *Chokhmat Shlomo* | 5,947 | 73.1 % | 92.9 % | 89.9 % |
| *Shita Mekubetzet* | 5,514 | 94.6 % | 94.4 % | 89.8 % |
| *Penei Yehoshua* | 4,446 | 94.1 % | 97.5 % | 95.7 % |
| Chatam Sofer | 2,702 | 95.1 % | 94.6 % | 91.6 % |
| *Gilyon HaShas* | 2,531 | 81.7 % | 91.5 % | 89.2 % |
| Maharam | 1,870 | 78.8 % | 93.2 % | 90.0 % |
| Maharam Schiff | 1,492 | 71.0 % | 92.7 % | 91.0 % |
| *Be'er Sheva* | 1,076 | 98.6 % | 98.5 % | 97.0 % |
| *Gevurat Ari* | 981 | 91.6 % | 91.8 % | 86.6 % |
| Akiva Eiger | 583 | 87.3 % | 93.3 % | 90.4 % |
| All | 46,693 | 81.9 % | 93.1 % | 90.0 % |
| Not offered: *Haflaah* | 1,068 | 81.0 % | 86.3 % | 81.2 % |
| Not offered: *Chiddushei HaRim* | 3,232 | 67.1 % | 65.2 % | 47.9 % |

The earlier commentaries gain nothing from this, so they are placed as before.

`explains` finds the tractate by the id of the commentary, not by the numbers: many lines have no comment, and
a comment can be ten times as long as its line, so `dividedAlike` would refuse 34 of the 77 texts of `talmud-commentaries`.

### Glosses on the Shulchan Arukh

Glosses such as those of Akiva Eiger have no marks in the text, and only a count of their own. But most begin with what they are on.
`Glosses` (`glosses.dart`) reads that, in this order:

| What they say | Glosses | The section |
| --- | ---: | --- |
| The chapter has one section | 612 | that |
| "Section 2" | 4,127 | that |
| "Magen Avraham, note 11" | 6,768 | where the Lemberg edition has the mark of note 11. If it lacks it, that of notes 10 and 12, if they are together |
| "There" and no more | 2,299 | that of the gloss before |
| Words of the Shulchan Arukh | 1,722 | the one with these words, by `TalmudLines`, in the order of the glosses, between those already placed. Not if two fit alike |

A section that is named after a note belongs to what the gloss quotes. "There, in the gloss of Isserles" can be another section, so it goes by its
words. These numbers are without the glosses on appendices.

To see how often the words are right, we hid from the program all that 4,127 glosses say about their section. It found one for 87 % of them, and
96 % of these were the same. That the glosses before and after are on one section did not tell enough: 6 of 36 were right, so that is not used.
Of the "there", 91 % agree with the words, where these were found. At most 4 % of the glosses of a work go back in their
chapter, partly because some explain all of *Magen Avraham* first and then the Taz.

Works with a section for less than four in five glosses are not placed: *Beit Meir*, *Dagul MeRevava*, *Eliyah Rabbah* and *Ezer MiKodesh*. The numbers
in *Tiferet Yisrael* are not those of the sections: its words agree in 13 %.

### Kessef Mishneh and Maggid Mishneh

Hebrew Wikisource has Joseph Karo's commentary by chapters, without the numbers of the halakhot. But a comment begins with the words of Maimonides
that it is on: "וכל שליח שאמר וכו'". `commentsByWords` finds these as `TalmudLines` does for the Talmud, in the order of the
halakhot, after it has taken off "and what our master wrote". A comment whose words are not found goes with the one before it, since most of
them carry it on.

Sefaria has another copy, with numbers, but only for non-commercial use, so we take nothing from it. For 15,044 comments we
compared the places with it on our own machine: 93 % are the same, and 98 % at most one halakhah off. Some of the latter are differences of the prints.
Of the comments with words that were found, 95 % were right; of those that only went with the one before, about two in three.

Hebrew Wikisource has 71 chapters of *Maggid Mishneh* with comments, and most of them have the numbers. We hid the numbers of 17 chapters whose comments quote
the code as those without numbers do: 94 % of 434 comments came to the right place. Eleven other chapters do not quote, so
a test there says nothing. The page of *Leavened and Unleavened Bread* 6 has the comments on chapter 5; the tool puts it there.

### Finished files

Finished packs, our copies of greCy and the directions for the search by meaning are in the
dataset `cstr/crispfolio-sources` on Hugging Face, in `packs/`, `models/` and `meaning/`. All
editions of the app download them from there. They were on the site of the web app until it had
860 MB of the 1 GB that GitHub Pages allows, all of which each deployment uploaded again. The site
now has only the app and the copies in `sources/` for servers that refuse web pages
(`tool/mirror.dart`), some 90 MB.

`CatalogueEntry.ourFiles` names a commit of the dataset, so what an older app downloads never
changes. To publish something: `tool/publish_assets.py FOLDER --upload`, then put the commit that it
prints there.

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
- In the base format of the Deutsches Textarchiv the number of a division says how deep it is, not
  which it is. `importPaged` cites by pages, as readers of Fichte or Hegel do: `91.2` is the second
  paragraph that begins on page 91. Some volumes end each paragraph with its page. They are the ones
  that mark the hyphens of divided words, and there a paragraph goes on if it lacks a stop.
- A single book of the Bible has its code in the places (`MAT.5.3`), so it stands beside whole
  Bibles. The generator of a collection gives the code.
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

### Places of prints and manuscripts

`places.dart` knows the places that stand beside a text: the columns of Migne with their letters
(milestones of the unit `PL` or `PG`, `199.823B`) and leaves with sides and columns (`leaf`, `12rb`, with the volume
before it if there are several, and the siglum of the book as `witness`).

- `Pack.marked` lets a place go on to the next one of the same book that does not lie within it. So
  `12r` has the text of `12ra` and `12rb`. A has no mark of its own: it begins with the column. A letter that
  is missing leads to the part before it.
- `leavesAmong` takes pages and milestones of other sources that name a side for leaves.
- In scans of Migne (`scanned_columns.dart`) about 45 % of the letters between the columns are read. The others follow
  from their distance, which is the same all through a volume. Each letter that was surely read was left out in
  turn and foretold from the others: 83 to 98 % of them are right within one line, 96 to 100 % within
  six, by volume. Double pages without any letter that was read (3 to 20 %) have the numbers of the
  columns only.
- Volume 122 (Eriugena) against the letters that three texts of Wikisource have: 2,720 of 2,752 marks could be compared, and
  within eight words, about one line, stand 99 % of A, B and 98 % of C, 96 % of D.
- The Patrologia Graeca has the letters between Greek and Latin. The numbers of a column that is left out are of the
  unit `PG beside`: they lead to the translation, but nothing is cited by them.
- `markLeaves` finds the pages of a scan by their first words in a text that was made without pages.
- `calfaColumns` (`matched_pages.dart`) finds Migne's columns for the volumes that Calfa and GREgORI analysed, which are
  cited by page and line of their own scan. In our scan of the volume the Greek is illegible, but each word is as long
  as the printed one. Five lengths in a row are rare enough to tell which page is which (`matchPages`), also where one of
  the scans lacks pages or has some twice. Then the two pages are laid beside each other word by word, by the
  lengths alone, which tells before which of their lines a column or a letter begins.
  Ten of the volumes have works in `patrologia-graeca-works`, read independently and with columns: of 4,809 beginnings of
  columns that could be compared, 91 % are within two words of the place there, 95 % within eight, about one line, and
  96 % within sixteen.
- `FacingColumns` (`facing_columns.dart`) sets the Latin of Migne beside his Greek, without preparation, if one text has
  the columns of one language and the other those of the other. He printed both on a page, line by line at the same
  height: `124.501B` faces `124.502B`. In Chrysostom's volumes 47 to 64 whole pages face each other and have the same numbers, `53.103` and `53.103`; the numbers
  around tell which it is. Within a letter, a word is as far from its beginning as its translation is, in
  proportion. Before that, `_Linker.follow` corrects the columns: for each 40 words it
  counts the translations, by `WordPairs`, of words that are not frequent, at each place up to 900 words away, and takes the way with the most of them, where a change of place has its price.
  Words that look alike in both languages, such as names, or `ἀπόστολος` and `apostolus`, and stand once in
  each say it more exactly. Measured in six volumes with one half of those words, while the other half served as fixed points:
  half of them are within 4 to 8 words of the place, three of four within 9 to 22. By the height alone it was 5 to 12, and 10 to 26. What
  is farther off than 150 words was not counted, as it may be another word. Of 40 lines picked at random from ten volumes and read, by the
  height alone, 31 have their translation there or within a line. The others are farther off, mostly near
  footnotes, or the scans are too bad to tell.

  If the two are Greek and Latin, single words are linked as well (`WordPairs`, `greek_latin.g.dart`): 19,000 Greek words without their endings, with the
  Latin ones that render them, and how often. The program `word_pairs.dart` in `folio_tools/tool` learns them from the columns of 144
  volumes themselves, by the first model of IBM in both directions; a word is known by what stays of it without its ending (`pairStem`). When a page is shown, each
  word is explained by those near its place, two that explain each other best are linked, and the links correct the places. That takes
  a few milliseconds for a letter of a column, so nothing is prepared or stored. A reader cannot correct these links, as they are in no file.

  Measured in three volumes with words learned from fifteen others, with one half of the words that look alike held back: 31 to 35 % of the
  Greek words are linked in good scans, and of the held-out ones among them 93 to 95 % rightly, from the Latin 96 to 98 %. Half of all are now
  within 2 words of the place instead of 6 or 7, three of four within 6 or 7 instead of 17 to 20. In volume 134, a bad scan, 15 % are linked, and the
  places are hardly better. What did not help: to let the last letter of a column, which has the footnotes, go by height
  instead of length (8, 18 and 34 words for the half, three quarters and nine tenths either way), and to let fewer or more neighbours decide a place.
  Until then a word was known by its first six letters. Without endings instead, 35 % of the Greek words are linked where it was 31 %, and 16 % in
  volume 134 where it was 13 %. Of the held-out ones among them 92 to 94 % are right instead of 95 or 96 %, but more in number. Learned from eight volumes, measured in three others.
  With words from forty-five volumes instead of twenty-four, one Greek word in a hundred more is linked, just as reliably.

  Since the columns of 313 works are right and 144 volumes can be counted, the list is a new one. Pairs belong to it that stand together ten times at least, and in a twentieth of all cases
  of one of the two words. It was a fifth: that left out many a good rendering of words with several. Measured with the steps below, by the New Testament (links found, links right) and by the
  words linked in Theodoret on Romans, his church history, Agathias and Cosmas, which were not counted, and in Chrysostom's tenth homily on Romans, which was:

  | List | Found | Right | Theodoret | History | Agathias | Chrysostom | Cosmas |
  |---|---|---|---|---|---|---|---|
  | 45 volumes, a fifth | 78.5 % | 95.6 % | 59 % | 31 % | 26 % | 51 % | 42 % |
  | 144 volumes, a fifth | 80.2 % | 95.7 % | 62 % | 32 % | 28 % | 55 % | 45 % |
  | 144 volumes, a tenth | 83.7 % | 95.7 % | 67 % | 36 % | 32 % | 61 % | 49 % |
  | 144 volumes, a twentieth | 85.5 % | 95.7 % | 70 % | 38 % | 34 % | 63 % | 51 % |
  | 144 volumes, a fiftieth | 86.4 % | 95.8 % | 71 % | 33 % | 35 % | 64 % | 52 % |

  With the Latin 5,000 words off, so that nothing is right, 10 to 20 % are linked, mostly small words, by the first list 8 to 15 %: a part of what a looser list links by chance, but most
  of the gain is real. Of names, whose likeness was hidden, 97 to 100 % are linked rightly by each list. The second round of the learning finds no pairs that the first has not
  found, so the first needs all volumes, too: with 14 in the first, the list was shorter than the old one.
  Volumes 36, 82, 88, 104, 108, 149 and 156 are not counted, to measure by.
  In the code the list is written with numbers for the Latin words (`WordPairs.compact`): 474 KB instead of 901, of which a browser loads 275, and only for a text with its Latin beside it.

  Small words such as καί have another one near always, so these two rounds leave most of them out. Two more steps link them: `_between` takes, for a word that is left, the
  partner that stands where the two linked words before and after it say; `_opposite` links a word that stands alone between two linked ones, articles aside, with the single
  word between their partners, whatever the two are. Such a link is a doubtful one (`sure` .1): the app marks it, and `Renderings` does not count it.

  Measured by the Greek New Testament and the Vulgate, linked by hand in the PROIEL treebank (CC BY-NC-SA, so not in this repository), where 68 % of the Greek words have a partner:
  with the list of 45 volumes, the links found went from 64 % to 71 % by `_between` and to 78.5 % by `_opposite`, and 96 % of the links are right before and after. The words left over may not be more than
  one: with two or three in a row fewer are right. Migne's Latin is freer. In five works, with the likeness of names hidden from the
  program, 98 to 100 % of the links by known words and 68 of 85 by place alone are right. All words can never be linked: every seventh word is an article, which Latin does not have.

  `Renderings` counts from the links how a word is rendered throughout a text, for any two texts with linked words. It takes the forms of a word
  together, by lemmas or without endings, leaves out small words such as articles, and looks at 400 places of a frequent word in the app.

  The passages of the single works in `patrologia-graeca-works` have the numbers of the columns, without letters. So a
  column as a whole faces the other.
- `worksInGraeca` (`graeca_contents.dart`) tells which works the volumes of the Patrologia Graeca hold and where they begin, for the
  corpus to put the Latin under each. For the volumes without single Greek works it is a table made by reading their headings; each
  beginning was compared with the text at that column. For the others the editions of the single works tell it.

#### Who translated a text

The corpus has authors, works, languages, translators and texts, in this order (`LanguageGroup`, `TranslatorGroup`).
`translatorOf` (`translators.dart`) reads the name from what a catalogue says of the edition: `Vol. III. Perrin, Bernadotte,
translator. Cambridge …`, `On Benefits; tr. Aubrey Stewart (1844–1918)`, `translated by: anonymous, probably Michael Scot`. Tables
have other spellings of a name, so that all that somebody translated stands together, and what no line says, such as who
made a Bible. `Anonymous` is a translator nobody knows, ` (attributed)` follows an uncertain name, and nothing at all means that the
source does not say. Then the app says “No translator named”: it does not guess. In the Loeb Classical Library and its like, who
edits the text also translates it, so there the editor counts for the translation.

The names of Migne's translators come from the heading of the work or the title page of the volume. They are given in
their own languages, `Pierre Poussines` for `Petrus Possinus`, where these are known.

`dart run packages/folio_tools/tool/translations.dart <file>` writes all of it as JSON lines, one for each translation and work, for
the dataset (`catalog/translations.jsonl`).

#### Greek that the Archive could not read

Most volumes of the Patrologia Graeca were read with Latin letters only. The word file of the scan still tells where
the Greek lines stand (`illegibleLines`, written by `folio_tools/tool/greek_lines.dart`). `tool/read_greek.py` cuts them out
of the pictures of the pages, reads them and puts the words in the place of the illegible ones. `importColumns`
then reads the file with `legible: 'grc'` like any other, with columns and letters.
[GREEK_OCR.md](GREEK_OCR.md) tells how to run it on Kaggle, Colab or a Mac.

- The model is the *CLLG Polytonic Greek Model* (Karamolegkou, Angleraud, Sagot, Laurent, Smith, Gabay, Clérice; CC BY 4.0,
  [Zenodo 23999544](https://doi.org/10.5281/zenodo.23999544)). It is no part of the app; what is made with it has to name it.
- On lines of Migne that people have checked ([Zenodo 20008699](https://doi.org/10.5281/zenodo.20008699)) 2 to 3 % of the letters
  are wrong and 13 to 15 % of the words, with every accent counted.
- Rows of the page are found again from the pieces, since the Archive's program cut many lines in two or missed them.
- One line at a time and as many at once as there are processors is twice as fast as several lines together: about
  50 ms for a line on four processors. Narrower pictures are not worth it: at 85 % of the width 3.6 instead of 2.8 % of
  the letters are wrong, at 70 % it is 6 %.

### Citations

`findCitations` finds references in running text: verses of the Bible, the two Summae, and works
of a few authors who are named with them. Aristotle and Plato can be cited by the pages of Bekker
and Stephanus, and everything in Migne by volume and column (`PG 3, 585 B`, `PL XXXII, 661`). It
rather misses one than invents one.

- `canBeCited` knows from author and title alone whether citations can lead to a text. For most
  texts they cannot, and nothing is read to find out.
- What part of Migne a text is, its edition says: `PG 3, 585–998`. Its passages are named by column
  (`patrologia-graeca-works`), or the columns are marks with the volume (`migne-latin`, and the
  scans `Migne, Patrologia Graeca 160`).
- A commentary names its subject in the title, so if the author of a text is known, only the
  author decides whose work it is.
- Verses are counted differently: Ps 50 of a Latin author is Ps 51 in an English Bible. A text
  that does not say how it counts is taken to follow the Bible of its language.
- Editions of one part of the Summa (`Prima Secundae`) have `90.4` for `I-II, q. 90, a. 4`.
- The app works through a library in slices of a few milliseconds (`Slices`), opens one text
  after the other, and keeps only what it found.

#### Places in dictionaries

The dictionaries of Perseus give most citations an address, `tlg0012.tlg001:1:1`. The layer `places`
of a line keeps where the citation stands, the work, and the place: `9+7=tlg0012.tlg001:1.1`. A work is
not named again if it is the same. How a dictionary counts is settled when the pack is made, what a text
has is settled when a reader taps:

| Cited | Kept | Found as |
|---|---|---|
| `Il. 24.80, 83` | `24.80`, `24.83` | the second number has its book from the first |
| `Cic. Tusc. 4, 14, 33` | `4.(14).33` | `4.33`, as sections are counted on from chapter to chapter |
| `Cic. Phil. 2, 41` | `2.(41).104` | the first section that any citation gives for this chapter |
| `Plin. 10, 48, 68, § 133` | `10.§133` | the mark for this section, or the last before it |
| `Plaut. Aul. 2, 2, 43` | `2.2.#43` | the 43rd verse of the scene; parts of one verse are one |
| `Arist. Metaph. 1022b32` | `5.1022b.32` | `1022b` |
| `A. Ag. 107` | `107` | `1.107`, if no other song has this line |
| `LXX Ps. 39(40).2` | `39.2` | `PSA.39.2` in a whole Septuagint |

If nothing fits, the app says so and does not show a place nearby. To see whether the places are right, we
looked for the first letters of the headword there, on up to 500 random citations for each of 24 works. They
stand in 70 to 93 % of the places in most works, against 1 to 18 % of places drawn at random; what is missing is
mostly other stems (ὁράω, εἶδον). For Aristotle the collection `aristotle` is offered first: it has Bekker's
lines, and 96 to 100 % of the places of nearly every work are found there. Other editions without his pages have none.

The other way round, `dictionaryCitations` lists for each passage of a text the articles that cite it, and
`beforeCitation` what they say there. The app shows this below a passage, `folio attested <text> <ref>` on the
command line. Liddell-Scott-Jones cites 11,500 of the 15,687 lines of the Iliad and every column of the History
of Animals, Lewis and Short 5,615 of the 9,897 lines of the Aeneid. All places of a text are looked for at once,
in 0.2 to 0.4 seconds on a computer, and kept while the app runs. Places that cover more than eight passages are
left out: a citation of a whole book says nothing about its lines.

### Witnesses

`collateWitnesses` compares two witnesses chapter by chapter if both have the same chapters
(`collationParts`), and book by book for Bibles that count verses differently. Texts that are not
cited alike are compared as a whole; `sharesText` tells first whether they are the same work,
since comparing two different works takes very long and tells nothing. The app only offers texts
in the same language.

### Collations

`readCollation` reads the words of several witnesses side by side, and `importCollation` makes one text with readings of them.

- **Which way round.** The Java version of CollateX writes a column for each witness, the Python version a row, and people do both. The names do not tell. So we look
  whether the cells beside or below each other have the same words. A text and its translations have none in common, and stay a table for `readTable`.
- **Signs in cells.** Editors write `om.` or `–` for words that are left out, `lac.` for a lost page and `=` for the words of the first witness. An empty cell means
  words left out. But if a witness has nothing in a whole passage, and nobody wrote `om.`, the passage is lost in it.
- **Whole verses** in a cell are divided at the words that the witnesses share. We do so if half of the cells that differ have five words or more. The places of finer
  tables stay as their editors made them.
- **Stops** are those of the leading witness. If only these differ, it is counted and not taken over, as in the comparison of two texts.
- **Checks.** We read in again 420 files that CollateX made of random texts, in five formats and both ways round, and 180 tables with whole verses, as CSV,
  Excel and LibreOffice files. Every witness had its own words again, with each of two leading witnesses. So had the 140 witnesses of 3 John in one table with a verse in each cell. In the TEI
  format CollateX does not name a witness that never has words of its own, so there it is missing, and the import says so.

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
- Arabic can be shown in two more fonts, both by ieasybooks. Tashkeel Kitab adds vowel signs by
  its own rules to what is shown, not to the text, so searching, copying and export do not have
  them; "Points and accents" does that. Poetry Kitab names the metre of a verse and underlines
  where it breaks. It is used only for passages that have their vowel signs, since it would call
  any other a broken verse. The two fonts are assets, not declared as fonts, because browsers
  would load all 11 MB at every start.
- In fields to search Arabic texts, Arabic can be typed in Latin letters (`mar7aba`), always if
  there is no other language, else if the reader turns it on. `parts/typed.dart` takes the
  likeliest spelling at a space and offers the others. Words in capitals and what stands behind a
  slash stay, as they may be operators. The reader itself is kept in crisp-diacritics and copied.
- `tool/icon.py` draws the icon in all sizes.

The code has all words of the app in English, inside `tr('…')`, and `words/german.dart` has
them in German. What the packages say (errors, names of formats and models, grammar) stays
English there, for the command line and for other programs; `trMessage` and `trGrammar` look it
up in `words/german_messages.dart` when the app shows it. A test fails if a text has no German,
or if a translation belongs to a text that no longer exists.

### Catalogue selection snapshot baseline (2027-01-01)

`dart --old_gen_heap_size=256 tool/benchmark_catalogue_selection.dart`
uses 34,303 collection offers in 126 checked-in generated modules, not the
release-only index. Run again with `--eager` for the control. The old-generation
heap limit is 256 MiB, **not** a total process memory limit.

| VM measurement | Lazy metadata | Eager metadata |
|---|---:|---:|
| Load fallback modules and offer descriptors | 332 ms | 676 ms |
| Cold full snapshot | 26.7 ms | 18.4 ms |
| Warm p95 (all six selections) | 21.2 ms | 14.7 ms |
| Create full saved scope with metadata revision pins | 447 ms | 66 ms |
| Setup RSS (includes VM/JIT/source) | 766 MiB | 773 MiB |
| Peak process RSS | 796 MiB | 793 MiB |

The snapshot deduplicated doubled work membership without changing the
34,303 edition count. Arabic 2,237; Hebrew 4,137; Greek 8,474; Latin 7,355.
Lazy loading moves revision/metadata construction to the explicit action rather
than every filter interaction; it is not proof of reduced total device memory.
Both VM modes were under the 50 ms warm search target for this selection-only
microbenchmark, which excludes rendering, full corpus grouping and live dataset
download. Actual low-memory phones/browser tabs remain to be tested.

Reproduce on a 2–3 GB Android phone and low-memory iPhone/tablet: cold launch
with pinned current index, record compressed asset/revision, first author and
keyword query, repeated language/date/facet changes, scroll grouped and flat
views (including broad results), then export TSV/JSONL/XLSX and save a scope.
Record p50/p95 input-to-render, platform process memory and any OS eviction/
reload; verify counts and IDs after reopening the files/scope. Repeat offline
with a missing source index (scope save disabled, partial export labelled).
Do not claim device performance until these checks run.

For a more native-like **host-only** measurement, compile the same offline
benchmark using `dart compile exe tool/benchmark_catalogue_selection.dart -o
/tmp/catalogue_selection_benchmark` and run the executable with no argument
and with `--eager`. The AOT process had no explicit heap/OS memory cap:

| AOT host measurement | Lazy metadata | Eager metadata |
|---|---:|---:|
| Setup | 198 ms | 521 ms |
| Cold full snapshot | 13.4 ms | 19.6 ms |
| Warm p95 (all six selections) | 19.1 ms | 22.8 ms |
| Save full scope | 336 ms | 50 ms |
| Setup RSS | 115 MiB | 130 MiB |
| Peak RSS | 136 MiB | 147 MiB |

This isolates the metadata-selection path; the AOT host is neither the Flutter
app nor a low-memory mobile device. The device checklist above remains open.
