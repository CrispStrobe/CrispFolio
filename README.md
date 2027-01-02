# CrispFolio

CrispFolio is an open-source reader and research environment for historical texts. You can compare editions, consult dictionaries, search annotated corpora and prepare critical editions. The reader runs in a browser and on desktop and mobile devices. The `folio` command line and a local MCP server support repeatable analyses.

[Open the reader](https://crispstrobe.github.io/CrispFolio/) · [Browser exercises](docs/TRY_IT.md) · [Research cookbook](docs/RESEARCH_COOKBOOK.md) · [Documentation](docs/README.md) · [Releases](https://github.com/CrispStrobe/CrispFolio/releases)

[Quran research tools](docs/QURAN_WORKBENCH.md) · [Cross-tradition reception](docs/INTERTEXT_RECEPTION.md)

## Quick Start

**Which vowel signs belong to the edition?** Use the [Arabic practice file](docs/TRY_IT.md#prepare-the-arabic-example) or open *Al-Siyāsa (attributed)* if installed. In **Display**, toggle **Classical prose vowels by the font**. Compare the second passage before and after the change. To examine a different kind of evidence, select الرحمن in the first passage and inspect [CrispNLP's proposed syntax](docs/TRY_IT.md#2-arabic-syntax).

**How often does λόγος occur?** In **Texts**, filter for `sblgnt` and download *Novum Testamentum Graece*. Compare `lemma:λόγος` with `text=λόγος` in **Search**. [The Greek exercises](docs/TRY_IT.md#3-greek-lemma-search) explain why Matthew 5:32 appears in only one set of results.

Texts, dictionaries and models are downloaded separately. Installed material can be used offline. Browser storage belongs to the current site and profile. Back up personal work before clearing site data. Optional online services receive the material submitted to them.

## Research guides

| Task | Where to begin |
|---|---|
| Read parallel passages, import sources or export an edition | [Getting started](docs/GETTING_STARTED.md) |
| Examine diacritics, syntax and word alignment | [Fonts](docs/FONTS.md) · [Models and evaluation](docs/MODELS.md) |
| Transcribe printed pages or manuscripts | [Browser OCR](docs/WEB_OCR.md) · [Native OCR and proofreading](docs/LOCAL_OCR.md) |
| Trace quotations, examine variants or follow a concept across languages | [Scholarly tools](docs/SCHOLARLY_TOOLS.md) |
| Compare corpora, collate witnesses or investigate text reuse | [DH workbench](docs/DH_WORKBENCH.md) · [Corpus graphs](docs/CORPUS_GRAPH.md) |
| Repeat an analysis or assess its limitations | [Research recipes](docs/RESEARCH.md) · [Validation report](docs/research/validation-report.md) |

## Command line and MCP

With `folio` on your path, the Greek comparison uses the following commands. The CLI has its own library, separate from browser storage.

```sh
folio get sblgnt
folio search sblgnt 'lemma:λόγος'
folio search sblgnt 'text=λόγος'
```

See the [command reference](docs/CLI_REFERENCE.md) for available operations and their MCP names. [Connecting an MCP client](docs/MCP_SERVER.md) lets an assistant query installed editions. A remote client may receive excerpts returned by local tools.

## Contributing observations

Reports about an ambiguous reading, a missed occurrence or a misleading prediction are useful even when the software runs as intended. The [testing guide](docs/TESTING.md) explains how to document a case while respecting the rights of the source.

## Installation and development

### Run from Source

Requires Dart SDK `^3.12.0` (workspace) / `^3.14.0` (app) and Flutter `3.50+` for the app. On Linux, install `libsecret-1-dev` for keyring storage of optional API keys.

```sh
# 1. Install workspace dependencies and compile the CLI
dart pub get
dart compile exe packages/folio_tools/bin/folio.dart -o folio

# 2. Run the Flutter app locally (EN / FR / DE interface)
(cd app && flutter run)

# 3. Build the web app (Wasm + worker) locally
./tool/build_web.sh
```

<details>
<summary>Build options, package structure and local verification</summary>

### Web App & Releases

- Install the web reader for offline use. The Release workflow can publish a verified web build on its own.
- [Tagged releases](https://github.com/CrispStrobe/CrispFolio/releases) build the CLI and apps.
  - **Full open builds** offer optional Tier B downloads (`CC BY-SA`, `CC BY-NC-SA`, etc.) alongside Tier A.
  - **App Store builds** (`--dart-define=FOLIO_STORE_BUILD=true`) restrict the catalogue to `Licence.storeSafe` (Tier A) entries only.

Both scheduled workflows are opt-in. Set the repository variable `SCHEDULED_PAGES=true` to check for changes every eight hours or `NIGHTLY_BINARIES=true` to build binaries overnight when the code changes.

## Architecture & Packages

| Path | Role |
|---|---|
| [`packages/folio_core`](packages/folio_core) | Core pack format, reference parsing, folding, search (CQL + TEI structural scoping), annotated corpus graph (`CorpusGraph`, `GraphQuery`, `CorpusProfile`, `LazyPackReader`), quotation checks, word alignment, parallels & text reuse, multi-witness collation, apparatus/CBGM/phylogenetic stemmatology, philosophical terminology, reception graph, CoNLL-U, critical edition publishing, learning, and textometry. Zero dependencies; no `dart:io`. |
| [`packages/folio_import`](packages/folio_import) | Format importers (Text-Fabric `.tf` & overlays, TEI, TUSTEP, OpenITI, DOCX, EPUB, SWORD, ALTO/PAGE, StarDict, Lex-0, etc.), source catalogue (`CatalogueEntry`), and collection index. |
| [`packages/folio_translate`](packages/folio_translate) | Translation engines, cross-lingual semantic search, Hebrew analysis, and vocalization/diacritics models. |
| [`packages/folio_analysis`](packages/folio_analysis) | Lemma, POS, morphology, NER, and dependency syntax via pure-Dart spaCy and transformer pipelines. |
| [`packages/folio_tools`](packages/folio_tools) | Unified command registry backing the CLI, MCP server, and app; API services, corpus helpers, and exporters. |
| [`app`](app) | Flutter application (Web/PWA, desktop, mobile). Kept outside the root Dart workspace so packages remain Flutter-free. |
| [`server`](server) | Optional zero-dependency Python companion API (IIIF CORS proxy, contribution intake, proofreading locks, optional CPU OCR). See [`server/README.md`](server/README.md). |
| [`native`](native) & [`tool`](tool) | Native library build scripts (`native/build.sh`), web packaging (`tool/build_web.sh`, `tool/deploy_web.sh`), HF asset staging (`tool/publish_assets.py`), and benchmark/verification tools. |

### Local Verification

```sh
dart analyze .
# Run package tests in each packages/* directory, plus:
(cd app && flutter test)
dart run tool/licence_check.dart
./tool/coverage.sh
```

---

## Native Libraries & Optional Helpers

CrispFolio works in pure Dart out of the box (using a small Wasm math module in browsers). Optional native helpers accelerate heavy workloads on desktop and mobile:

- **CrispASR & CrispEmbed** (`$CRISPASR_LIBRARY`, `$CRISPEMBED_LIBRARY`): Needed for on-device MADLAD translation and local native OCR (`Lector`), and accelerate semantic search and diacritic models. Build into the app before `flutter build` with `native/build.sh <linux|macos|android|ios>`.
- **CrispNLP** (`$CRISPNLP_EXECUTABLE` or `native/build.sh nlp <macos|linux|windows>`): Desktop helper for on-demand Universal POS tags, grammatical splits, and dependency trees in Arabic, Greek, Hebrew, Persian, and Latin. Models download only on request with SHA-256 verification and run offline. See [`docs/crispnlp.md`](docs/crispnlp.md).
- **Crisp Arud** (`$CRISP_ARUD_EXECUTABLE` or `crisp-arud` on `PATH`): Optional offline C++ Arabic classical metre scanner built from [`crisp-diacritics`](https://github.com/CrispStrobe/crisp-diacritics) (`folio arud`).
- **Private On-Device Scripture Imports:** Users can import the original [Quranic Arabic Corpus morphology 0.4 file](https://corpus.quran.com/download/) or custom `*.tafsir.json` commentaries locally on-device; both stay private and excluded from the catalogue.

</details>

## Data Assets, Licences & Attribution

### Prebuilt Assets & Catalogue Tiers

Prebuilt text packs, `greCy` models, and semantic search vector sets are hosted at pinned revisions of the Hugging Face dataset [`cstr/crispfolio-sources`](https://huggingface.co/datasets/cstr/crispfolio-sources) (referenced via `CatalogueEntry.ourFiles`). Maintainers can verify a staging directory locally without uploading via `python3 tool/publish_assets.py FOLDER`.

- **Tier A (store-safe):** Public-domain, CC0, and permissive CC BY texts and lexicons eligible for all builds, including App Store builds (`Licence.storeSafe`).
- **Tier B (optional, full open builds only):** Openly licensed resources under share-alike or noncommercial terms (`CC BY-SA`, `CC BY-NC-SA`, `ODbL`, etc.). Always check the licence displayed on each resource.
- **Excluded:** No-derivatives (`ND`), research-only, and unresolved-rights materials are excluded from redistribution.

### Software Licence & Source Availability

CrispFolio’s first-party software and documentation are licensed under the **[GNU AGPL version 3 with an additional Section 7 permission](LICENSE)**. This covers the reader, CLI, Dart packages, native and server code, build tools, and Arabic lookup. The additional permission follows [WordUniverse](https://github.com/CrispStrobe/WordUniverse/blob/1a22b8effbd65f4093481159ee28d970c6f4527c/LICENSE) and permits distribution through app marketplaces whose terms would otherwise conflict with Section 10. All other AGPLv3 obligations remain in force.

- Distribute the licence and notices with binaries and provide recipients with the complete Corresponding Source for the actual build (including modifications, build scripts, and installation information).
- For network use of modified versions, comply with AGPLv3 Section 13.
- In the app, **About** links to the build’s source revision and displays the software licence offline. [Tagged releases](https://github.com/CrispStrobe/CrispFolio/releases) include source archives for builds produced by the release workflow.
- [`NOTICE`](NOTICE) retains earlier MIT attribution and third-party credits (earlier MIT releases keep their terms). External texts, dictionaries, examples, models, and fonts retain their own licences. See [`docs/SOURCES.md`](docs/SOURCES.md) and [`docs/ARABIC-LEXICAL-SOURCES.md`](docs/ARABIC-LEXICAL-SOURCES.md).
