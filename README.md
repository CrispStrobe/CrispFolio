# CrispFolio

A toolkit for classical texts: read, search, compare, analyse and translate them.
Greek, Latin, Hebrew, Arabic, Persian, German and others; the Bible, the Qur'an, the
classics, and whatever you import.

**[Open the web app](https://crispstrobe.github.io/CrispFolio/)**, or use the app on your
own device, the command line, or an assistant through MCP. All of them do the same work with
the same code, in pure Dart. Texts stay on your device. [GNU AGPLv3 with an app marketplace exception](LICENSE).

The library includes [140 Arabic reading texts](docs/hq-arabic-etexts.md) and
[14 Hebrew and Aramaic editions](docs/hq-hebrew-etexts.md). Search for إخوان الصفا
to find all four volumes or Narboni to read his commentary on Maimonides.
The [source snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/76acb123673ed714576ae4ca84b9eb70591af9f9)
and the [classical supplement](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/660d2884fd8702ae64c0862a62ff211a5e475a20)
provide edition-specific pins. The [dense supplement](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/8346d7ae9212e6d7517a0836b02aa7cea7e69278) adds nine independently byte-verified CC BY 4.0 e-texts (131,964 Arabic words), including six modern Arabic translations with named translators/reviewers and 91–98% marked words. These are not classical prose gold. The [Graeco-Arabic Studies collection](docs/DCGAS-ARABIC.md) adds 15 original scholarly TEI editions (255,645 reader-counted Arabic words) at a separately verified HF revision, optional Tier B downloads only. The [scholarly TEI collection](docs/SCHOLARLY-TEI.md) adds twelve HumaReC trilingual manuscript witnesses (CC BY 4.0) and two paired CERES dialectical-logic editions (CC BY-SA 4.0), all independently byte-verified at HF revision `28c0237b6077a7f6321ed44fddd5b1fbfd0e802a`. Reader rows retain supplied passage references and source rights. The earlier snapshot also preserves Galen’s original scholarly TEI and contains twelve vocalized Arabic CSV editions, including the three [Thaqalayn texts](docs/ARABIC_THAQALAYN.md).

The collections include 37 pointed Hebrew editions from Sefaria and 35 historical
Arabic and Judaica OCR witnesses. Seven PDF facsimiles appear under “Medieval
manuscripts and early prints.” The published snapshot also contains 68 Arabic
source variants, including scripture and speech transcriptions. Edition rights,
provenance and formats are recorded in the [historical sources guide](docs/historical-arabic-hebrew-sources.md)
and the [verified dataset snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/d11db1a9ffda71abe68f26daa5afb88e03022364).

| | |
|---|---|
| **Read** | Author → Work → Language/Edition hierarchy; simultaneous multi-column parallel reading (e.g. `Lutherbibel \| Vulgata \| SBLGNT` or Plato Burnet + Loeb + Jowett) with deep links (`/read/a,b,c/REF`), line-by-line or word-by-word interlinear, sentence trees, folio scans, bookmarks and notes, plus `Crisp Diacritics` OpenType shaping fonts (`Tashkeel Kitab`, `Poetry Kitab`, `Niqqud Noto`, `Polytonic Gentium`) with stylistic sets |
| **Search** | Spellings, dictionary forms, grammar, Strong’s numbers, distances, OCR errors, recurrent phrases (`PhraseStatistics`/`PhraseCorpus`), corpus lexicon, semantic search |
| **Compare** | Multi-edition comparison, two-witness collation, inline citation resolver, quotations, unmarked parallels, word frequencies by form, parsing and book (`folio study`) |
| **Analyse** | Morphology & syntax: `odyCy` (MIT, Greek), `LatinCy sm/md/lg` (MIT, Latin), `DictaBERT-tiny-joint` & `DictaBERT-joint` (CC BY 4.0, Hebrew), built-in offline Arabic clitic/root analyser, `spaCy` (MIT, German/English), plus `greCy` (`CC-BY-NC-SA-4.0`) in the full open edition |
| **Import** | TEI, TUSTEP, OpenITI, Word, EPUB, HTML, Markdown, tables, TMX, ALTO/PAGE XML, plain text, dictionaries (StarDict, TEI Lex-0), SWORD modules; deterministic diplomatic → edition expansion |
| **Translate** | Selectable backends: on-device `WMT21 dense-24-wide` (MIT), `M2M-100 418M` (MIT), `MADLAD-400-3B-MT` (Apache-2.0), `OPUS-MT`, Ollama, or API services with your own key; selectable word aligners + per-language benchmark (`tool/benchmark_aligners.dart`) |
| **Export** | Word, HTML, Markdown, CSV, JSON lines, TMX, TEI with the critical apparatus (dictionaries as Lex-0), plain text, with translations or diplomatic/edition layers |

## Start

```sh
dart pub get
dart compile exe packages/folio_tools/bin/folio.dart -o folio

./folio get                        # what can be downloaded, with licences
./folio get sblgnt lsj wlc bdb     # texts and dictionaries
./folio works galen usu            # one of 14,000 works in the collections
./folio corpus plato republic      # every edition and translation of a work
./folio get tlg0059.tlg027.perseus-grc2
./folio read sblgnt Joh 1,1-5
./folio help                       # all commands
./folio help search                # one of them
```

`folio get` fetches single texts, dictionaries and models. `folio works` looks through the
collections: Perseus, First1KGreek, GLAUx, Diorisis, the Latin and Greek church fathers (Ambrose,
Jerome, Augustine, Leo, Boethius, Gregory the Great, Isidore, Bede, Eriugena, Alcuin, Hincmar and others by book, chapter and
paragraph, councils, the Mozarabic liturgy, 1,985 Greek works by the columns of Migne), the fragments of the Greek historians, papyri, inscriptions, LacusCurtius, The Latin
Library, Syriac, Coptic, the Mishnah and both Talmuds. In the app: "Find a work in the
collections".

For most Greek works, GLAUx knows the dictionary form, form and syntax of each word. They can
be taken over into the text of Perseus, which has the better print:

```sh
./folio get glaux.0059-027
./folio analyse tlg0059.tlg027.perseus-grc2 --from=glaux.0059-027
./folio syntax tlg0059.tlg027.perseus-grc2 530        # sentences as trees
```

For the Bible there is more than texts: the apparatus of the SBL Greek New Testament, the
Hebrew Old Testament Text Project (`hottp`), parallel passages, study notes in four languages,
and dictionaries of meanings, people, places, animals, plants and things. `folio aids sblgnt`
lists what fits a text.

The app speaks English, French and German, as the device does or as chosen in the settings. It needs
Flutter 3.50 or later: `cd app && flutter run`. On Linux the package `libsecret-1-dev` must be
installed, since keys for services are kept in the keyring.

## Reading plans and comparative topics

Open the reader menu to create a private reading plan in the installed
edition's source order or browse comparative reading topics. Mark each day
complete yourself. Repeat readings count separately. The section progress
indicator estimates time remaining from the current passage. Edition information now includes usage screening for commercial,
offline, redistribution and AI uses, and flags conditional or unresolved permissions.

```sh
./folio usage sblgnt
./folio plan sblgnt --days=30
./folio themes creation
```

See the [guide to reading plans and topics](docs/SCRIPTURE_PARITY.md).

## From a passage to its evidence

Open **Texts → Browse → Religious scriptures and sources**. Expand a source
type or filter by language and title. **Downloaded only** limits the list
to works on this device. The home shelf keeps the last five texts at hand.
Dictionaries and notes are grouped by language or reference system.
Under **Hadith**, choose **Vocalized** or **Unvocalized** editions. Filter
by author, title or spelling type, for example `vocalized Bukhari`.
Store builds offer only editions with compatible licences.

In a Bible or Quran, select **Study current passage**. On a wide screen the
pane follows the reading position. **Pin passage** holds it in place.
On a phone, the sheet stays with the passage where you opened it.
The reader remembers the last study task for each edition.

- **Words** opens the analysis in the current edition. Select a word for
  its lexical entry and use **Back to passage** to resume study. Within a
  range, the arrows move one verse at a time and preserve your place.
  **Inspect words in another edition** opens an available analysis at the
  corresponding reference. **Bible dictionaries** opens the catalogue.
  Choose an installed dictionary to look up a headword in that work or
  switch to **All dictionaries** to compare entries.
- **Compare** shows matching passages in other editions. **Inspect words**
  uses the parallel edition’s own verse numbers. **Side by side** opens a
  parallel reader. **Find editions** lets you add a translation and return.
- **Notes** separates personal notes, installed commentaries and material
  included with an edition. The star on a source gives it priority within its
  group. **Browse chapter notes** also opens from reading aids before you
  choose a verse. Filter by reference or text. With several sources, select
  one to follow it across chapters. Bible references use each source’s own
  numbering by default. When numbering differs, you can switch to the
  reader’s verse numbers for the filter. Links retain the source numbers.
- **Readings** appears where the edition has textual evidence. Some Greek
  manuscript readings require an explicit online request.

- **Related passages** searches the selected verse or range. Choose
  **Find similar passages** to compare shared words or **Search by meaning**
  to search prepared texts. The latter excludes every selected verse from
  results in the same edition.

Lemmas, glosses, Strong’s numbers and parsing depend on the edition.
A passage correspondence does not by itself establish a word alignment.

Choose **Build word search** on a word. Select the properties to match,
such as lemma, Strong’s number, root or parsing. Keep **Match on one token**
on to require all conditions together. Turn it off to allow different words
in the same passage. Limit results to the current book or sura if needed.
Open a result to see it in context.

**Word study → Full concordance** lists every matching token in this edition.
Choose a book or sura from the occurrence counts, or use the chips to
restrict results to the selected word’s section, written form or parsing.
Arabic root and lemma searches use supplied data where available. Possible
root matches are estimates. Those results remain separate from lexical
entries. Exact morphology ranks first, then exact spelling within each group. Turn ranking off for text order. The JSON export
preserves the query, filters, source, zero-based token indices, one-based
positions in each passage and up to five context tokens on each side.

```sh
./folio study sblgnt G3056 --section=JHN --samples=25 --offset=0
```

Use a bracketed token index from the output as `--anchor` for ranking.
`--form` and `--morph` are exact filters. The same parameters work with MCP
`word_study`. The breakdown covers the whole edition. Filters affect the
examples and the JSON field `matching`.

**Export passage study (Markdown)** collects matching editions, commentary,
readings and source credits. For a single Bible verse it includes available
cross-reference previews. Private bookmarks and personal notes stay out of
this export. Export from **Words** to include a table of the edition’s
analysis for the selected passage or range. Column names match search layers.

### Local Quran morphology

Choose **Import Quran morphology** from the Quran section of Texts or from
a word in a translation or plain Arabic edition. Select the original
[Quranic Arabic Corpus morphology 0.4 file](https://corpus.quran.com/download/)
with both source notices. The reader indexes the file on this device for
private study. The file and the index are excluded from the catalogue.

From a word, **Study this ayah** opens the indexed edition alongside the
one you were reading. Only the ayah reference carries over. Choose a word
in the annotated text to see its prefixes, stems, suffixes and original
analysis. An address such as `112:1:1:1` identifies sura, ayah, written word
and segment, all counted from one. The concordance preserves these addresses.
Search `root:قول&morph:Mood=Imp` to find imperatives with the supplied root.

Where an edition lacks supplied roots, check suggestions against a lexical
source. The [root benchmark](docs/READING_BENCHMARKS.md#quran-root-estimates)
shows how frequently weak letters and attached particles cause errors.

### Local Quran commentary

Choose **Notes → Find commentaries → Import tafsir** or open a UTF-8 file
named `*.tafsir.json` in Texts. Give the work a title, language and credit.
A file holds one commentary. Each entry covers one ayah or an inclusive
range in the same sura. For example, your own notes might look like this.

```json
[
  {"ref":"2:1-3","text":"Compare the opening of this sura with 3:1–3."},
  {"ref":"2:2","text":"Check the translation of the demonstrative."}
]
```

Entries can overlap. An identical range twice, a blank entry or an invalid
ayah number stops the import and identifies the row. The reader shows each
matching entry once and retains its full reference. This file stays on the
device. Its excerpts can appear in passage exports.

### Biblical dictionaries and topics

English Bibles offer six optional historical reference works in **Reading aids**.
The CLI and MCP dictionary lookup use the same headword index.

```sh
./folio get bible-easton bible-smith bible-hitchcock bible-hastings bible-schaff bible-nave
./folio define Aaron --dictionary=bible-smith
./folio define Aaron --dictionary=bible-nave
```

The [coverage audit](docs/BIBLICAL_COVERAGE.md) lists the pinned sources
and entry counts. All six downloads carry CC BY 4.0 attribution. Entries
preserve the authors’ wording, including historical interpretations of names.
Smith’s 73 empty records are counted and skipped. The shared verse lists
for Easton and Smith cannot reliably identify which author cited a passage.
The reader keeps citations found in the individual definitions.

### Biblical dictionaries and topics

English Bibles offer six optional historical reference works in **Reading aids**.
The CLI and MCP dictionary lookup use the same headword index.

```sh
./folio get bible-easton bible-smith bible-hitchcock bible-hastings bible-schaff bible-nave
./folio define Aaron --dictionary=bible-smith
./folio define Aaron --dictionary=bible-nave
```

The [coverage audit](docs/BIBLICAL_COVERAGE.md) lists the pinned sources
and entry counts. All six downloads carry CC BY 4.0 attribution. Entries
preserve the authors’ wording, including historical interpretations of names.
Smith’s 73 empty records are counted and skipped. The shared verse lists
for Easton and Smith cannot reliably identify which author cited a passage.
The reader keeps citations found in the individual definitions.

### Church history, councils and canon law

[Church sources](docs/CHURCH_SOURCES.md) lists the optional Greek, Latin,
English, German and French editions. Start with `./folio get church.friedberg-ii`
and `./folio read church.friedberg-ii X.3.5.12` to look up a decretal.

### Cross-edition concordance

The CLI command `kwic` (MCP `corpus_concordance`) compares
installed texts without downloading anything. For example:

```sh
./folio kwic all θεος --language=grc --limit=3
./folio kwic tagnt G3056 --mode=strong --section=JHN
```

Choose `all` or comma-separated IDs. The default folds spelling as in word
study. Use `--mode=exact` for literal spelling, `--mode=lemma` for an indexed
lemma, or `--mode=strong` with an H or G number. Add `--morph` for an exact tag.
The rate per 10,000 uses tokens with the requested layers in the selected
section, before filtering by tag. Missing layers are listed as skipped.
Each edition counts independently, even for parallel passages. Examples
stay within the passage and exclude apparatus alternatives. Offset and
limit apply per edition and leave counts intact. Use `--limit=0` for counts alone.

### Historical editions and textual criticism

In Reading aids, choose **Commentaries and apparatus**. For a comparison at
John 1,18 with the Greek evidence and two period commentaries, try

```sh
./folio get tagnt tagnt-notes tr byz tischendorf tcgnt geneva1599 geneva-notes gill-mat
./folio compare JHN.1.18
./folio notes JHN.1.18 --sources=gill-mat,geneva-notes
./folio variants tagnt-notes --within=JHN.1.18 --witness=TR --strong=G5207
./folio variants tagnt-notes --within=MAT.13.4 --witness=Treg --morph=V-2AAI-3P
./folio variants tagnt-notes --kind=spelling --limit=25 --offset=0
./folio study tagnt G3056 --section=JHN
```

An edition with an apparatus has the texts of its witnesses, too. List them, and read a passage as one of
them has it. Words about which the edition says nothing for this witness are marked:

```sh
./folio get sblgnt
./folio states sblgnt
./folio states sblgnt --state=RP --ref=ROM.5.6
./folio states sblgnt --ref=ROM.5.6
./folio manuscripts MRK.2.5 --whole=yes
```

The last two show every text of a verse and who has it, the latter with the manuscripts of the apparatus in Münster.

This works for every TEI file with an apparatus, with deletions and additions, or with stages of a draft
([how](docs/DESIGN.md#states-of-a-text)).

To make an apparatus of your own, write down single readings, or make a transcript that is here as a text a witness. Then
save all as TEI:

```sh
./folio reading sblgnt MRK.2.5 --words=πίστιν --reading=ἀπιστίαν --witnesses="M P" --note="f. 12r"
./folio get byzantine-nt.matthew
./folio witness sblgnt --sign=Byz --transcript=byzantine-nt.matthew
./folio export sblgnt --format=tei --out=sblgnt.xml
```

See how the witnesses are related: a tree of all, one with its nearest kin, or who made the changes of a passage
([how](docs/DESIGN.md#states-of-a-text)). If the edition does not say which reading arose from which, `--original=yes` takes its own text as the oldest:

```sh
./folio family sblgnt --original=yes
./folio family sblgnt --witness=RP --within=ROM
./folio family sblgnt --original=yes --ref=ROM.5.6
./folio arose sblgnt ROM.5.1 --reading=ἔχωμεν --from=ἔχομεν
```

The last one writes down your own judgement, which the tree then follows.

In the app, touch a word and choose *Add a reading of a witness…*, or compare two texts and choose *Take over as a witness…*.

For a tractate of the Talmud, get Rashi and the Tosafists, and read what they say on a line:

```sh
./folio get sefaria.bavli.berakhot talmud-commentaries.rashi.berakhot talmud-commentaries.tosafot.berakhot
./folio notes 2a.1 --text sefaria.bavli.berakhot
```

[STEPBible TAGNT](https://github.com/STEPBible/STEPBible-Data/tree/5de0a47f35f0fc13dfe1430d104e5db8a4285f9c)
supplies Greek forms, lemmas, morphology, glosses and edition sigla.
Only N/n rows count towards word frequencies. The original STEP word IDs
retain alternate numbering. The apparatus includes readings at 40 references
absent from that base text. The apparatus records 3,932 meaning variants, 2,535 spelling variants
and 4,450 additional word rows. These totals count individual readings.
One source row can supply multiple readings with different support.

Expand **Notes and readings** under a parallel edition and tap a siglum to
filter by source. Tap it again to clear the filter. TR and Treg are distinct.
The CLI and MCP tool `find_variant_readings` also accept `kind`, `within`,
`strong`, `morph`, `offset` and `limit`. Use `tagnt-notes` for full coverage.
Each variant hit includes the edition source and revision when available.
A `base` object records the reading on exactly the same STEP word row.
If no matching row exists, the field is absent. A shared token position
alone is insufficient, since additional words can share an anchor.

Only explicit support is searchable. A missing siglum alone does not establish
an omission. Consult the Münster view for manuscript evidence. If you already
installed TAGNT before this change, rebuild both packs to index the new fields.

| Historical commentary | Pack IDs | Imported entries |
| --- | --- | ---: |
| Matthew Henry, complete | `mhc-*` | 5,360 |
| Matthew Henry, concise | `mhcc` | 4,059 |
| John Gill | `gill-*` | 31,102 |
| John Calvin | `calvin-*` | 11,063 |
| Geneva Bible notes | `geneva-notes` | 14,847 |
| Jamieson–Fausset–Brown | `jfb` | 16,945 |
| Scofield | `scofield` | 3,214 |
| Lightfoot | `lightfoot` | 847 |

Replace `*` with `gen` (Gen–Deut), `jos` (Josh–Esth), `job` (Job–Song),
`isa` (Isa–Jer), `lam` (Lam–Mal), `mat` (Matt–Acts) or `rom` (Rom–Rev).
Each volume indexes its portion of the source archive independently. An entry
can cover several verses. Coverage varies by author and source module.

The [catalogue](packages/folio_import/lib/src/catalogue/critical.dart) records
the publisher, licence, credit and revision checks for each download.
Tier A includes the public-domain CrossWire and SermonIndex modules,
36 public-domain eBible editions, and CC BY 4.0 downloads for TCENT and
STEPBible. Tier B adds `fbv` and `ulb` under CC BY-SA 4.0 outside store builds.
The public-domain web mirror excludes licensed downloads. If a browser blocks
a direct request, use **Publisher ZIP** on the catalogue entry, then
**Verify and install ZIP** on that same entry. Keep the ZIP intact. The
importer verifies the edition and applies the same tier and credit rules.
For a multi-volume commentary, the same ZIP works for each volume. Turkish YTC (ND)
and the Burmese archive with conflicting territorial terms are excluded.

### Reproduce the biblical evidence checks

Use the original [STEPBible source files](https://github.com/STEPBible/STEPBible-Data/tree/5de0a47f35f0fc13dfe1430d104e5db8a4285f9c/Translators%20Amalgamated%20OT%2BNT)
for Mat-Jhn and Act-Rev. Save the original bytes without changing line
endings or the byte order mark. The first command checks the Git blob IDs,
rebuilds the Greek text and apparatus offline, and checks readings at
John 1,18 and Matthew 13,4. The second inspects a local publisher ZIP.

```sh
cd packages/folio_tools
dart run tool/check_tagnt.dart Mat-Jhn.txt Act-Rev.txt
dart run tool/biblical_coverage.dart gill-mat sigill.zip
```

Run the coverage command once per volume. Its JSON report includes source
and revision, credit, licence tier, numbering, warnings and first and last
references per book. Entry counts describe the imported material. They
cannot establish that every intervening verse has a commentary.

## Search and compare

```sh
./folio search sblgnt '"εν αρχη"'                # accents optional
./folio search wlc 'strong:H7225'
./folio search sblgnt 'lemma:λεγω NEAR/3 lemma:κυριος'
./folio search all 'iustitia~'                   # all texts; iusticia too
./folio search all 'Vernunft~1'                  # one wrong letter, as in scans
./folio compare Gen 1,1                          # all editions
./folio quote 'Ἐν ἀρχῇ ἦν ὁ λόγος'               # where is it, and is it right?
./folio define ἀρχή
./folio manuscripts Mk 1,1                       # which manuscript reads what, from Münster
./folio woerterbuch Vernunft                     # Grimm and others, through Wörterbuchnetz

./folio get lxx-brenton && ./folio parallels sblgnt --with=lxx-brenton     # unmarked quotations
./folio parallels sblgnt --with=lxx-brenton --mode=spelling
./folio words sblgnt --within=Heb                # what is characteristic of Hebrews
./folio get meaning && ./folio prepare sblgnt    # search by meaning, across languages
./folio meaning sblgnt 'Vertrauen auf das, was man nicht sieht'
```

The search by meaning gives hints, not evidence. Its results are never mixed with those of an
exact search. For Hebrew, `--model=meaning-hebrew` uses MiqraBERT instead.

## Transcribe scans

[Local OCR and proofreading](docs/LOCAL_OCR.md) covers importing scans, installing native models, resuming a batch, comparing two readings and exporting saved corrections.
[Browser OCR](docs/WEB_OCR.md) uses a local Wasm worker. See [the Drey benchmark](docs/OCR_BENCHMARK.md) for measurements and limitations.

## Import a corpus

```sh
./folio import republic.xml                      # the format is recognised
./folio import corpus/ --language=la --licence=CC-BY-4.0 --prefix=thomas-
./folio import corpus.zip --manifest=titles.csv
./folio import pairs.csv                         # columns ref, la, de: a text and its translation
./folio import collation.xlsx --base=M           # a column for each witness: a text with all their readings
```

- Headings, paragraphs and verses become references. Footnotes, variants and page breaks are
  kept beside the printed text, which stays as it is.
- Title, author, language and licence come from the manifest, from the options, from the file
  itself, or from its name, in this order. The manifest is a table with the column `file` and
  any of `id`, `title`, `author`, `edition`, `language`, `licence`, `attribution`, `source`.
- A file that fails does not stop the others. Run the command again after changes: files that
  are as before are skipped.
- What an importer cannot read is reported, not dropped. A text whose licence is unknown is
  marked as for your own use.
- **TEI**: `--entities=table.ent` loads a character table, such as the one of the Trier Center
  for Digital Humanities.
- **TUSTEP**: opens TUSTEP's own files, the exchange format (`#UMWANDLE, …, MODUS=TX`) and
  UTF-8 exports, with its complete character table. `--codes=table.txt` adds your own codes and
  tags, one code, tab and meaning per line. Footnotes in the text (`@F+ … @F-`) become notes, and
  so do those in a file of their own with `--footnotes=notes.tf`.
- **SWORD**: Bibles, commentaries, dictionaries and other books, as `.zip` or from the folder
  of a program (`./folio import ~/.sword`). Not modules locked by their publisher.

PDF files have no paragraphs, only places on a page. Convert them to Word or text first.

## Translate

```sh
./folio get munqidh quran arabic-german                    # two texts, and a model of 87 MB
                                                           # that runs on this computer
./folio translate quran 1 --to=de                          # a passage
./folio translate-text munqidh --to=de                     # a whole text, or what is missing

export ANTHROPIC_API_KEY=…                                 # or a service with your own key
./folio services                                           # which ones there are
./folio services models anthropic                          # which models your key can use
./folio services add claude --provider=anthropic --model=<model>

./folio translate-text munqidh --to=de --model=claude --only_count=yes      # how much is it?
./folio translate-text munqidh --to=de --model=claude,arabic-german \
  --glossary=@words.txt --wishes='Technical terms in brackets'
./folio translate-text munqidh --to=de --model=claude --redo=doubtful
./folio check munqidh munqidh-de-machine
```

- **On your computer**: Opus-MT models in Dart, MADLAD (nearly all languages) through
  [CrispASR](https://github.com/CrispStrobe/CrispASR), or any model in Ollama.
- **With your own key**: OpenAI, Anthropic, Google, Mistral, Groq, Cerebras, OpenRouter,
  Together, Nebius, Scaleway, Poe, DeepL, LibreTranslate, and every server with an interface
  like OpenAI's. **Without a key**: MyMemory and [Lingva](https://github.com/thedaviddelta/lingva-translate),
  at any address. Nothing is sent anywhere unless you set up or name a service.
- What is done is saved as it goes. The next call translates only what is missing.
- Failed requests are repeated. With several models, the later ones get what the first could
  not do.
- Passages that look wrong are marked: a number is missing, words of the original are left in
  it, it repeats itself, is far too long or short, is in the wrong script, or ignores the
  glossary. With the model for the search by meaning, also when the meaning seems to differ.
  Not being marked does not mean being right.
- Machine translations are always named as such, with the machines that made them.

Printed translations are linked with their originals word by word, by Strong's numbers or by a
program, also when the two are divided differently:

```sh
./folio align sblgnt luther
./folio read sblgnt Joh 1 --with=luther                  # side by side, sentence by sentence
./folio read sblgnt Joh 1 --with=luther --view=lines     # line by line
./folio interlinear sblgnt Joh 1,1 --with=luther         # word by word
./folio renderings sblgnt λόγος --with=luther            # how it renders a word throughout
```

Your own translation of a single book of the Bible learns from another Bible in its language,
if one is installed. Best is one with Strong's numbers, such as `kjv` or `luther`, or `bsb`.

For Greek and Latin, a language model finds far more of the right words. It takes about a
minute for 10,000 words, or some ten seconds with the native library, and helps with shorter
texts without being asked:

```sh
./folio get links                  # for English and Latin translations (PhilBerta, 116 MB)
./folio get links-ugarit           # for many other languages (Ugarit, 272 MB)
./folio align tlg0059.tlg003.perseus-grc2 tlg0059.tlg003.perseus-eng2 --model=links  # Plato's Crito
./folio align tlg0059.tlg012.plato-grc philosophy-translations.schleiermacher-1-1   # finds the Phaedrus in the volume
```

The app links the words of a translation by itself as soon as it stands beside a text, unless
both are very long, and with such a model if it is there. "Link words automatically" in the
options turns that off. "Link the words better" offers the model.
Where a link is wrong, tap the word and then "Correct the link"; it stays when the texts are linked
again.

## Export

```sh
./folio export munqidh --with=munqidh-de-machine --out=munqidh.docx     # two columns
./folio export munqidh --with=munqidh-de-machine --view=lines --out=munqidh.docx
./folio export sblgnt --with=luther --view=words --ref="Joh 1" --out=john.html
./folio export munqidh --with=munqidh-de-machine --by=sentences --out=munqidh.tmx  # for CAT programs
```

A translation can also take the place of the text in the Word document you imported. Styles,
tables, pictures and notes stay. With `--notes=yes` the notes are translated too, as if they were
in the language of the text; otherwise they stay as they are:

```sh
./folio import essay.docx --id=essay --language=la
./folio translate-text essay --to=de --notes=yes
./folio align essay essay-de-machine     # so that bold and italic words stay
./folio export essay --with=essay-de-machine --into=essay.docx --out=essay-de.docx
```

Edition, licence and credits are always written into the file.

## Analyse

```sh
./folio aids vulgata                             # dictionaries, models, translations that fit
./folio get vulgata words-la && ./folio analyse vulgata
./folio search vulgata 'morph:case=abl lemma:ira'
./folio search vulgata 'pos:verb&relation:advcl'
./folio get ubs-greek && ./folio meanings sblgnt
./folio search sblgnt 'domain:trust'             # words for trusting, whatever they are
```

Names of persons, places and peoples. Latin, German, English and French get them with the
analysis above, Ancient Greek from a model of its own:

```sh
./folio names vulgata --kind=person
./folio get names-grc && ./folio analyse republic --model=names-grc
./folio names republic --kind=place
./folio search republic 'name:people'
```

The pipelines of spaCy are opened as they are published and run in Dart, without Python and
without a server. For Greek there are odyCy (small) and
[greCy](https://github.com/CrispStrobe/greCy) (small, and the transformers for classical and
biblical Greek). Nobody has checked the results. How good they are, by language and kind of
text, is in [docs/DESIGN.md](docs/DESIGN.md#analysis).

### Inspect pasted text or a passage in a book

Open **Dictionaries → On this device → Analyse text without a book**, choose
the language and paste up to 4,096 characters. **Analyse** works offline, even
with an empty library. Each row gives the word and its search form. Arabic
also shows possible clitics, stems, roots and grammatical features. Treat these
rule-based suggestions as hypotheses. Arabic, Ancient Greek and Persian have
transliteration. Greek and Latin have suggested hexameter for single lines of
up to 300 characters. **Analysis as JSON** shows the structured result.
On desktop you can run CrispNLP separately below the result and expand its own
JSON for the complete native output.

The corresponding commands work without installed books or weights.

```sh
./folio inspect ar 'وَالْكِتَابُ' --json
./folio inspect grc 'μῆνιν ἄειδε θεὰ Πηληϊάδεω Ἀχιλῆος'
./folio inspect he 'שָׁלוֹם'
./folio inspect fa 'او کتاب خواند.'
./folio inspect la 'Arma virumque cano Troiae qui primus ab oris' --mixed=yes
```

For installed editions, replace `BOOK` and `REF` with the text ID and reference.
Use `--json` for structured output. These views leave the edition unchanged.

| Reader action | Command |
| --- | --- |
| Open **Latin hexameter** or **Experimental Greek hexameter** with the stricter prose filter | `./folio metre BOOK REF --mixed=yes` |
| Open **CAMeL Morph readings** in the word pane | `./folio word BOOK REF --readings=classical` |
| Switch CAMeL to modern ranking | `./folio word BOOK REF --readings=modern` |
| Read stored grammatical analysis | `./folio word BOOK REF` |
| Inspect sentence dependencies | `./folio syntax BOOK REF` |
| Read the interlinear view | `./folio interlinear BOOK REF` |

Metre prefers an existing scan for the same text and reference. CAMeL needs
an edition with stored candidates. Any chosen reading stays first. Older
editions without ranking scores retain their saved order. Omitting
`--readings` preserves the original serialized candidate field.
The MCP tools are `inspect_words`, `scan_metre` and `analyse_word`.

### Scan Arabic verse with Crisp Arud

The optional C++ scanner works offline without model weights. In a checkout of
[crisp-diacritics](https://github.com/CrispStrobe/crisp-diacritics) containing
`arud/scan.cpp`, build it with Python 3 and a C++17 compiler.

```sh
bash arud/build.sh
export CRISP_ARUD_EXECUTABLE="$PWD/build/arud/crisp-arud"
```

Launch CrispFolio from that environment. Alternatively, place `crisp-arud`
(`crisp-arud.exe` on Windows) in an absolute directory on `PATH`. An explicit
`CRISP_ARUD_EXECUTABLE` takes precedence and must be an absolute path.
Without the helper, and on mobile or web, the reader hides the scan button.

Open **Dictionaries → On this device → Analyse text without a book**, select
Arabic, and enter one vowelled verse per line. Separate the two halves with
`#` or three spaces. Choose **Scan Arabic metre**. Editing a draft cancels
the previous scan. The scanner never rewrites the draft or changes a book.
Expand **Analysis as JSON** to see the transcription and the ending.

The CLI accepts up to 64 KiB of UTF-8 input per call and returns one JSON
object per line, including separator diagnostics for blank lines.

```sh
printf '%s\n' 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ # بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ' | ./folio arud
./folio arud < verses.txt > scans.jsonl
```

Only `exact` means both halves fit the same metrical form. Compare the feet
in `matches` against your reading. Entries in `review` flag a possible
one-edit discrepancy in the rhythm, with a one-based half and position.
They are suggestions for inspection. `needs_vowels` asks for vowel signs
on each half and `separator` asks for a clear division.

### CrispNLP passage predictions

The desktop reader can predict Universal POS tags, grammatical splits and dependencies
for one passage on demand. This is an experimental second reading. The edition,
including existing morphology and lemmas, stays unchanged. See the
[accuracy table, reading guidance and source priorities](docs/crispnlp.md).

To bundle the helper, run one command from this repository before building
the desktop app. Substitute `linux` or `windows` for `macos` on those hosts.

```sh
JOBS=1 nice -n 19 sh native/build.sh nlp macos
```

This stages the helper under the desktop platform’s ignored `engines`
directory. The app build copies it beside the executable. On macOS it
inherits the app sandbox. For a universal Mac release append
`'-DCMAKE_OSX_ARCHITECTURES=arm64;x86_64' -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0`.
Set `CRISPNLP_SOURCE` to reuse an existing checkout with ggml initialized.

For a standalone helper, build `crisp-ar` in a [CrispEmbed checkout with the v3 runtime](https://github.com/CrispStrobe/CrispEmbed/tree/feature/crisp-arabic/tools/nlp).
The standalone build requires ggml. These commands start in that checkout.

```sh
git submodule update --init ggml
cmake -S tools/arabic_nlp -B build-nlp -DCMAKE_BUILD_TYPE=Release
cmake --build build-nlp --target crisp-ar
export CRISPNLP_EXECUTABLE="$PWD/build-nlp/crisp-ar"
```

Launch the desktop app from the same environment or put `crisp-ar` beside its executable
(`crisp-ar.exe` on Windows). Open a passage reference and choose the CrispNLP download
action. **Choose prediction model** lists compatible variants, sizes and installed
files. The app remembers the selection per language. See the [default models](docs/crispnlp.md#default-models). The reader downloads your choice only after you ask and checks its SHA-256. Subsequent predictions work offline. The
number after the arrow identifies the predicted head word in this passage. The button
to remove the selected model appears once it is installed. Web and mobile builds hide this
desktop-only action. Results identify the model variant. An `X` indicates
that the model supplied no specific word class. This can affect an entire
vocalized Arabic passage. Try **Predict without vowel marks** to analyze a copy
while retaining the original spelling. **Compare with edition tags** shows the
edition’s own tags beside predictions for exactly aligned words.

The command line can also use its own local model folder under `FOLIO_HOME`.

```sh
folio get nlp-ar-v3-continued nlp-grc-v3-expanded nlp-he-v3-distilled nlp-fa-v3-distilled nlp-la-v3-distilled
echo 'وكتب علي' | folio nlp ar
echo 'قُلْ هُوَ اللَّهُ أَحَدٌ' | folio nlp ar --without-vowels
echo 'Ἐν ἀρχῇ ἦν ὁ λόγος.' | folio nlp grc
echo 'בְּרֵאשִׁית' | folio nlp he
echo 'او کتاب خواند.' | folio nlp fa
echo 'Arma virumque cano.' | folio nlp la
```

Give one passage of at most 64 KiB on standard input. The output is UTF-8 JSON.
Offsets are half-open byte ranges in the exact input, including intervening whitespace.
Head indices start at zero in JSON. A root points to itself. For the reader, displayed
indices start at one. Only the local `crisp-ar` process receives the passage. The default models are continued Arabic, expanded Greek
and distilled Hebrew, Persian and Latin. Use `CRISPNLP_REFINED=0` for the original models.
The models have different training coverage. Verify predictions on historical texts
against the edition or a lexicon, particularly Hebrew outside parliamentary language.

The [Biblical Hebrew models](docs/crispnlp.md#biblical-hebrew) offer separate downloads for biblical passages in the desktop app and CLI. Standard Hebrew remains the default.

For Qurʾanic Arabic, choose the optional **CrispNLP v3 (Qurʾanic Arabic, contextual)** in the model picker or use `folio get nlp-ar-v3-tafsir-encoder` followed by `folio nlp ar-tafsir-encoder`. See the [contextual model setup and evaluation](docs/crispnlp.md#qurʾanic-arabic).

## Points and accents

Hebrew, Arabic and Ancient Greek that is written without vowel points or accents gets them from
the installed texts that have them:

```sh
./folio get wlc && ./folio marks 'בראשית ברא אלהים'       # בְּרֵאשִׁית בָּרָא אֱלֹהִים
./folio get marks-older-hebrew-rules
./folio marks --model=mishnah 'רבי אינו הלל'              # optional Kaufmann Mishnah readings
./folio get sblgnt && ./folio marks 'εν αρχη ην ο λογος'  # ἐν ἀρχῇ ἦν ὁ λόγος
./folio marks --text=<text> --ref=1                       # a passage of a text
./folio add-marks <text>                                  # the whole text, stored beside it
./folio read <text> 1 --marks=yes                         # and shown; also with interlinear, export
./folio choose-reading <text> 1                           # its words with several readings
./folio choose-reading <text> 1 --reading=<word>          # another one from now on
./folio marks --accents=yes 'בראשית ברא אלהים את השמים'   # with the accents of the Codex
./folio marks --case-endings=no 'ذهب الرجل إلى السوق'  # Arabic without the vowels at the ends of words
./folio export <text> --marks=yes --out=marked.docx       # into a file, after add-marks
./folio correct <scan> --from=<text>,<text>              # words that a program misread, as in a new text
./folio expand <old Latin print> --from=all               # cōtractū is contractum, by your other Latin texts
```

A model marks words that the texts do not know for sure. The native library of CrispEmbed makes it
faster (see [below](#faster-with-native-libraries)):

```sh
./folio get marks-arabic         # Ichkil, for Arabic
./folio get marks-hebrew         # Nakdimon, for modern Hebrew
./folio get marks-older-hebrew-rules   # Crisp Diacritics, for older Hebrew: rules, no model
./folio get marks-rabbinic-hebrew      # our own, for the Bible, the Mishnah, the Talmud and rabbinic Hebrew
./folio get marks-greek          # our own, for Ancient Greek
```

For Arabic, Ichkil remains the default. **CrispTashkeel** is a separate
experimental Q8_0 model (3,081,536 bytes) by CrispStrobe, released under
CC BY 4.0 using al-Mawardi (ClArTTS) and al-Kulayni (Thaqalayn). Installing
it leaves automatic selection unchanged. Request it explicitly for each run.

```sh
./folio get marks-tashkeel
./folio marks --model=marks-tashkeel 'ذهب الرجل إلى السوق'
./folio marks --model=marks-tashkeel --json 'ذهب الرجل إلى السوق'
./folio add-marks BOOK --model=marks-tashkeel
```

Replace `BOOK` with an installed Arabic text ID. In the reader, open **Points
and accents** for an unvowelled Arabic text, download **CrispTashkeel**, then
choose **Use this experimental model**. This works even when Ichkil is installed.
The reader keeps the original text and any readings you chose. Installed editions
still supply quotations and confident readings. Check all remaining pilot
suggestions against the source. They appear as doubtful because word accuracy
has not been calibrated. The `marks` JSON flags these suggestions with
`uncalibrated: true` and omits the `share` percentage.

If several for Hebrew are installed, the rules come first. In rabbinic Hebrew and Aramaic, the model
for these reads the words that it is sure of in their place: install both. For a modern text, add
`--model=marks-hebrew`. Pointed texts to learn from help with all rabbinic Hebrew:
`./folio get mishnah sefaria-vocalized.sefer-hachinukh bible-commentaries.or-hachaim`. *Sefer HaAggadah* helps, too: the six parts
`ben-yehuda-pointed.pby-19690`, `pby-20104`, `pby-21166`, `pby-20266`, `pby-23825` and `pby-22661`. For commentaries
on the Bible, those of the same kind help most: `bible-commentaries.rashi`, `.ramban`, `.sforno`, `.kli-yakar`,
`.or-hachaim` and `.bahya-genesis`.

The letters and the marks that are there stay as they are. A known quotation takes the marks of
the edition, and the answer names the place. Doubtful words are listed with their
other readings, words that no text has stay bare. The more texts of the same kind are installed,
the better: see [docs/DESIGN.md](docs/DESIGN.md#points-and-accents).

Without any download, the app can show Arabic in two fonts by ieasybooks, chosen above the text:
[Tashkeel Kitab](https://github.com/ieasybooks/tashkeel-kitab) guesses the vowel signs, and
[Poetry Kitab](https://github.com/ieasybooks/poetry-kitab) names the metre of verses that have
them. Neither changes the text. To search Arabic texts, type Arabic in Latin letters if you like:
`mar7aba` or `marhaba` becomes مرحبا, and other spellings are offered.

## Arabic morphology and dictionaries

For offline lookup, open **Dictionaries → On this device → Arabic dictionaries
and examples**. Download ChainBank for roots, plural candidates, verb forms
and possible maṣdars. Search **يستغفر** or **كُتُبٌ** and tap the root to browse
related entries. Arabic WordNet 4.1 adds unreviewed modern definitions.
Optional Arabic–English and Arabic–German Tatoeba packs supply credited
examples. Tap a citation to open the passage. See the [coverage, source
licences and offline checks](docs/ARABIC-LEXICAL-SOURCES.md#reader-release).

Arabic readers can install **Lane’s Arabic–English Lexicon**, **Lisān al-ʿArab**,
**Arabic ChainBank**, **Arabic WordNet**, and **Arabic
Verb Tables** under **More dictionaries**. ChainBank shows derivational families,
WordNet groups synonyms by sense, and Verb Tables lists attested patterns and
transitivity under a root.

To prepare sentence-ranked morphology offline, use the same local Camel Morph
database and context model as CrispOffice. Build the `crispembed-ar-morph` CLI
from CrispEmbed's `tools/arabic_morph` CMake target. CrispOffice's
`packages/quds_arabic_morph/tool/fetch_bundles.dart` downloads and verifies both
bundles. Pass the CLI and the two verified manifest paths from the CrispFolio
workspace:

```sh
dart run packages/folio_tools/tool/arabic_camel.dart \
  /path/to/crispembed-ar-morph /path/to/database/manifest.json \
  /path/to/model/manifest.json munqidh.folio munqidh-with-candidates.folio --classical
```

Use CrispEmbed with classical ranking support (commit `488a42a4` or later).
Omit `--classical` for standard modern context ranking. With classical ranking
enabled, the word pane can switch between both orders. Choosing a vocalization
saves the reading at that occurrence and includes it in the reader’s backup.

Open the output as a library pack. **CAMeL Morph readings** in the word pane
shows the first six candidates and expands to the full list under **More readings**.
The tool preserves existing editorial fields. The browser reads the candidates
from the imported pack without loading a model. The database and ranker were
built for modern Arabic, so check ranked readings against the edition and a
lexicon when reading classical prose.

The optional al-Munqidh download includes an English machine translation with
phrase links for 1.h through 1.3. Readers who already have the Arabic text
can use **Download CAMeL Morph readings** in the word pane. Their saved
translations take precedence. To prepare that specific edition, run
`dart run packages/folio_tools/tool/munqidh_readings.dart munqidh-with-candidates.folio build/arabic/munqidh.folio`.

For the noncommercial Pages deployment, put the five lexicon packs named by
catalogue ID alongside that file in `build/arabic`. Run `python3 tool/stage_arabic.py`
before `tool/deploy_web.sh`. The stage step checks the six IDs, credits and
licenses, then records SHA-256 digests of the compressed files in
`readings/v1/manifest.json` on the site. Subsequent deployments preserve those
files. The app downloads each edition separately on request.
The tool checks the original catalogue revision and alignment coverage.

## Comparing parallel passages

Select a passage and choose **Find similar passages**. Tap a highlighted word in either
excerpt to see its partner and the key used to match them. Tap a heading to open that edition.

The same choices are available through `folio parallels --mode=…` and the `mode` argument
of `find_parallel_passages`. The default `auto` uses dictionary forms when available.
If a single-passage search returns nothing, it also checks for continuous
phrases of five or more tokens with one uncommon word. Short tagged
selections also get this check when another passage has already matched.
If the initial search found nothing, a quotation of 6–16 tagged tokens
can match in a different order when at least 80% of its tokens and five
distinct keys agree.
When Latin editions lack a shared lemma layer, automatic passage search
can also match one changed ending near an uncommon word. Tap the word
to see both spellings and the **Possible Latin inflection** label.
Use `exact` for printed tokens including case and accents, `spelling` for normalised
forms, or `lemma` to skip untagged texts and words. Repeated matches are paired in
reading order. A match suggests a passage to check and does not establish borrowing.

## Reading editions and witnesses

- Copy a link to a cited range to reopen its edition, comparison and passage boundaries.
  A missing edition is identified so the reader can install the intended text.
- For EpiDoc, switch between the diplomatic text and the editor’s normalised reading.
  For manuscript TEI, use the `tei-ms` export to retain facsimile references and page
  and column breaks. See [medieval acquisition](docs/MEDIEVAL_ACQUISITION.md) for
  witness inventories and permissions. A catalogue record alone grants no scan rights.
- Open a single verse and choose **Latin hexameter** or **Experimental Greek
  hexameter** (Ancient Greek, `grc`). A stored scan takes
  precedence. Otherwise the reader tries a local suggestion without saving it.
  For mixed passages, turn on **Stricter prose filter** to suppress weaker
  suggestions. Leave it off for known verse. The panel shows quantities,
  any recorded caesura and elisions. New manual readings preserve the exact
  break inside the foot in the quantity pattern. Automatic scans mark a suggested
  break with ‖. Expand **Other possible breaks** to compare alternatives
  without changing the saved reading. A possible pattern
  cannot establish that the text is verse.
- The [companion service](server/README.md) is optional. Its deployment and real-scan
  OCR evaluation are still open. See [the plan](docs/PLAN.md) for the remaining work.

## Finding editions

In the library, **Browse by author and work** lists all texts and facsimiles across
collections. Choose an initial or type a name, then open a work to compare its
languages, translators, sources and editions. The name of a translator finds what they translated. The search recognizes alternate names such as
*Nicolaus Cusanus* and *Nicholas of Cusa*. A name can start at any word, so
*Platon* finds Plato and skips *Neoplatonicus*. **By source** lists the collections one by one.
In the reader, **Translations and other editions** in the menu lists related
texts with your preferred languages first.

## Checking parallel search

The [reading benchmarks](docs/READING_BENCHMARKS.md) include a reproducible
comparison using permissively licensed Greek and Hebrew annotations,
the public-domain Greek Brenton Septuagint, Latin texts and a separate Augustine check. They report
results by search mode and timings for frequent Greek and Hebrew forms.

With `sblgnt`, `lxx-brenton` and `vulgata` installed, run from the repository root:

```sh
cd packages/folio_tools
dart run tool/benchmark_parallels.dart tool/parallel_cases.tsv > results.jsonl
python3 ../../tool/review_parallels.py < results.jsonl > review.json
```

The optional second argument is a pack directory. Each tab-separated row gives a source
pack, one reference, a target pack, comma-separated known targets and unrelated controls.
The ten starter cases pair Matthew, Acts and Romans with Deuteronomy and Genesis
in Greek and Latin. Greek Brenton has no lemma tags. Automatic search uses
spelling for this pair. The separate `tool/parallel_transfer.tsv` adds 16
cases across the Septuagint, Synoptics and Vulgate. Nearby controls may
share vocabulary. Short Latin queries in automatic mode give less weight
to repeated matches on the same words, so an introduction is less likely
to hide the quotation. `tool/parallel_latin.tsv` and `tool/parallel_letters.tsv`
each add twelve Vulgate checks. The optional
`tool/parallel_augustine.tsv` adds Augustine’s reading of Romans in *Confessions*
8.12.29–30. Use a copy with the ID and paragraph numbers of your installed Latin edition.
No edition is downloaded by the benchmark.

Each JSON line gives a mode and the first ten distinct target passages containing matched
tokens, in hit order and then reading order. Precision divides known hits by ten even if
fewer are returned. With one known target the maximum is 0.1. Use recall and reciprocal
rank to see whether it surfaced and where. Other candidates need review. Control hits
are flagged separately. Lemma mode skips a query without tags or with no tagged
target in the expected passages. The review report lists partial coverage separately.
It averages over evaluated cases and returns null for a mode with no observations.
Its review list contains references, ranks and labels without exporting passage text.
It preserves edition and revision when present and rejects conflicting labels or versions.

## Studying a word

Open **Usage in this edition** for counts and examples. Token forms retain case and
accents. The panel separates program suggestions from other readings of the same form
using the edition’s analysis notes and token-level guess flags. Neighbours
are counted within passage boundaries. **Count in installed texts** checks local plain
and Bible texts with the same primary language tag. It counts the lemma if present,
skipping untagged works, or the token form otherwise. The denominator includes all
eligible editions, including duplicates of a work. You can stop between texts.
When collections are available, select one to narrow the count. **Frequency** ranks
neighbours by count. **Distinctiveness** compares that count with the frequency
expected from the entire text.

## Profiling word usage

From `packages/folio_tools`, run `dart run tool/profile_usage.dart wlc 0` or
`dart run tool/profile_usage.dart sblgnt 0 lxx-brenton`. Replace zero with the selected
token's zero-based index. Append installed IDs of the same language to vary the corpus.
The JSON includes first-call and seven warm timings in microseconds, neighbour counts,
per-book lookup time, OS, Dart version, available edition metadata and process memory.
Peak RSS covers the whole process, including startup. A null count means that the
requested layer is absent.

## Checking metre

Run from `packages/folio_tools` with no downloaded packs:

```sh
dart test test/benchmark_metre_test.dart
dart run tool/benchmark_metre.dart
```

The Latin fixtures cover 21 hexameters from Vergil (*Aeneid* and *Eclogues*),
Ovid (*Metamorphoses*) and Lucretius (*De rerum natura*), plus six prose controls.
The report compares the same lines with and without marked vowel quantities. It
lists results by work, unresolved lines, elided word positions (zero-based) and
prose accepted as verse. These are regression examples, not held-out accuracy data.

The Greek fixtures contain 17 manually divided lines from the *Iliad*, *Odyssey*
and *Homeric Hymn to Hermes*. Dots separate metrical positions, bars separate
feet and a slash marks a selected caesura. The tests reconstruct six feet from
these divisions and check them against the five-letter keys. The sixth foot is
fixed. *Iliad* 1.1 includes synizesis and 23.221 has five spondees before the close.

To evaluate Greek predictions separately, pass a JSON file to the same command.
Map reference IDs such as `Il.1.1`, `Od.1.2` and `Hymn.4.1` to five letters each
(`D` for dactyl, `S` for spondee). The report lists coverage, errors per foot,
incorrect references and accuracy on submitted lines. No submissions means null
accuracy.

On 2,895 additional Latin verses the scanner matched 2,731 exact foot
patterns, or 2,669 with `scanLatinHexameter(line, mixedText: true)`.
On 4,020 new Greek verses it matched 3,933 patterns, or 3,886 with
`scanGreekHexameter(line, mixedText: true)`. The revised filter raised
exact Greek recall from 94.23% to 96.67% and reduced suggestions in
84,015 narrative windows from 3.39% to 1.46%. Mixed mode
rejects more prose and can also reject unusual verse. The [evaluation guide](docs/HEXAMETER.md) separates
explicit caesura marks from possible breaks and gives the sample sources,
limitations and commands to repeat the checks.
An [earlier audit](docs/HEXAMETER.md#exact-pause-positions) on 3,454 Latin
and 713 Greek lines matched 3,285 and 699 foot patterns respectively.
The standard ranking found the full pause on 578 of 593 earlier marked
Latin lines and on 10 of 11 printed Greek and Latin examples.
The [Latin benchmark](docs/HEXAMETER.md#reading-the-latin-benchmarks)
separates **exact verse scans ↑** (higher is better) from **prose accepted
as possible verse ↓** (lower is better). Across 32,827 annotated lines,
31,254 scans match exactly, up from 31,247. On 18,037 additional prose
windows from 1 and 2 Kings, mixed mode accepted 384 (2.13%), down from
406 (2.25%). Prose can include quotations, so these are acceptance rates.

A [six-author passage experiment](docs/HEXAMETER.md#passage-experiment)
checks continuous verse and isolated quotations separately. The offline
model recovered 24 correct scans but added seven wrong suggestions when
allowed only to supplement mixed mode. Reader defaults are unchanged.

In the earlier experiment on [4,361 further verses](docs/HEXAMETER.md#competing-readings-and-quotation-checks),
breaking ties by frequency lost seven exact Latin readings overall
and gained one Greek reading. The reader keeps the original ranking.
[Updated Latin quantity hints](docs/HEXAMETER.md#latin-quantity-review)
recovered 27 exact ordinary scans and 29 mixed scans across 38,305
verses without losing any previously correct pattern.
An [optional learned dictionary](docs/HEXAMETER.md#latin-author-holdout-and-mixed-screening)
raised exact mixed scans from 9,903 to 10,029 on 10,459 further verses.
The experimental mixed screen removed 98 of 3,320 prose matches and
introduced none across 155,761 windows.
On [4,560 further verses](docs/HEXAMETER.md#guarded-latin-holdout-and-runtime)
the guarded dictionary gained 55 exact mixed readings and lost none.

See the [Michigan exhibit](https://apps.lib.umich.edu/online-exhibits/exhibits/show/translating-homer--from-papyri/translating/listening-to-homer),
the [Dickinson metre handout](https://dcc.dickinson.edu/sites/default/files/The%20Dactylic%20Hexameter-%20Greek_0.pdf)
and [Homer reading notes](https://jeffapierson.com/journal_tools/languages/78-classical-greek/21-readings.html).

## Assistants (MCP)

```json
{ "mcpServers": { "crispfolio": { "command": "/path/to/folio", "args": ["mcp"] } } }
```

An assistant can use the services you have set up with `folio services`, but it cannot name
others or see your keys.

## Faster with native libraries

`$CRISPASR_LIBRARY` and `$CRISPEMBED_LIBRARY` may name the libraries of
[CrispASR](https://github.com/CrispStrobe/CrispASR) and
[CrispEmbed](https://github.com/CrispStrobe/CrispEmbed). They are needed only for MADLAD, and
speed up the search by meaning and the models that add marks. `native/build.sh linux`, `macos` or
`android` builds them into the app, before `flutter build`. In browsers a small WebAssembly module does the arithmetic.

## Packages

| Package | Contents |
|---|---|
| `folio_core` | Packs, references, folding, search, quotation check, linking of translations, parallels, statistics. No dependencies, no `dart:io`. |
| `folio_import` | Importers, the catalogue of sources, and the index of the collections. |
| `folio_translate` | Engines for translation, for the search by meaning, for the analysis of Hebrew and for adding marks. |
| `folio_analysis` | Lemmas, word classes, forms and syntax with spaCy pipelines, transformers included. |
| `folio_tools` | One registry of commands for the command line, MCP and the app; services, corpora, export. |
| `app` | The Flutter app. Outside the pub workspace, so that the packages need no Flutter. |

Checks: `dart analyze .`, `dart test` in each package, `flutter test` in `app`, and
`dart run tool/licence_check.dart`; `./tool/coverage.sh` prints line coverage.
CI checks pull requests and pushes to main except pushes limited to docs and top-level Markdown.
`tool/deploy_web.sh` publishes the web app.

## State, builds, and licences

`.github/workflows/release.yml` builds the web app, the CLI for Linux, macOS and Windows, and the
app for Android (APK and AAB), Linux, Windows, macOS and iOS (unsigned).

Full builds offer optional downloads under a range of terms, including `CC BY-SA`
and `CC BY-NC-SA`. Check the licence shown for each resource.

Apple App Store builds (iOS and the macOS `…-appstore` archive) use
`--dart-define=FOLIO_STORE_BUILD=true`. The text catalogue excludes live-only,
noncommercial, share-alike and no-derivatives entries through `Licence.storeSafe`.

Real-device testing and store signing for phones, macOS, and Windows
remain open; see [docs/PLAN.md](docs/PLAN.md).

Prebuilt text packs, greCy files and nine sets of search vectors come from a pinned
revision of the Hugging Face dataset `cstr/crispfolio-sources`. The app uses
`CatalogueEntry.ourFiles`. Maintainers can check a staging folder without uploading
anything with `python3 tool/publish_assets.py FOLDER`. Keep the generated pack index
and release revision in sync. The Pages branch contains the deployed site.

## Software licence and source

CrispFolio’s first-party software and documentation are licensed under the
[GNU AGPL version 3 with an additional Section 7 permission](LICENSE).
This includes the reader, CLI, Dart packages, native and server code, build
tools and Arabic lookup. The permission follows [WordUniverse](https://github.com/CrispStrobe/WordUniverse/blob/1a22b8effbd65f4093481159ee28d970c6f4527c/LICENSE)
and allows distribution through app marketplaces whose terms would otherwise
conflict with Section 10. All other licence obligations remain in force.

Distribute the licence and notices with binaries. Provide recipients with
the complete Corresponding Source for the actual build, including any
modifications, build scripts and required installation information. For
network use of modified versions, follow Section 13. In the app, About
links to the build’s source and lists the software licence offline.
[Tagged releases](https://github.com/CrispStrobe/CrispFolio/releases) include
source for builds made with this release workflow.

[NOTICE](NOTICE) retains earlier MIT attribution and third-party credits.
Earlier MIT releases keep their terms. Texts, dictionaries, examples,
models, fonts and other external works retain their own licences. See
[the sources](docs/SOURCES.md) and [Arabic data terms](docs/ARABIC-LEXICAL-SOURCES.md).
