# CrispFolio

Read, search, compare and translate classical texts: biblical, Greek, Latin,
Hebrew, Arabic, Persian and German. Free software (MIT), in pure Dart.

The web app: <https://crispstrobe.github.io/CrispFolio/>

There is an app for iOS, Android, web, macOS, Windows and Linux, a command line,
and an MCP server for assistants. All three use the same packages.

## App

```sh
cd app
flutter run                                   # Flutter 3.50 or later
flutter build web --no-web-resources-cdn      # serves everything itself
../tool/deploy_web.sh                         # publishes it on GitHub Pages
```

Download texts under **Texts** or open your own files. In a text, select a word
for its form, meaning and dictionary articles, and a verse number for notes and
other editions. Texts stay on the device; the app contacts only the sources you
download from, Wörterbuchnetz if you look up a German word there, and a translation
service if you choose one in the settings.

## Command line

```sh
dart pub get
dart compile exe packages/folio_tools/bin/folio.dart -o folio

./folio get                                  # what can be downloaded
./folio get sblgnt wlc lxx-swete bdb lsj     # download and build packs

./folio read sblgnt Joh 1,1-5
./folio search sblgnt '"εν αρχη"'            # accents optional
./folio search lxx-swete 'lemma:λεγω NEAR/3 lemma:κυριος'
./folio search wlc 'strong:H7225'
./folio search all 'iustitia~'               # all texts; iusticia too
./folio search all 'Vernunft~1'              # one wrong letter, as in scans
./folio define ראשית
./folio compare Gen 1,1
./folio quote 'Ἐν ἀρχῇ ἦν ὁ λόγος'           # where is it, and is it right?
./folio woerterbuch Vernunft                 # Grimm, through Wörterbuchnetz
```

### What is there for a text

```sh
./folio aids aeneid                          # dictionaries, models, translations that fit
./folio get wikt-la words-la && ./folio analyse aeneid
./folio search aeneid 'morph:case=abl lemma:ira'
./folio search aeneid 'pos:verb&relation:advcl'
./folio get ubs-greek && ./folio meanings sblgnt
./folio search sblgnt 'domain:trust'         # words for trusting, whatever they are
```

Word classes, forms and syntax come from trained spaCy pipelines (odyCy for Greek, LatinCy
for Latin, spaCy for German, English and French) and, for Hebrew, from DictaBERT. All run in Dart.
Nobody has checked them; the syntax of verse is often wrong, and so is much of what
DictaBERT says of biblical Hebrew, since it learnt Modern Hebrew.

### Translations

```sh
./folio align sblgnt luther                  # which word renders which
./folio interlinear sblgnt Joh 1,1 --with=luther
./folio get arabic-german                    # a model, 87 MB
./folio translate quran 1 --to=de            # on this computer, nothing is sent
./folio translate quran 1 --to=de --model=service    # with the service you have set up
```

Links between words come from the edition where it has them (Strong's numbers, the
Berean tables). Elsewhere a program works them out, also between texts that are divided
differently; doubtful links carry a question mark.

### Finding connections

```sh
./folio get latin-forms && ./folio lemmas aeneid     # dictionary forms for a text without
./folio parallels sblgnt --with=lxx-swete            # unmarked quotations
./folio words sblgnt --query=lemma:πιστις            # where, and next to which words
./folio words sblgnt --within=Heb                    # what is characteristic of Hebrews
./folio get meaning && ./folio prepare munqidh       # search by meaning, a model of 132 MB
./folio meaning munqidh 'Die Propheten sind Ärzte der Herzen'
```

The search by meaning works across languages. It gives hints, not evidence, and its
results are never mixed with those of an exact search.

`$CRISPASR_LIBRARY` and `$CRISPEMBED_LIBRARY` may name the native libraries of
[CrispASR](https://github.com/CrispStrobe/CrispASR) and
[CrispEmbed](https://github.com/CrispStrobe/CrispEmbed), which translate and prepare
texts faster and run larger models. Without them, engines in Dart do the work.

`native/build.sh linux`, `macos` or `android` builds them into the app, before
`flutter build`. On computers, the app then also offers MADLAD, which translates nearly
all languages; on phones the engine speeds up the search by meaning.

### Your own texts

TEI P5, TUSTEP files, OpenITI mARkdown and plain text become packs:

```sh
./folio import tei republic.xml --id=republic --title=Republic --language=grc \
  --licence=CC-BY-SA-4.0 --attribution='Perseus Digital Library'
```

- **TEI**: numbered divisions, paragraphs and verses become references. The
  printed text stays as it is; variants, notes, corrections, expansions and page
  breaks are kept beside it. `--entities=table.ent` loads a character table,
  including the one published by the Trier Center for Digital Humanities.
- **TUSTEP**: opens TUSTEP's own files directly, the data exchange format
  (`#UMWANDLE, …, MODUS=TX`) and exports to UTF-8, with TUSTEP's complete
  character table: accents, Greek, Hebrew, Arabic, Syriac, Coptic, Cyrillic and
  phonetic. Paragraphs become passages, named by page and line (`12.7`) or by tags
  such as `<v ref="Gn 1,1"/>`; apparatus entries (`&xx1 … &xx{`) become notes on
  their words. Typesetting instructions are left out and counted, unknown codes
  stay in the text and are reported. Add your own codes and tags with
  `--codes=table.txt`, one code, tab and meaning per line (`%§`, tab, `U+0302`;
  `<gr>`, tab, `#g+`).

### Assistants (MCP)

```json
{ "mcpServers": { "crispfolio": { "command": "/path/to/folio", "args": ["mcp"] } } }
```

## Packages

| Package | Contents |
|---|---|
| `folio_core` | Packs, references, folding, search, quotation check, linking of translations, parallels, lemmas, statistics. No dependencies, no `dart:io`. |
| `folio_import` | Importers and the catalogue of sources. |
| `folio_translate` | Engines for translation, for search by meaning and for the analysis of Hebrew, in Dart, some also through native libraries. |
| `folio_analysis` | Lemmas, word classes, forms and syntax with trained spaCy pipelines, opened as they are published. No `dart:io`. |
| `folio_tools` | One command registry, used by the command line, MCP and the app. |
| `app` | The Flutter app. Outside the pub workspace, so that the packages need no Flutter. |

Checks: `dart analyze .`, `dart test` in each package, `flutter test` in `app`, and
`dart run tool/licence_check.dart`. More in [docs/DESIGN.md](docs/DESIGN.md),
[docs/SOURCES.md](docs/SOURCES.md) and [docs/PLAN.md](docs/PLAN.md).
