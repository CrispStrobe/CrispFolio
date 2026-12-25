import 'package:crispfolio/data/reading_view.dart';
import 'package:crispfolio/data/routes.dart';
import 'package:crispfolio/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  test('route parser and formatter handle tabs, search queries, marks, and reader refs', () {
    expect(parseFolioRoute('/'), isA<HomeTabRoute>().having((r) => r.index, 'index', 0));
    expect(parseFolioRoute('/texts'), isA<HomeTabRoute>().having((r) => r.index, 'index', 0));
    expect(
      parseFolioRoute('/search?q=%CE%BB%CE%BF%CE%B3%CE%BF%CF%82'),
      isA<HomeTabRoute>()
          .having((r) => r.index, 'index', 1)
          .having((r) => r.query, 'query', 'λογος'),
    );
    expect(
      parseFolioRoute('#/dictionaries'),
      isA<HomeTabRoute>().having((r) => r.index, 'index', 2),
    );
    expect(parseFolioRoute('/quotations'), isA<HomeTabRoute>().having((r) => r.index, 'index', 3));
    expect(parseFolioRoute('/settings'), isA<HomeTabRoute>().having((r) => r.index, 'index', 4));
    expect(parseFolioRoute('/marks'), isA<MarksRoute>());

    final read = parseFolioRoute('/read/sblgnt/JHN.1.1?q=%CE%BB%CE%BF%CE%B3%CE%BF%CF%82');
    expect(
      read,
      isA<ReadRoute>()
          .having((r) => r.id, 'id', 'sblgnt')
          .having((r) => r.ref, 'ref', 'JHN.1.1')
          .having((r) => r.query, 'query', isNotNull),
    );
    // Invalid query string in URL does not crash parsing.
    expect(
      parseFolioRoute('/read/sblgnt/JHN.1.1?q=%22unclosed'),
      isA<ReadRoute>().having((r) => r.query, 'query', isNull),
    );
    expect(
      parseFolioRoute('/unknown/path'),
      isA<HomeTabRoute>().having((r) => r.index, 'index', 0),
    );

    for (final damaged in ['/read/sblgnt/%E0%A4%A', '/search?q=%FF', '#/read/%FF/1']) {
      expect(parseFolioRoute(damaged), isA<HomeTabRoute>(), reason: damaged);
    }

    expect(tabRouteName(0), '/');
    expect(tabRouteName(1, query: 'λογος'), '/search?q=%CE%BB%CE%BF%CE%B3%CE%BF%CF%82');
    expect(readerRouteName('sblgnt', ref: 'Joh 1,1'), '/read/sblgnt/Joh%201%2C1');
    expect(
      readerRouteName('luther', compared: ['vulgata', 'sblgnt'], ref: 'GEN.1.1'),
      '/read/luther,vulgata,sblgnt/GEN.1.1',
    );
    expect(
      parseFolioRoute('/read/luther,vulgata,sblgnt/GEN.1.1'),
      isA<ReadRoute>()
          .having((r) => r.id, 'id', 'luther')
          .having((r) => r.compared, 'compared', ['vulgata', 'sblgnt'])
          .having((r) => r.ref, 'ref', 'GEN.1.1'),
    );
  });

  testWidgets('deep link to /read/<id>/<ref> opens passage and backs to HomePage', (tester) async {
    final shelf = await shelfWith([greek()]);
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/gnt/JHN.2.1'));
    await tester.pumpAndSettle();
    expect(find.text('Title of gnt'), findsOneWidget);
    expect(find.textContaining('2:1'), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('deep link to /search?q= opens Search tab and runs the query', (tester) async {
    final shelf = await shelfWith([greek()]);
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/search?q=λογος'));
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex, 1);
    expect(find.textContaining('λόγος', findRichText: true), findsWidgets);
  });

  testWidgets('multi-column Bible deep link /read/a,b,c/REF opens parallel columns', (
    tester,
  ) async {
    final shelf = await shelfWith([
      greek(),
      importVerseLines('In principio erat verbum', 'JHN 1:1', info('vul', 'la', 'bible')),
      importVerseLines('Im Anfang war das Wort', 'JHN 1:1', info('lut', 'de', 'bible')),
    ]);
    // The link wins over how the text was read the last time.
    shelf.views['lut'] = ReadingView.text;
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/lut,vul,gnt/JHN.1.1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Im Anfang', findRichText: true), findsWidgets);
    expect(find.textContaining('In principio', findRichText: true), findsWidgets);
    expect(find.textContaining('ἀρχῇ', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multi-column non-Bible deep link opens three parallel editions', (tester) async {
    final shelf = await shelfWith([
      importPlain('Δοκῶ μοι περὶ ὧν πυνθάνεσθε.', info('symp', 'grc', 'plain')),
      importPlain('In my belief I am well rehearsed.', info('loeb', 'en', 'plain')),
      importPlain('Concerning the things you ask.', info('jowett', 'en', 'plain')),
    ]);
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/symp,loeb,jowett/1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Δοκῶ μοι', findRichText: true), findsWidgets);
    expect(find.textContaining('well rehearsed', findRichText: true), findsWidgets);
    expect(find.textContaining('Concerning the things', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
