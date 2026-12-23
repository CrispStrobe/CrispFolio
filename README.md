# CrispFolio

Read, search and check classical texts: biblical, Greek, Latin, Hebrew, Arabic,
Persian and German. Free software (MIT), in pure Dart.

So far there is a command line and an MCP server for assistants. The app for
phones, desktop and web will use the same packages.

```sh
dart pub get
dart compile exe packages/folio_tools/bin/folio.dart -o folio

./folio get                                  # what can be downloaded
./folio get sblgnt wlc lxx-swete bdb lsj     # download and build packs

./folio read sblgnt Joh 1,1-5
./folio search sblgnt '"εν αρχη"'            # accents optional
./folio search lxx-swete 'lemma:λεγω NEAR/3 lemma:κυριος'
./folio search wlc 'strong:H7225'
./folio define ראשית
./folio compare Gen 1,1
./folio quote 'Ἐν ἀρχῇ ἦν ὁ λόγος'           # where is it, and is it right?
./folio woerterbuch Vernunft                 # Grimm, through Wörterbuchnetz
```

## Your own texts

TEI P5, TUSTEP exports, OpenITI mARkdown and plain text become packs:

```sh
./folio import tei republic.xml --id=republic --title=Republic --language=grc \
  --licence=CC-BY-SA-4.0 --attribution='Perseus Digital Library'
```

- **TEI**: numbered divisions, paragraphs and verses become references. The
  printed text stays as it is; variants, notes, corrections, expansions and page
  breaks are kept beside it. `--entities=table.ent` loads a character table,
  including the one published by the Trier Center for Digital Humanities.
- **TUSTEP**: export with `#UMWANDLE, datei, export.xml, LO=+, CO=UTF8`. Only
  a few character codes are built in so far. Unknown codes stay in the text
  and are reported; add them with `--codes=table.txt`, one code, tab and
  character per line (`%<`, tab, `U+0302`).

## Assistants (MCP)

```json
{ "mcpServers": { "crispfolio": { "command": "/path/to/folio", "args": ["mcp"] } } }
```

## Packages

| Package | Contents |
|---|---|
| `folio_core` | Packs, references, folding, search, quotation check. No dependencies, no `dart:io`. |
| `folio_import` | Importers and the catalogue of sources. |
| `folio_tools` | One command registry, used by the command line, MCP and later the app. |

Checks: `dart analyze .`, `dart test` in each package, and
`dart run tool/licence_check.dart`. More in [docs/DESIGN.md](docs/DESIGN.md),
[docs/SOURCES.md](docs/SOURCES.md) and [docs/PLAN.md](docs/PLAN.md).
