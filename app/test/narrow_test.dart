// Every page on a small phone, in large letters, from left to right and from right to left.
import 'package:crispfolio/pages/about_page.dart';
import 'package:crispfolio/pages/citations_page.dart';
import 'package:crispfolio/pages/collation_page.dart';
import 'package:crispfolio/pages/collections_page.dart';
import 'package:crispfolio/pages/contribute_page.dart';
import 'package:crispfolio/pages/export_page.dart';
import 'package:crispfolio/pages/import_page.dart';
import 'package:crispfolio/pages/lexicon_page.dart';
import 'package:crispfolio/pages/library_page.dart';
import 'package:crispfolio/pages/lookup_page.dart';
import 'package:crispfolio/pages/marks_page.dart';
import 'package:crispfolio/pages/meaning_page.dart';
import 'package:crispfolio/pages/medieval_sources_page.dart';
import 'package:crispfolio/pages/names_page.dart';
import 'package:crispfolio/pages/phrases_page.dart';
import 'package:crispfolio/pages/proofread_page.dart';
import 'package:crispfolio/pages/quote_page.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/pages/research_page.dart';
import 'package:crispfolio/pages/screen_page.dart';
import 'package:crispfolio/pages/search_all_page.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:crispfolio/pages/settings_page.dart';
import 'package:crispfolio/pages/statistics_page.dart';
import 'package:crispfolio/pages/translate_page.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('every page fits a small phone in large letters (${direction.name})', (
      tester,
    ) async {
      final paragraphs = [
        for (var i = 0; i < 12; i++)
          'In principio erat uerbum et uerbum erat. Doc- ta ﬁdes $i arma.',
      ];
      // The letters of tests are nearly twice as wide as real ones.
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(() => appLanguage = 'en');
      final shelf = await shelfWith([
        greek(),
        latin(),
        lexicon(),
        importPlain(paragraphs.join('\n\n'), info('ocr', 'la', 'plain')),
      ]);
      // German has the longest words.
      shelf
        ..language = 'de'
        ..speak();
      await show(tester, shelf, const Size(360, 640));
      final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
      final pack = await shelf.open('gnt'), ocr = await shelf.open('ocr');
      final pages = <String, Widget Function()>{
        'library': () => const LibraryPage(),
        'scriptures': () => const ScriptureSources(),
        'about': () => const AboutPage(),
        'citations': () => CitationsPage(pack: pack),
        'collation': () => CollationPage(pack: pack),
        'collections': () => const CollectionsPage(),
        'authors': () => const CollectionsPage(byAuthor: true),
        'contribute': () => ContributePage(pack: ocr),
        'export': () => ExportPage(pack.info),
        'import': () => const ImportPage(),
        'lexicon': () => const LexiconPage(),
        'lookup': () => const LookupPage(word: 'ἀρχή'),
        'marks': () => const MarksPage(),
        'meaning': () => MeaningPage(pack: pack),
        'medieval': () => const MedievalSourcesPage(),
        'names': () => NamesPage(pack: pack),
        'phrases': () => PhrasesPage(pack: ocr),
        'proofread': () => ProofreadPage(pack: ocr),
        'quote': () => const QuotePage(),
        'screen': () => ScreenPage(pack: ocr),
        'searchall': () => const SearchAllPage(),
        'search': () => SearchPage(pack: ocr, query: 'uerbum'),
        'settings': () => const SettingsPage(),
        'statistics': () => StatisticsPage(pack: ocr),
        'research': () => ResearchPage(pack: pack),
        'translate': () => TranslatePage(pack: pack, passage: 0),
        'reader': () => ReaderPage(id: 'gnt'),
        'readerla': () => ReaderPage(id: 'ocr'),
      };
      final faults = <String>[];
      void check(String page) {
        if (tester.takeException() case final Object e) faults.add('$page: $e');
      }

      for (final MapEntry(key: name, value: page) in pages.entries) {
        navigator
            .push(
              MaterialPageRoute<void>(
                builder: (_) => Directionality(textDirection: direction, child: page()),
              ),
            )
            .ignore();
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        check(name);
        final bar = find.descendant(of: find.byType(AppBar).last, matching: find.byType(Text));
        if (tester.getSize(bar.first).width < 80) faults.add('$name: no room for the title');
        final lists = [
          for (final e in find.byType(Scrollable).evaluate())
            if ((e as StatefulElement).state case final ScrollableState s
                when s.position.axis == Axis.vertical && s.position.hasContentDimensions)
              s.position,
        ];
        for (final list in lists) {
          list.jumpTo(list.maxScrollExtent.clamp(0, 560));
        }
        await tester.pump();
        check('$name, further down');
        navigator.pop();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
      }
      expect(faults, isEmpty);
    });
  }
}
