# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. The same for footnotes, which
   are read as the manual describes them.
2. **App releases**: build and try on real iOS, Android, macOS and Windows
   devices; then store entries and signing.
3. **Big downloads on phones**: measure memory and time for `wlc` (84 MB
   source; a browser on a computer takes 20 seconds). If it is too much, publish finished
   packs for download.
4. **App languages**: a third language needs files like those in `app/lib/words`.
6. **Translations**: compare services and models on texts with a printed translation, with the
   checks for doubts as measure.
7. **Search by meaning**: finished directions for the public domain Bibles as a download,
   since a Bible takes 15 to 40 minutes on a computer. Better results for topics of one or
   two words.
8. **Native engines in the app**: `native/build.sh` for iOS and Windows, the libraries in the
   Xcode project for macOS, and faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
11. **Collections**: the columns of Migne for the Patrologia Graeca, which is cited by page and
   line of the scans.
12. **Variants**: the transcriptions of single manuscripts from Münster beside the text. Their
    readings are shown already (`folio manuscripts`), for the books that Münster has them for.
15. **More authors**: Cusanus, Baumgarten and Drey. Needs open transcriptions;
   for Baumgarten and Drey we have found only scans.
17. **Word analysis**: Persian, Syriac and Coptic. For Arabic, a model with a free licence.
18. **LOGION**: ask for the licence of the weights behind greCy's transformers.
19. **Greek corpora** (sizes checked December 2026):
    - Open Greek Corpus (81.9M tokens): the licences of the layers are not cleared, so it waits.
20. **Models for Greek and Latin** (each needs converting to our engine and
    checking against test texts): Logion BERT (MIT), SPhilBERTa, GreTa, SHLM-GRC-EN
    and Stanford Stanza GRC (Apache-2.0), the Dilemma lemmatizer (MIT, 4.2M
    parameters, ONNX) and Morpheus/ikelos (MPL-2.0).
    - **Names in Arabic, Hebrew and Latin without capitals**: `NameTagger` reads any RoBERTa
      or XLM-RoBERTa model that names classes. Look for one with an open licence.
    - **Greek with Portuguese**: `UGARIT/grc-por-alignment-v3` is trained for this pair,
      but states no licence. Ask its authors.
    - **Links for modern languages**: awesome-align (mBERT) was about as good as our own
      method for German and English. It could help short texts, which teach little.
    - **Links for Hebrew**: Ugarit's model, given the text without points, could fill gaps
      (Ruth: 8.8 to 7.3 %). A model trained on the links of github.com/Clear-Bible/Alignments
      would have to beat 8 to 9 %, for whole books that it has not seen.
21. **Greek morphology engines** (checked December 2026). MPL-2.0 is allowed, so
    we need not write Ancient Greek analysis from scratch:
    - perseids-tools/morpheus (C) and ikelos, used by greCy (Python), both
      MPL-2.0 with a bundled stem library: the preferred routes, after checking
      where the stem library came from in the exact version.
    - alpheios-project/morpheus: an updated Greek stem library, file-level grant
      to check.
    - greek-accentuation, greek-inflection and greek-inflexion-eee (MIT): accent,
      syllable and paradigm work, useful beside a parser.
    - Avoid: PerseusDL/morpheus (CC BY-SA 3.0 US), defense-humanites/libmorpheus
      (AGPL parts), Diogenes (GPLv3), Eulexis (CC BY-NC 4.0).
    The greCy way is worth copying: predict the grammatical features, then choose
    the Morpheus analysis that fits them.
22. **Diacritics** for Hebrew, Arabic and Greek texts written without them. The marks are added to
    letters that stay as they are, and each says where it comes from. Models and measurements are in
    [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/diacritics.md) (lanes
    `DIA-01` to `DIA-10` there). One lane at a time, each a branch of its own:
    - **FD-1 follow-up**: Hebrew words behind a prefix such as "and" or "the" that were seen only
      without it, or the other way round.
    - **FD-2 follow-up**: quotations in another spelling.
    - **FD-3, with models** (after `DIA-02` and `DIA-03`): Ichkil for Arabic and Nakdimon for modern
      Hebrew, through CrispEmbed on computers and Android. The same GGUF files in Dart for browsers,
      with the same results. Words that FD-1 knows for certain stay as they are.
    - **FD-4, in the app** (after FD-1): show a text with marks beside or in place of the bare one,
      doubtful words marked, a tap for other readings, a switch for Arabic case endings. The printed
      text is not changed: the marks are a layer of their own.
    - **FD-5, whole texts** (after FD-4): store the layer with its origin, export it, and use it for
      `transliterate`, which gives only consonants for Arabic without vowel signs.
    - **FD-6, our own models** (after `DIA-04` to `DIA-06`): Biblical and rabbinic Hebrew and Greek.
      The models that exist fail on the Bible: 58 % of the words right, where the texts we
      have give 66 %.
23. **Codebase improvements** (one lane at a time, each a branch of its own, merged to `main`):
    - **IMP-08, Decompose `Shelf` and stop rebuild storms**: split `app/lib/data/shelf.dart` into
      focused notifiers (library, settings, marks, per-task progress `ValueNotifier`s) so
      background progress ticks do not rebuild `MaterialApp` and every page.
    - **IMP-09, Secure API key storage and debounced settings**: keep service API keys in platform
      secure storage on iOS, Android, macOS, Windows and Linux (keeping `service.json` keyless),
      and debounce keystroke writes in `ServiceSettings`.
    - **IMP-10, Cancellable background jobs**: add cooperative cancellation for pack downloads,
      model downloads, word linking and analysis in `build_io.dart`, `build_web.dart` and the app UI.
    - **IMP-11, Modularise `services`, `export` and `ReaderController`**: split provider adapters
      in `services.dart` and formatters in `export.dart` into cohesive modules; extract
      `ReaderController` from `app/lib/pages/reader/body.dart` for direct unit testing.
    - **IMP-12, Scoped localisation and pluralisation**: replace global mutable `appLanguage` and
      the full-Element-tree rebuild walk in `app/lib/main.dart` with an `InheritedWidget` /
      `LocalizationsDelegate` and proper pluralisation helpers.
    - **IMP-13, Repo metadata, app CI formatting, and stricter app lints** (claimed): switch GitHub
      default branch to `main`, populate repo description/homepage/topics, add `app/` formatting
      check to `.github/workflows/ci.yml`, enable `strict-inference`, `cancel_subscriptions`,
      `close_sinks`, and `unawaited_futures` in `app/analysis_options.yaml`, and add a manual/tag
      GitHub Actions release workflow for web deployment and CLI binaries.
    - **IMP-14, Storage write serialisation, URL/entity safety, and export escaping**: serialise
      concurrent per-key writes in `app/lib/data/storage_io.dart` and persist `SettingsPage` text
      size on `onChangeEnd`; percent-encode individual path segments in `_woerterbuch` and
      bounds-check Unicode scalar values in `_plain` (`commands/reference.dart`); quote YAML
      frontmatter scalars in Markdown export and expand CSV formula-injection guarding in
      `export.dart`.
    - **IMP-15, Web worker memory, streaming model storage, and crash recovery**: stream 100 MB
      chunks directly into IndexedDB during browser model downloads instead of buffering ~3x RAM
      (`jobs_web.dart`, `storage_web.dart`), guard missing chunks in `_DatabaseStorage.read`, clear
      `Jobs._links` after `finish`, bound/evict `_engines` caches in `Jobs` and `FolderLibrary`,
      respawn crashed workers in `Desk` (`office_web.dart`), and use transferable `ArrayBuffer`
      lists in `postMessage`.
    - **IMP-16, MCP server hardening and progress/cancellation** (claimed): catch `Object` in
      `McpServer.handle` so `Error`s return JSON-RPC `-32603` instead of killing `folio mcp`; mark
      `translate` with `online: true` and align `serverInfo.version`; support MCP
      `notifications/cancelled` and `notifications/progress` (`_meta.progressToken`) for
      long-running tools.
    - **IMP-17, Bookmarks and notes JSON backup and restore**: add JSON export and merge-safe
      import for marks, notes, and reading places in `app/lib/data/mark.dart` and
      `app/lib/pages/marks_page.dart` alongside Markdown export.
    - **IMP-18, Desktop and web keyboard shortcuts**: add `Shortcuts`/`Actions` bindings across the
      app (`Ctrl/Cmd+K` for search/go-to, `Alt+Left`/`Alt+Right` for reader jump history,
      `Ctrl/Cmd+B` for bookmark, `Esc` to close detail pane).
    - **IMP-19, Web deep linking and URL routing**: wire URL state into `FolioApp`
      (`#/read/<id>/<ref>`, `#/search?q=...`, tab selection) so web passages can be bookmarked or
      shared and browser Back/Forward works cleanly.
    - **IMP-20, Corrections to IMP-03, IMP-05 and IMP-06** (claimed): one native engine for each
      model instead of a new one for every search, and its memory given back when it is idle or the
      model is removed; one row of attempts for a download, not attempts within attempts (128
      requests and 35 s before "no network"); no progress counted twice; a half-loaded model only
      continued from the same address; no outdated pack in the cache after a text is replaced.
