import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/corpus.dart';
import 'data/reader_revision.dart' if (dart.library.js_interop) 'data/reader_revision_web.dart';
import 'data/routes.dart';
import 'data/secrets.dart';
import 'data/shelf.dart';
import 'data/storage.dart';
import 'home.dart';
import 'pages/marks_page.dart';
import 'pages/collections_page.dart';
import 'pages/reader_page.dart';
import 'pages/sessions_page.dart';
import 'parts/status_bar.dart';
import 'theme.dart';
import 'words/words.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  reportReaderRevision();
  initializeWebReaderIndex();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'CrispFolio',
    ], await rootBundle.loadString('assets/crispfolio.txt'));
    const fonts = {
      'Alegreya Sans': 'alegreyasans',
      'Gentium Plus': 'gentiumplus',
      'Noto Serif Hebrew': 'notoserifhebrew',
      'Scheherazade New': 'scheherazadenew',
      'Noto Sans Syriac': 'notosanssyriac',
      'Noto Sans Coptic': 'notosanscoptic',
      'Noto Sans Thai': 'notosansthai',
    };
    for (final MapEntry(key: name, value: file) in fonts.entries) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/OFL-$file.txt'));
    }
    yield LicenseEntryWithLineBreaks([
      'Tashkeel Kitab',
      'Poetry Kitab',
      'Crisp Tashkeel Prose (Crisp Diacritics)',
      'Crisp Arud (Crisp Diacritics)',
    ], await rootBundle.loadString('assets/fonts/OFL-scheherazadenew.txt'));
    yield LicenseEntryWithLineBreaks([
      'Niqqud Noto (Crisp Diacritics)',
    ], await rootBundle.loadString('assets/fonts/OFL-notoserifhebrew.txt'));
    yield LicenseEntryWithLineBreaks([
      'Polytonic Gentium (Crisp Diacritics)',
    ], await rootBundle.loadString('assets/fonts/OFL-gentiumplus.txt'));
    yield LicenseEntryWithLineBreaks([
      'TUSTEP (character table)',
    ], await rootBundle.loadString('packages/folio_import/LICENSE-TUSTEP.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'PySword (verses of the SWORD canons)',
    ], await rootBundle.loadString('packages/folio_import/LICENSE-PYSWORD.txt'));
    yield LicenseEntryWithLineBreaks([
      'machine.py (verse numbering)',
    ], await rootBundle.loadString('packages/folio_core/LICENSE-SIL.txt'));
    for (final (name, file) in [('spaCy (analysis of words)', 'SPACY'), ('LatinCy', 'LATINCY')]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('packages/folio_analysis/LICENSE-$file.txt'));
    }
    if (!kIsWeb) {
      yield LicenseEntryWithLineBreaks([
        'CrispASR',
        'CrispEmbed',
      ], await rootBundle.loadString('assets/engines.txt'));
    }
    yield const LicenseEntryWithLineBreaks(
      ['DictaBERT (analysis of Hebrew)'],
      'Adapted to Dart from the code published with dictabert-tiny-joint by Dicta.\n\n'
      'CC BY 4.0: https://creativecommons.org/licenses/by/4.0/',
    );
  });
  final shelf = Shelf(await openStorage(), secrets: openSecretStore());
  await shelf.load();
  runApp(FolioApp(shelf: shelf));
  if (deferScriptFonts) unawaited(loadFallbackScripts());
}

class FolioApp extends StatefulWidget {
  const FolioApp({super.key, required this.shelf, this.initialRoute});

  final Shelf shelf;
  final String? initialRoute;

  @override
  State<FolioApp> createState() => _FolioAppState();
}

class _FolioAppState extends State<FolioApp> with WidgetsBindingObserver {
  static final _lightTheme = folioTheme(Brightness.light);
  static final _darkTheme = folioTheme(Brightness.dark);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bindSessionResolver(widget.shelf);
  }

  @override
  void didUpdateWidget(FolioApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.shelf, widget.shelf)) {
      _bindSessionResolver(widget.shelf);
    }
  }

  static void _bindSessionResolver(Shelf shelf) {
    shelf.sessions.entryResolver = (id) async => (await knownText(shelf, id))?.$2?.entry;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The device has another language now.
  @override
  void didChangeLocales(List<Locale>? locales) => widget.shelf.speak();

  static Route<void> _routeFor(RouteSettings settings) {
    return switch (parseFolioRoute(settings.name)) {
      HomeTabRoute(:final index, :final query) => MaterialPageRoute<void>(
        settings: RouteSettings(name: tabRouteName(index, query: query)),
        builder: (_) => HomePage(initialTab: index, initialSearch: query),
      ),
      ReadRoute(
        :final id,
        :final compared,
        :final ref,
        :final endRef,
        :final parallelRef,
        :final query,
      ) =>
        MaterialPageRoute<void>(
          settings: RouteSettings(
            name: readerRouteName(
              id,
              compared: compared,
              ref: ref,
              endRef: endRef,
              parallelRef: parallelRef,
            ),
          ),
          builder: (_) => ReaderPage(
            id: id,
            compared: compared,
            ref: ref,
            endRef: endRef,
            parallelRef: parallelRef,
            query: query,
          ),
        ),
      CatalogueRoute(:final filter) => MaterialPageRoute<void>(
        settings: RouteSettings(name: filter.toShareUri().toString()),
        builder: (_) => CollectionsPage(initialFilter: filter),
      ),
      MarksRoute() => MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/marks'),
        builder: (_) => const MarksPage(),
      ),
      SessionsRoute() => MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/sessions'),
        builder: (_) => const SessionsPage(),
      ),
    };
  }

  static List<Route<void>> _initialRoutes(String initialRouteName) {
    final parsed = parseFolioRoute(initialRouteName);
    return switch (parsed) {
      HomeTabRoute() => [_routeFor(RouteSettings(name: initialRouteName))],
      ReadRoute() || MarksRoute() || SessionsRoute() || CatalogueRoute() => [
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/'),
          builder: (_) => const HomePage(),
        ),
        _routeFor(RouteSettings(name: initialRouteName)),
      ],
    };
  }

  @override
  Widget build(BuildContext context) => ShelfScope(
    shelf: widget.shelf,
    child: ListenableBuilder(
      listenable: widget.shelf.appearance,
      builder: (context, _) => MaterialApp(
        title: 'CrispFolio',
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: widget.shelf.appearance.theme,
        locale: Locale(widget.shelf.appearance.language),
        supportedLocales: [for (final l in appLanguages.keys) Locale(l)],
        localizationsDelegates: [FolioWords.delegate, ...GlobalMaterialLocalizations.delegates],
        builder: (_, child) => NoticeClock(notices: widget.shelf.notices, child: child!),
        initialRoute: widget.initialRoute,
        onGenerateInitialRoutes: _initialRoutes,
        onGenerateRoute: _routeFor,
      ),
    ),
  );
}
