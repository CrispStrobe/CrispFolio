import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/shelf.dart';
import 'data/storage.dart';
import 'home.dart';
import 'parts/status_bar.dart';
import 'theme.dart';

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

class FolioApp extends StatelessWidget {
  const FolioApp({super.key, required this.shelf});

  final Shelf shelf;

  @override
  Widget build(BuildContext context) => ShelfScope(
    shelf: shelf,
    child: ListenableBuilder(
      listenable: shelf,
      builder: (context, _) => MaterialApp(
        title: 'CrispFolio',
        debugShowCheckedModeBanner: false,
        theme: folioTheme(Brightness.light),
        darkTheme: folioTheme(Brightness.dark),
        themeMode: shelf.theme,
        builder: (_, child) => NoticeClock(notices: shelf.notices, child: child!),
        home: const HomePage(),
      ),
    ),
  );
}
