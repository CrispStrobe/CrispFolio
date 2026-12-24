import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/routes.dart';
import 'data/shelf.dart';
import 'data/storage.dart';
import 'home.dart';
import 'pages/marks_page.dart';
import 'pages/reader_page.dart';
import 'parts/status_bar.dart';
import 'theme.dart';
import 'words/words.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    const fonts = {
      'Alegreya Sans': 'alegreyasans',
      'Gentium Plus': 'gentiumplus',
      'Noto Serif Hebrew': 'notoserifhebrew',
      'Scheherazade New': 'scheherazadenew',
      'Noto Sans Syriac': 'notosanssyriac',
      'Noto Sans Coptic': 'notosanscoptic',
    };
    for (final MapEntry(key: name, value: file) in fonts.entries) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/OFL-$file.txt'));
    }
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
  final shelf = Shelf(await openStorage());
  await shelf.load();
  runApp(FolioApp(shelf: shelf));
}

class FolioApp extends StatefulWidget {
  const FolioApp({super.key, required this.shelf, this.initialRoute});

  final Shelf shelf;
  final String? initialRoute;

  @override
  State<FolioApp> createState() => _FolioAppState();
}

class _FolioAppState extends State<FolioApp> with WidgetsBindingObserver {
  late String _language = appLanguage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.shelf.addListener(_translate);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.shelf.removeListener(_translate);
    super.dispose();
  }

  /// The device has another language now.
  @override
  void didChangeLocales(List<Locale>? locales) => widget.shelf.speak();

  /// In another language every part of the app has to be written again, also
  /// those that never change otherwise.
  void _translate() {
    if (_language == appLanguage) return;
    _language = appLanguage;
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  static Route<void> _routeFor(RouteSettings settings) {
    return switch (parseFolioRoute(settings.name)) {
      HomeTabRoute(:final index, :final query) => MaterialPageRoute<void>(
        settings: RouteSettings(name: tabRouteName(index, query: query)),
        builder: (_) => HomePage(initialTab: index, initialSearch: query),
      ),
      ReadRoute(:final id, :final ref, :final query) => MaterialPageRoute<void>(
        settings: RouteSettings(name: readerRouteName(id, ref: ref)),
        builder: (_) => ReaderPage(id: id, ref: ref, query: query),
      ),
      MarksRoute() => MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/marks'),
        builder: (_) => const MarksPage(),
      ),
    };
  }

  static List<Route<void>> _initialRoutes(String initialRouteName) {
    final parsed = parseFolioRoute(initialRouteName);
    return switch (parsed) {
      HomeTabRoute() => [_routeFor(RouteSettings(name: initialRouteName))],
      ReadRoute() || MarksRoute() => [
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
      listenable: widget.shelf,
      builder: (context, _) => MaterialApp(
        title: 'CrispFolio',
        debugShowCheckedModeBanner: false,
        theme: folioTheme(Brightness.light),
        darkTheme: folioTheme(Brightness.dark),
        themeMode: widget.shelf.theme,
        locale: Locale(appLanguage),
        supportedLocales: [for (final l in appLanguages.keys) Locale(l)],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (_, child) => NoticeClock(notices: widget.shelf.notices, child: child!),
        initialRoute: widget.initialRoute,
        onGenerateInitialRoutes: _initialRoutes,
        onGenerateRoute: _routeFor,
      ),
    ),
  );
}
